import AppKit

/// A script for Finder, compiled once. Its parts are called by name, always in lower case. Only on the main thread.
final class Betik {
  private let metin: String
  init(_ metin: String) { self.metin = metin }

  private lazy var betik: NSAppleScript? = {
    let s = NSAppleScript(source: metin)
    var hata: NSDictionary?
    if s?.compileAndReturnError(&hata) != true { gunluk("betik: \(hata ?? [:])") }
    return s
  }()

  func cagir(_ ad: String, _ degerler: [NSAppleEventDescriptor]) -> NSAppleEventDescriptor? {
    let kod = { (s: String) -> UInt32 in s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
    let liste = NSAppleEventDescriptor.list()
    for (i, d) in degerler.enumerated() { liste.insert(d, at: i + 1) }
    let olay = NSAppleEventDescriptor(eventClass: kod("ascr"), eventID: kod("psbr"), targetDescriptor: nil, returnID: -1, transactionID: 0)
    olay.setParam(NSAppleEventDescriptor(string: ad), forKeyword: kod("snam"))
    olay.setParam(liste, forKeyword: kod("----"))
    var hata: NSDictionary?
    let sonuc = betik?.executeAppleEvent(olay, error: &hata)
    if let hata = hata { gunluk("\(ad): \(hata[NSAppleScript.errorNumber] ?? "?") \(hata[NSAppleScript.errorMessage] ?? "")"); return nil }
    return sonuc
  }
}

/// Asks Finder things and tells it things, through Apple Events. Only on the main thread.
final class FinderBag {
  struct Pencere { var id: Int; var yol: String; var gorunum: Gorunum }
  struct Yer { var id: Int; var alan: CGRect }

  private static let metin = """
  on oku()
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        if (count of Finder windows) is 0 then return {}
        set w to front Finder window
        try
          set y to POSIX path of (target of w as alias)
        on error
          return {}
        end try
        set b to current view of w
        if b is icon view then
          set b to "simge"
        else if b is list view then
          set b to "liste"
        else if b is column view then
          set b to "sutun"
        else
          set b to "galeri"
        end if
        set s to 64
        -- Never the options of a list here: after that, Finder shows the wrong page in its own view options (⌘J).
        if b is "simge" then
          try
            set s to icon size of icon view options of w
          end try
        end if
        return {id of w, y, b, s}
      end tell
    end timeout
  end oku

  on pencereler()
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set r to {}
        repeat with n in (get id of every Finder window)
          try
            set k to bounds of Finder window id n
            set r to r & {contents of n, item 1 of k, item 2 of k, item 3 of k, item 4 of k}
          end try
        end repeat
        return r
      end tell
    end timeout
  end pencereler

  on yerlestir(n, a, b, c, d)
    with timeout of 3 seconds
      tell application id "com.apple.finder" to set bounds of Finder window id n to {a, b, c, d}
    end timeout
  end yerlestir

  -- 0: was so already, 1: shows when the folder is entered again, 2: shows now
  on boyutlar(n, olsun, yenile)
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set w to Finder window id n
        if calculates folder sizes of list view options of w is olsun then
          if not yenile then return 0
        else
          set calculates folder sizes of list view options of w to olsun
        end if
        if (count of (get selection)) > 0 then return 1
        try
          set k to target of w
          set target of w to container of k
          set target of w to k
          if current view of w is not list view then set current view of w to list view
        on error
          return 1
        end try
        return 2
      end tell
    end timeout
  end boyutlar

  on yollar()
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set r to {}
        repeat with n in (get id of every Finder window)
          try
            set r to r & {POSIX path of (target of Finder window id n as alias)}
          end try
        end repeat
        return r
      end tell
    end timeout
  end yollar

  on uygula(n, b, s)
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set w to Finder window id n
        if b is "simge" then
          if current view of w is not icon view then set current view of w to icon view
          if icon size of icon view options of w is not s then set icon size of icon view options of w to s
        else if b is "liste" then
          if current view of w is not list view then set current view of w to list view
        else if b is "sutun" then
          set current view of w to column view
        else
          set current view of w to flow view
        end if
      end tell
    end timeout
  end uygula
  """

