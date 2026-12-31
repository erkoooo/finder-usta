import AppKit
import Carbon.HIToolbox

/// One key with ⌘ that means something of its own while Finder is in front, and is left alone everywhere else.
final class Kisayol {
  private let harf: String, yaninda: CGEventFlags, benim: () -> Bool, yap: () -> Void
  private var musluk: CFMachPort?, dongu: CFRunLoop?, uyari: NSObjectProtocol?
  var calisiyor: Bool { musluk != nil }

  /// - Parameters:
  ///   - benim: is the key meant for this? Asked on a thread of its own, and only if nobody is writing.
  ///   - yap: what it does, on the main thread
  init(_ harf: String, _ yaninda: CGEventFlags, benim: @escaping () -> Bool, yap: @escaping () -> Void) { (self.harf, self.yaninda, self.benim, self.yap) = (harf, yaninda, benim, yap) }

  func basla() {
    dur()
    let geri: CGEventTapCallBack = { _, tur, olay, ben in
      guard let ben = ben else { return Unmanaged.passUnretained(olay) }
      return Unmanaged<Kisayol>.fromOpaque(ben).takeUnretainedValue().gelen(tur, olay) ? nil : Unmanaged.passUnretained(olay)
    }
    guard let m = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: 1 << CGEventType.keyDown.rawValue, callback: geri, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return gunluk("kısayol \(harf): tuşlar dinlenemiyor") }
    musluk = m
    CGEvent.tapEnable(tap: m, enable: Ekranda.finderOnde)
    let t = Thread { [weak self] in
      CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, m, 0), .commonModes)
      self?.dongu = CFRunLoopGetCurrent()
      CFRunLoopRun()
    }
    t.qualityOfService = .userInteractive
    t.start()
    uyari = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] n in
      guard let m = self?.musluk else { return }
      CGEvent.tapEnable(tap: m, enable: (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi)
    }
  }

  func dur() {
    if let u = uyari { NSWorkspace.shared.notificationCenter.removeObserver(u) }
    if let m = musluk { CGEvent.tapEnable(tap: m, enable: false); CFMachPortInvalidate(m) }
    if let d = dongu { CFRunLoopStop(d) }
    (uyari, musluk, dongu) = (nil, nil, nil)
  }

  private func gelen(_ tur: CGEventType, _ e: CGEvent) -> Bool {
    if tur == .tapDisabledByTimeout, let m = musluk { iz("kısayol \(harf): geç kaldı"); CGEvent.tapEnable(tap: m, enable: true); return false }
    guard tur == .keyDown, e.flags.intersection([.maskCommand, .maskAlternate, .maskShift, .maskControl]) == yaninda else { return false }
    var n = 0, h = [UniChar](repeating: 0, count: 4)
    e.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &n, unicodeString: &h)
    guard String(utf16CodeUnits: h, count: n).lowercased() == harf, benim(), !Ekranda.yaziyor else { return false }
    // Held down, it counts once.
    if e.getIntegerValueField(.keyboardEventAutorepeat) == 0 { DispatchQueue.main.async { [weak self] in if self?.calisiyor == true { self?.yap() } } }
    return true
  }

  /// Which key writes this letter on the keyboard of the person? On the main thread.
  static func tus(_ harf: String) -> CGKeyCode? {
    guard let k = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(), let p = TISGetInputSourceProperty(k, kTISPropertyUnicodeKeyLayoutData) else { return nil }
    let veri = Unmanaged<CFData>.fromOpaque(p).takeUnretainedValue() as Data
    return veri.withUnsafeBytes { b -> CGKeyCode? in
      guard let d = b.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
      for t in UInt16(0)..<51 {
        var olu = UInt32(0), n = 0, h = [UniChar](repeating: 0, count: 4)
        if UCKeyTranslate(d, t, UInt16(kUCKeyActionDown), 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask), &olu, 4, &n, &h) == noErr, String(utf16CodeUnits: h, count: n) == harf { return t }
      }
      return nil
    }
  }

  static func bas(_ kod: CGKeyCode, _ yaninda: CGEventFlags) {
    guard let pid = FinderGozu.pid else { return }
    for basili in [true, false] { let t = CGEvent(keyboardEventSource: nil, virtualKey: kod, keyDown: basili); t?.flags = yaninda; t?.postToPid(pid) }
  }
}
