import AppKit

/// ⇧⌘T opens the window again that was closed last, then the one before, as browsers do with their tabs.
final class SonKapanan {
  private static let metin = """
  on hepsi()
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set r to {}
        repeat with n in (get id of every Finder window)
          try
            set k to bounds of Finder window id n
            set r to r & {n as integer, item 1 of k, item 2 of k, item 3 of k, item 4 of k, POSIX path of (target of Finder window id n as alias)}
          end try
        end repeat
        return r
      end tell
    end timeout
  end hepsi

  on ac(y, a, b, c, d)
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set w to make new Finder window to ((POSIX file y) as alias)
        set bounds of w to {a, b, c, d}
        return id of w
      end tell
    end timeout
  end ac
  """
  private let betik = Betik(SonKapanan.metin), izci: Izci
  private var defter = KapananDefteri(), pid: pid_t?, bekleyen: DispatchWorkItem?
  private lazy var gozu = FinderGozu([kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification, kAXMainWindowChangedNotification, kAXTitleChangedNotification, kAXWindowMovedNotification, kAXWindowResizedNotification]) { [weak self] _ in self?.birazdan() }
  private lazy var tus = Kisayol("t", [.maskCommand, .maskShift], benim: { true }) { [weak self] in self?.geriAc() }
  var calisiyor: Bool { tus.calisiyor }

  init(_ izci: Izci) { self.izci = izci }

  func basla() {
    dur()
    tus.basla()
    gozu.basla()
    birazdan()
  }

  func dur() {
    tus.dur()
    gozu.dur()
    bekleyen?.cancel()
    defter = KapananDefteri()
  }

  private func birazdan() {
    bekleyen?.cancel()
    let i = DispatchWorkItem { [weak self] in self?.bak() }
    bekleyen = i
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: i)
  }

  private func bak() {
    // The window "Nereye?" opens for a moment is nobody's.
    if izci.bekler { return birazdan() }
    guard let d = betik.cagir("hepsi", []) else { return }
    // A new Finder: its windows weren't closed by the person.
    if pid != FinderGozu.pid { pid = FinderGozu.pid; defter.unut() }
    var l = [KapananDefteri.Pencere]()
    for i in stride(from: 1, to: d.numberOfItems, by: 6) {
      let s = (0..<5).map { Int(d.atIndex(i + $0)?.int32Value ?? 0) }
      if let y = d.atIndex(i + 5)?.stringValue { l.append(.init(id: s[0], yol: y, yer: Array(s[1...]))) }
    }
    defter.gor(l.filter { !$0.yol.hasSuffix(".savedSearch") })
  }

  private func geriAc() {
    bak()
    guard let p = defter.al({ FileManager.default.fileExists(atPath: $0) }) else { return NSSound.beep() }
    iz("geri aç \(p.yol)")
    if betik.cagir("ac", [.init(string: p.yol)] + p.yer.map { .init(int32: Int32($0)) }) == nil { NSSound.beep() }
    birazdan()
  }
}
