import AppKit

/// Passes on what Finder says about its windows. Goes on by itself when Finder starts anew.
final class FinderGozu {
  private let haberler: [String], geri: (String) -> Void
  private var gozlem: AXObserver?, uyari: NSObjectProtocol?, acik = false
  static var pid: pid_t? { NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).last { !$0.isTerminated }?.processIdentifier }

  init(_ haberler: [String], _ geri: @escaping (String) -> Void) { (self.haberler, self.geri) = (haberler, geri) }

  func basla() {
    dur()
    acik = true
    uyari = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
      if (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi { self?.bagla() }
    }
    bagla()
  }

  func dur() {
    acik = false
    if let u = uyari { NSWorkspace.shared.notificationCenter.removeObserver(u) }
    uyari = nil
    birak()
  }

  private func birak() {
    if let g = gozlem { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(g), .commonModes) }
    gozlem = nil
  }

  private func bagla(_ deneme: Int = 0) {
    birak()
    guard acik, Izin.erisim, let pid = FinderGozu.pid else { return }
    var g: AXObserver?
    let cagri: AXObserverCallback = { _, _, ad, ben in
      if let ben = ben { Unmanaged<FinderGozu>.fromOpaque(ben).takeUnretainedValue().geri(ad as String) }
    }
    let uyg = AXUIElementCreateApplication(pid), ben = Unmanaged.passUnretained(self).toOpaque()
    var tamam = AXObserverCreate(pid, cagri, &g) == .success
    if tamam, let gozlem = g {
      for ad in haberler where AXObserverAddNotification(gozlem, uyg, ad as CFString, ben) != .success { tamam = false }
      CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(gozlem), .commonModes)
      self.gozlem = gozlem
    }
    // Right after its start Finder doesn't answer yet.
    if !tamam, deneme < 10 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.bagla(deneme + 1) } }
  }
}

/// Small helpers for looking at what is on the screen
enum Ekranda {
  static func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
  static func yazi(_ e: AXUIElement, _ k: String) -> String { al(e, k) as? String ?? "" }
  static func cocuklar(_ e: AXUIElement) -> [AXUIElement] { al(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
  static func icinde(_ e: AXUIElement, _ derin: Int) -> [AXUIElement] { derin < 0 ? [] : [e] + cocuklar(e).flatMap { icinde($0, derin - 1) } }

  static var finderOnde: Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi }

  /// Is the person writing, for instance a new name? Or is another window on top, such as Spotlight? Then the keys stay as they are.
  static var yaziyor: Bool {
    // For a blink the focus can be somewhere else, while a window changes its folder. Only what stays counts, or a cut file would be copied instead of moved.
    for i in 0..<3 { if i > 0 { usleep(40_000) }; if !yaziyorMu { return false } }
    return true
  }
  private static var yaziyorMu: Bool {
    let s = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(s, 0.3)
    let t = Date()
    guard let v = al(s, kAXFocusedUIElementAttribute) else { iz("odak: yok, \(Int(Date().timeIntervalSince(t) * 1000)) ms"); return false }
    let e = v as! AXUIElement
    var pid: pid_t = 0
    AXUIElementGetPid(e, &pid)
    let rol = yazi(e, kAXRoleAttribute), r = pid != FinderGozu.pid || [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(rol)
    iz("odak: \(pid) (Finder \(FinderGozu.pid ?? 0)) \(rol) \(yazi(e, kAXIdentifierAttribute)) \(yazi(e, kAXSubroleAttribute)) \(r), \(Int(Date().timeIntervalSince(t) * 1000)) ms")
    return r
  }

  /// What of Finder is at this place, and what it lies in, from the inside out
  static func noktada(_ yer: CGPoint) -> [AXUIElement] {
    let s = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(s, 0.3)
    var bulunan: AXUIElement?, pid: pid_t = 0
    guard AXUIElementCopyElementAtPosition(s, Float(yer.x), Float(yer.y), &bulunan) == .success, let e = bulunan, AXUIElementGetPid(e, &pid) == .success, pid == FinderGozu.pid else { return [] }
    var yol = [e]
    while yol.count < 10, let u = al(yol.last!, kAXParentAttribute) { yol.append(u as! AXUIElement) }
    return yol
  }
}
