import AppKit

private func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
private func yazi(_ e: AXUIElement, _ k: String) -> String { al(e, k) as? String ?? "" }
private var finderPid: pid_t? { NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first?.processIdentifier }

/// ⌘X cuts files, ⌘V moves them. Finder can do both itself, only with other keys: ⌘C and ⌥⌘V. This passes other keys on, and only while Finder is in front.
final class Kes {
  private var musluk: CFMachPort?, dongu: CFRunLoop?, uyarilar = [NSObjectProtocol]()
  /// The clipboard as it was right before the cut, and what it was right after it
  private var once: Int?, kesik: Int?, tasindi: Int?
  private(set) var calisiyor = false

  func basla() {
    dur()
    let geri: CGEventTapCallBack = { yol, tur, olay, ben in
      guard let ben = ben, let tus = Unmanaged<Kes>.fromOpaque(ben).takeUnretainedValue().gelen(tur, olay) else { return Unmanaged.passUnretained(olay) }
      // Another key goes on in its place, pressed and let go. Zero means none at all.
      if tus.kod != 0 { for basili in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: tus.kod, keyDown: basili); e?.flags = tus.yaninda; e?.tapPostEvent(yol) } }
      return nil
    }
    guard let m = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: 1 << CGEventType.keyDown.rawValue, callback: geri, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return gunluk("kes: tuşlar dinlenemiyor") }
    (musluk, calisiyor) = (m, true)
    CGEvent.tapEnable(tap: m, enable: NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi)
    // A thread of its own, so that no key ever waits for the rest of the app.
    let t = Thread { [weak self] in
      CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, m, 0), .commonModes)
      self?.dongu = CFRunLoopGetCurrent()
      CFRunLoopRun()
    }
    t.qualityOfService = .userInteractive
    t.start()
    uyarilar.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] n in
      guard let m = self?.musluk else { return }
      CGEvent.tapEnable(tap: m, enable: (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi)
    })
  }

  func dur() {
    uyarilar.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
    uyarilar = []
    if let m = musluk { CGEvent.tapEnable(tap: m, enable: false); CFMachPortInvalidate(m) }
    if let d = dongu { CFRunLoopStop(d) }
    (musluk, dongu, once, kesik, tasindi, calisiyor) = (nil, nil, nil, nil, nil, false)
  }

  /// Is the person writing, for instance a new name? Or is another window on top, such as Spotlight? Then the keys stay as they are.
  private var yaziyor: Bool {
    let s = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(s, 0.3)
    guard let v = al(s, kAXFocusedUIElementAttribute) else { return false }
    let e = v as! AXUIElement
    var pid: pid_t = 0
    AXUIElementGetPid(e, &pid)
    return pid != finderPid || [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(yazi(e, kAXRoleAttribute))
  }

  /// - Returns: the key that goes to Finder instead, or nothing if this one stays as it is
  private func gelen(_ tur: CGEventType, _ e: CGEvent) -> (kod: CGKeyCode, yaninda: CGEventFlags)? {
    // macOS switches the listener off when a key took too long.
    if tur == .tapDisabledByTimeout, let m = musluk { CGEvent.tapEnable(tap: m, enable: true); return nil }
    guard tur == .keyDown, e.flags.intersection([.maskCommand, .maskAlternate, .maskShift, .maskControl]) == .maskCommand else { return nil }
    var n = 0, h = [UniChar](repeating: 0, count: 4)
    e.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &n, unicodeString: &h)
    let harf = String(utf16CodeUnits: h, count: n).lowercased(), pano = NSPasteboard.general
    if harf == "x", !yaziyor {
      // Still held
      if e.getIntegerValueField(.keyboardEventAutorepeat) != 0 { return (0, []) }
      let o = pano.changeCount
      (once, kesik, tasindi) = (o, nil, nil)
      CFRunLoopAddTimer(CFRunLoopGetCurrent(), CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.5, 0, 0, 0) { [weak self] _ in
        if self?.once == o { self?.kesildiMi() }
      }, .commonModes)
      return (8, .maskCommand)
    }
    if harf == "v" {
      kesildiMi()
      // Something else was copied since? Then it is an ordinary paste.
      let n = pano.changeCount
      guard n == kesik || n == tasindi, !yaziyor else { return nil }
      // These files have moved already. There is nothing left to paste.
      if n == tasindi { return (0, []) }
      (kesik, tasindi) = (nil, n)
      return (9, [.maskCommand, .maskAlternate])
    }
    return nil
  }

  /// Nothing was selected if the clipboard is still the old one.
  private func kesildiMi() {
    guard let o = once else { return }
    once = nil
    let n = NSPasteboard.general.changeCount
    kesik = n == o ? nil : n
  }
}

