import AppKit

/// Makes an empty text file where the person has clicked. The menu entry itself lives in a small extension (`Ek/Menu.swift`), because only that way it gets into Finder's menu.
final class YeniTxt {
  static let ek = "local.finderusta.app.menu", haber = Notification.Name("local.finderusta.app.yenitxt")
  private static let metin = """
  on yap(p, masa)
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set k to (POSIX file p) as alias
        set n to "Yeni metin.txt"
        set i to 2
        repeat while exists item n of k
          set n to "Yeni metin " & i & ".txt"
          set i to i + 1
        end repeat
        set f to make new file at k with properties {name:n}
        -- On the desktop this would open a window.
        if not masa then select f
        return n
      end tell
    end timeout
  end yap

  on secili(n)
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set s to (get selection)
        return (count of s) is 1 and name of item 1 of s is n
      end tell
    end timeout
  end secili
  """
  private let betik = Betik(YeniTxt.metin)
  private var uyari: NSObjectProtocol?
  var calisiyor: Bool { uyari != nil }
  /// Is the snake on? Then the new file first goes to its place.
  var yilan = false

  func basla() {
    dur()
    uyari = DistributedNotificationCenter.default().addObserver(forName: YeniTxt.haber, object: nil, queue: .main) { [weak self] n in if let y = n.object as? String { self?.yap(y) } }
    let ek = Bundle.main.bundleURL.appendingPathComponent("Contents/PlugIns/FinderUstaMenu.appex").path
    YeniTxt.pluginkit([["-a", ek], ["-e", "use", "-i", YeniTxt.ek]])
  }

  /// Takes the entry out of the menu.
  static func kapat() { pluginkit([["-e", "ignore", "-i", ek]]) }

  func dur() {
    guard let u = uyari else { return }
    DistributedNotificationCenter.default().removeObserver(u)
    uyari = nil
    YeniTxt.kapat()
  }

  /// macOS keeps the list of extensions. This is its own tool for it.
  private static func pluginkit(_ isler: [[String]]) {
    DispatchQueue.global().async {
      for a in isler {
        let p = Process()
        (p.executableURL, p.arguments) = (URL(fileURLWithPath: "/usr/bin/pluginkit"), a)
        (p.standardOutput, p.standardError) = (FileHandle.nullDevice, FileHandle.nullDevice)
        do { try p.run(); p.waitUntilExit() } catch { gunluk("ek: \(error.localizedDescription)") }
        if p.terminationStatus != 0 { gunluk("ek: \(a) \(p.terminationStatus)") }
      }
    }
  }

  private func yap(_ yol: String) {
    let masa = yol == FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first?.path && YeniTxt.masada()
    guard let ad = betik.cagir("yap", [.init(string: yol), .init(boolean: masa)])?.stringValue else { return NSSound.beep() }
    iz("yeni txt \(yol)/\(ad)")
    // The name is ready to be typed, as on Windows.
    DispatchQueue.main.asyncAfter(deadline: .now() + (masa ? (yilan ? 1.6 : 0.8) : 0.4)) {
      if masa { YeniTxt.masadaSec(ad) }
      guard let pid = FinderGozu.pid, NSWorkspace.shared.frontmostApplication?.processIdentifier == pid, self.betik.cagir("secili", [.init(string: ad)])?.booleanValue == true else { return }
      for basili in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: basili)?.postToPid(pid) }
    }
  }

  /// Was the menu opened on the desktop itself, and not in a window that shows it?
  private static func masada() -> Bool {
    guard let pid = FinderGozu.pid else { return false }
    let w = Ekranda.al(AXUIElementCreateApplication(pid), kAXFocusedWindowAttribute)
    return w.map { Ekranda.yazi($0 as! AXUIElement, kAXIdentifierAttribute) != "FinderWindow" } ?? true
  }

  /// Selects a file on the desktop without a window.
  private static func masadaSec(_ ad: String) {
    guard let pid = FinderGozu.pid else { return }
    for a in Ekranda.cocuklar(AXUIElementCreateApplication(pid)) where Ekranda.yazi(a, kAXRoleAttribute) == kAXScrollAreaRole {
      for g in Ekranda.cocuklar(a) {
        let hepsi = Ekranda.icinde(g, 2), adi = { (e: AXUIElement) -> String? in (Ekranda.al(e, kAXURLAttribute) as? URL).flatMap { ($0 as NSURL).filePathURL?.lastPathComponent } }
        guard let i = hepsi.first(where: { adi($0) == ad || Ekranda.yazi($0, "AXFilename") == ad }) else { iz("masada yok: \(hepsi.map { Ekranda.yazi($0, "AXFilename") })"); continue }
        let r = AXUIElementSetAttributeValue(g, kAXSelectedChildrenAttribute as CFString, [i] as CFArray)
        let q = r == .success ? r : AXUIElementSetAttributeValue(i, kAXSelectedAttribute as CFString, kCFBooleanTrue)
        iz("masada seçildi: \(r.rawValue) \(q.rawValue)")
      }
    }
  }
}