  private let betik = Betik(FinderBag.metin)

  /// The front window, unless it shows something that is not a folder, such as a search.
  func onPencere() -> Pencere? {
    guard let d = betik.cagir("oku", []), d.numberOfItems == 4, let yol = d.atIndex(2)?.stringValue, let bicim = d.atIndex(3)?.stringValue else { return nil }
    let g = Gorunum(bicim: bicim, simge: Int(d.atIndex(4)?.int32Value ?? 64))
    return Pencere(id: Int(d.atIndex(1)?.int32Value ?? 0), yol: yol, gorunum: g)
  }

  func pencereler() -> [Yer] {
    guard let d = betik.cagir("pencereler", []) else { return [] }
    // Five numbers each: the window, then left, top, right and bottom
    var r = [Yer]()
    for i in 0..<d.numberOfItems / 5 {
      let s: [Int] = (1...5).map { (k: Int) -> Int in Int(d.atIndex(i * 5 + k)?.int32Value ?? 0) }
      r.append(Yer(id: s[0], alan: CGRect(x: s[1], y: s[2], width: s[3] - s[1], height: s[4] - s[2])))
    }
    return r
  }

  func yerlestir(_ n: Int, _ k: CGRect) {
    let s: [Int] = [n, Int(k.minX), Int(k.minY), Int(k.maxX), Int(k.maxY)]
    _ = betik.cagir("yerlestir", s.map { NSAppleEventDescriptor(int32: Int32($0)) })
  }
  /// Folder sizes in the list of this window. A folder with list settings of its own doesn't follow the general setting.
  func boyutlar(_ n: Int, _ olsun: Bool, yenile: Bool = false) -> Int? { (betik.cagir("boyutlar", [.init(int32: Int32(n)), .init(boolean: olsun), .init(boolean: yenile)])?.int32Value).map { Int($0) } }
  func yollar() -> [String] {
    guard let d = betik.cagir("yollar", []), d.numberOfItems > 0 else { return [] }
    return (1...d.numberOfItems).compactMap { d.atIndex($0)?.stringValue }
  }

  func uygula(_ g: Gorunum, pencere: Int) {
    _ = betik.cagir("uygula", [.init(int32: Int32(pencere)), .init(string: g.bicim), .init(int32: Int32(g.simge))])
  }
}

/// What macOS has allowed.
enum Izin {
  static var erisim: Bool { AXIsProcessTrusted() }

  static func erisimIste() {
    _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
  }

  /// May Finder be controlled? With `sor` macOS asks the person, and this waits for the answer, so never on the main thread.
  static func finder(sor: Bool) -> Bool {
    let hedef = NSAppleEventDescriptor(bundleIdentifier: "com.apple.finder")
    guard let d = hedef.aeDesc else { return false }
    return AEDeterminePermissionToAutomateTarget(d, typeWildCard, typeWildCard, sor) == noErr
  }

  static func ayarAc(_ bolum: String) {
    if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(bolum)") { NSWorkspace.shared.open(u) }
  }
}

/// Troubles go into ~/Library/Logs/Finder Usta.log. The file starts anew when it gets big.
func gunluk(_ s: String) {
  let u = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Logs/Finder Usta.log")
  var d = (try? Data(contentsOf: u)) ?? Data()
  if d.count > 200_000 { d = Data() }
  d.append(Data("\(ISO8601DateFormatter().string(from: Date())) \(s)\n".utf8))
  try? d.write(to: u)
}

/// Every step, only when "ayrinti" is set for a test.
func iz(_ s: @autoclosure () -> String) { if UserDefaults.standard.bool(forKey: "ayrinti") { gunluk(s()) } }