/// Two clicks on an empty place of a Finder window go one folder up, by Finder's own key ⌘↑.
final class Ust {
  private var dinleyici: Any?, ilk = false, ikinci: CGPoint?
  var calisiyor: Bool { dinleyici != nil }

  func basla() {
    dur()
    dinleyici = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] e in self?.gelen(e) }
  }

  func dur() {
    if let d = dinleyici { NSEvent.removeMonitor(d) }
    (dinleyici, ilk, ikinci) = (nil, false, nil)
  }

  private func gelen(_ e: NSEvent) {
    guard let yer = e.cgEvent?.location else { return }
    if e.type == .leftMouseDown {
      let sade = e.modifierFlags.intersection([.command, .option, .shift, .control]).isEmpty
      ikinci = nil
      if e.clickCount == 1 { ilk = sade && Ust.bos(yer) } else if e.clickCount == 2 { if ilk, sade, Ust.bos(yer) { ikinci = yer }; ilk = false } else { ilk = false }
    } else if let y = ikinci {
      ikinci = nil
      // Not when a frame was drawn around files
      guard hypot(yer.x - y.x, yer.y - y.y) < 4, let pid = finderPid else { return }
      iz("üst klasör")
      for basili in [true, false] { let t = CGEvent(keyboardEventSource: nil, virtualKey: 126, keyDown: basili); t?.flags = [.maskCommand, .maskSecondaryFn, .maskNumericPad]; t?.postToPid(pid) }
    }
  }

  /// Is this an empty place among the files of a Finder window? Not on the desktop, not in the sidebar, not in the head of a list.
  static func bos(_ yer: CGPoint) -> Bool {
    let s = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(s, 0.3)
    var bulunan: AXUIElement?, pid: pid_t = 0
    guard AXUIElementCopyElementAtPosition(s, Float(yer.x), Float(yer.y), &bulunan) == .success, let e = bulunan, AXUIElementGetPid(e, &pid) == .success, pid == finderPid else { return false }
    // The element and what it lies in, from the inside out
    var yol = [e]
    while yol.count < 9, let u = al(yol.last!, kAXParentAttribute) { yol.append(u as! AXUIElement) }
    guard yol.contains(where: { yazi($0, kAXRoleAttribute) == kAXWindowRole && yazi($0, kAXIdentifierAttribute) == "FinderWindow" }) else { return false }
    let rol = yazi(e, kAXRoleAttribute), no = yazi(e, kAXIdentifierAttribute)
    if ["IconView", "GalleryView", "ListView", "ColumnView"].contains(no) { return true }
    // The gaps between the icons
    if yazi(e, kAXSubroleAttribute) == "AXSectionList" { return true }
    if rol == kAXGroupRole, no.isEmpty, yol.count > 2, yazi(yol[1], kAXSubroleAttribute) == "AXSectionList", yazi(yol[2], kAXIdentifierAttribute) == "IconView" { return true }
    // A column
    if rol == kAXListRole, yol.dropFirst().prefix(4).contains(where: { yazi($0, kAXIdentifierAttribute) == "ColumnView" }) { return true }
    // The part of the window an icon view doesn't fill
    return rol == kAXScrollAreaRole && (al(e, kAXChildrenAttribute) as? [AXUIElement] ?? []).contains { yazi($0, kAXIdentifierAttribute) == "IconView" }
  }
}
