import AppKit

/// Makes an empty text file where the person has clicked. The menu entry itself lives in a small extension (`Ek/Menu.swift`), because only that way it gets into Finder's menu.
final class YeniTxt {
  static let ek = "local.finderusta.app.menu", haber = Notification.Name("local.finderusta.app.yenitxt")
  private static let metin = """
  on yap(p)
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
        select f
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

  func dur() {
    guard let u = uyari else { return }
    DistributedNotificationCenter.default().removeObserver(u)
    uyari = nil
    YeniTxt.pluginkit([["-e", "ignore", "-i", YeniTxt.ek]])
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
    guard let ad = betik.cagir("yap", [.init(string: yol)])?.stringValue else { return NSSound.beep() }
    iz("yeni txt \(yol)/\(ad)")
    let masa = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first?.path
    // The name is ready to be typed, as on Windows.
    DispatchQueue.main.asyncAfter(deadline: .now() + (yilan && yol == masa ? 1.6 : 0.4)) {
      guard let pid = FinderGozu.pid, NSWorkspace.shared.frontmostApplication?.processIdentifier == pid, self.betik.cagir("secili", [.init(string: ad)])?.booleanValue == true else { return }
      for basili in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: basili)?.postToPid(pid) }
    }
  }
}
