import AppKit

/// Watches Finder and keeps the view of every folder.
/// Nothing runs on a timer. It only looks after a click, a key or a message from Finder.
final class Izci {
  private let finder = FinderBag()
  private let takip = Takip()
  let defter: Defter
  private var dinleyiciler = [Any](), uyarilar = [NSObjectProtocol]()
  private var gozlem: AXObserver?, bekleyen = [DispatchWorkItem](), sonTus = 0.0, son = 0.0
  private(set) var calisiyor = false
  static let finderKimligi = "com.apple.finder"

  init(_ defter: Defter) { self.defter = defter }

  private var saat: TimeInterval { ProcessInfo.processInfo.systemUptime }
  private var finderOnde: Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi }

  func basla() {
    dur()
    calisiyor = true
    takip.unut()
    let ekle = { (m: NSEvent.EventTypeMask, f: @escaping (NSEvent) -> Void) in
      if let d = NSEvent.addGlobalMonitorForEvents(matching: m, handler: f) { self.dinleyiciler.append(d) }
    }
    ekle([.leftMouseDown]) { [weak self] _ in self?.simdi() }
    ekle([.leftMouseUp, .rightMouseUp]) { [weak self] _ in self?.sirala([0.12, 0.35, 0.68]) }
    ekle([.keyDown]) { [weak self] e in
      guard let self = self, self.finderOnde else { return }
      // Command with 1 to 4 chooses a view, with + and - the size.
      if e.modifierFlags.contains(.command), let c = e.charactersIgnoringModifiers, "1234+-=".contains(c) { self.sonTus = self.saat }
      self.sirala([0.15, 0.40, 0.68])
    }
    let m = NSWorkspace.shared.notificationCenter
    uyarilar.append(m.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] n in
      if (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi { self?.sirala([0, 0.3]) }
    })
    uyarilar.append(m.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
      if (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi { self?.gozle() }
    })
    gozle()
    sirala([0])
  }

  func dur() {
    calisiyor = false
    dinleyiciler.forEach { NSEvent.removeMonitor($0) }
    uyarilar.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
    (dinleyiciler, uyarilar) = ([], [])
    bekleyen.forEach { $0.cancel() }
    bekleyen = []
    birak()
  }

  private func birak() {
    if let g = gozlem { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(g), .defaultMode) }
    gozlem = nil
  }

  /// Finder says when a window opens, comes to the front or shows another folder.
  private func gozle() {
    birak()
    guard let pid = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first?.processIdentifier else { return }
    var g: AXObserver?
    let geri: AXObserverCallback = { _, _, _, ben in
      guard let ben = ben else { return }
      Unmanaged<Izci>.fromOpaque(ben).takeUnretainedValue().sirala([0, 0.25, 0.68])
    }
    guard AXObserverCreate(pid, geri, &g) == .success, let gozlem = g else { return }
    let uyg = AXUIElementCreateApplication(pid), ben = Unmanaged.passUnretained(self).toOpaque()
    for ad in [kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification, kAXMainWindowChangedNotification, kAXTitleChangedNotification] {
      AXObserverAddNotification(gozlem, uyg, ad as CFString, ben)
    }
    CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(gozlem), .defaultMode)
    self.gozlem = gozlem
  }

  /// Looks at these times from now. New ones replace the ones still waiting.
  private func sirala(_ sureler: [Double]) {
    guard calisiyor else { return }
    bekleyen.forEach { $0.cancel() }
    bekleyen = sureler.map { s in
      let is_ = DispatchWorkItem { [weak self] in self?.simdi() }
      DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: is_)
      return is_
    }
  }

  private func simdi() {
    guard calisiyor, finderOnde, saat - son > 0.03 else { return }
    guard let p = finder.onPencere() else { son = saat; return }
    let t = saat
    switch takip.bak(pencere: p.id, yol: p.yol, simdi: p.gorunum, zaman: t, kayit: defter[p.yol], elle: t - sonTus < 0.6) {
    case .yok: break
    case .uygula(let g):
      finder.uygula(g, pencere: p.id)
      if let q = finder.onPencere(), q.id == p.id, q.yol == p.yol { takip.uygulandi(pencere: p.id, gorunum: q.gorunum) }
    case .kaydet(let g): defter.yaz(p.yol, g)
    }
    son = saat
  }
}
