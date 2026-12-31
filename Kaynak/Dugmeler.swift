import AppKit
import CoreServices

/// What the buttons in Finder's toolbar do. Each one is a small program of its own (`Ek/Dugme.swift`) that only says it was pressed.
final class Dugmeler {
  static let haber = Notification.Name("local.finderusta.app.dugme"), hepsi = ["duz", "filmler", "yeniler", "gizli"]
  private static let metin = """
  on on_()
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        if (count of Finder windows) is 0 then return {}
        set w to front Finder window
        set y to ""
        try
          set y to POSIX path of (target of w as alias)
        end try
        set k to bounds of w
        return {id of w as integer, y, item 1 of k, item 2 of k, item 3 of k, item 4 of k}
      end tell
    end timeout
  end on_

  on ara(y)
    with timeout of 5 seconds
      tell application id "com.apple.finder" to open ((POSIX file y) as alias)
    end timeout
  end ara

  on duzelt(n, a, b, c, d)
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set w to Finder window id n
        set bounds of w to {a, b, c, d}
        if current view of w is not list view then set current view of w to list view
      end tell
    end timeout
  end duzelt

  on kapat(n)
    with timeout of 3 seconds
      tell application id "com.apple.finder" to close Finder window id n
    end timeout
  end kapat
  """
  private struct On {
    let id: Int, yol: String, yer: [Int]
    /// Finder has no folder to name for a search, or names the file it is kept in.
    var aramaMi: Bool { yol.isEmpty || yol.hasSuffix(".savedSearch") }
  }
  private let betik = Betik(Dugmeler.metin), kuyruk = DispatchQueue(label: "local.finderusta.dugme", qos: .userInitiated)
  private var uyari: NSObjectProtocol?
  /// Which are switched on
  var acik = Set<String>()
  var calisiyor: Bool { uyari != nil }
  static let klasor = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Finder Usta/Aramalar", isDirectory: true)

  func basla() {
    dur()
    uyari = DistributedNotificationCenter.default().addObserver(forName: Dugmeler.haber, object: nil, queue: .main) { [weak self] n in
      guard let d = n.object as? String else { return }
      // Not inside the message itself: Finder is still waiting for the button.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self?.basildi(d) }
    }
  }
  func dur() {
    if let u = uyari { DistributedNotificationCenter.default().removeObserver(u) }
    uyari = nil
  }

  private func basildi(_ d: String) {
    guard calisiyor, acik.contains(d) else { return }
    iz("düğme \(d)")
    switch d {
    case "gizli": if let t = Kisayol.tus(".") { Kisayol.bas(t, [.maskCommand, .maskShift]) } else { NSSound.beep() }
    case "yeniler": sirala()
    default: ara(d)
    }
  }

  private func on() -> On? {
    guard let d = betik.cagir("on_", []), d.numberOfItems == 6 else { return nil }
    return On(id: Int(d.atIndex(1)?.int32Value ?? 0), yol: d.atIndex(2)?.stringValue ?? "", yer: (3...6).map { Int(d.atIndex($0)?.int32Value ?? 0) })
  }

  // MARK: Everything flat, only films

  /// Searches that are open: which kind, and the folder they are about
  private var aramalar = [Int: (tur: String, klasor: String)]()

  /// macOS finds the files, so the window shows the real ones, to be opened, moved and deleted as ever. It lies exactly on the window of the folder, which stays as it is.
  private func ara(_ tur: String) {
    guard var o = on() else { return NSSound.beep() }
    if let a = aramalar[o.id], o.aramaMi {
      // Pressed again: back to the folder
      _ = betik.cagir("kapat", [.init(int32: Int32(o.id))])
      aramalar[o.id] = nil
      if a.tur == tur { return iz("arama kapandı") }
      o = On(id: 0, yol: a.klasor, yer: o.yer)
    }
    var k: ObjCBool = false
    guard o.yol.hasPrefix("/"), !o.yol.hasSuffix(".savedSearch"), FileManager.default.fileExists(atPath: o.yol, isDirectory: &k), k.boolValue else { return NSSound.beep() }
    let y = o.yol.count > 1 && o.yol.hasSuffix("/") ? String(o.yol.dropLast()) : o.yol
    guard let dosya = try? Dugmeler.aramaYaz(tur, y), betik.cagir("ara", [.init(string: dosya.path)]) != nil else { return NSSound.beep() }
    yerlestir(o, tur, y, 0)
    kuyruk.async { Dugmeler.tamamla(tur, y) }
  }

  private func yerlestir(_ eski: On, _ tur: String, _ klasor: String, _ deneme: Int) {
    if let y = on(), y.id != eski.id, y.aramaMi {
      aramalar[y.id] = (tur, klasor)
      _ = betik.cagir("duzelt", ([y.id] + eski.yer).map { .init(int32: Int32($0)) })
      return iz("arama açıldı \(tur) \(klasor)")
    }
    guard deneme < 40 else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.yerlestir(eski, tur, klasor, deneme + 1) }
  }

  private static let uzantilar = ["mkv", "webm", "flv", "avi", "wmv", "mp4", "m4v", "mov", "mpg", "mpeg", "vob", "mts", "m2ts", "3gp", "ogv", "divx", "asf"]
  static func soru(_ tur: String) -> String {
    let klasorDegil = "(kMDItemContentTypeTree != \"public.folder\")"
    guard tur == "filmler" else { return klasorDegil }
    return "(kMDItemContentTypeTree == \"public.movie\"" + uzantilar.map { " || kMDItemFSName == \"*.\($0)\"c" }.joined() + ")"
  }

  private static func aramaYaz(_ tur: String, _ y: String) throws -> URL {
    let ad = (tur == "duz" ? "Tüm dosyalar" : "Videolar") + " – " + (y == "/" ? "Disk" : (y as NSString).lastPathComponent), s = soru(tur)
    // A folder for each, so that equal names don't get in each other's way
    let no = y.utf8.reduce(UInt64(5381)) { ($0 &* 33) ^ UInt64($1) }, k = klasor.appendingPathComponent(String(no, radix: 36), isDirectory: true)
    try FileManager.default.createDirectory(at: k, withIntermediateDirectories: true)
    let d: [String: Any] = ["CompatibleVersion": 1, "RawQuery": s,
      "RawQueryDict": ["FinderFilesOnly": false, "RawQuery": s, "SearchScopes": [y], "UserFilesOnly": false],
      "SearchCriteria": ["FXScopeArrayOfPaths": [y], "CurrentFolderPath": [y]]]
    var u = k.appendingPathComponent(String(ad.prefix(120)) + ".savedSearch")
    try PropertyListSerialization.data(fromPropertyList: d, format: .xml, options: 0).write(to: u)
    var g = URLResourceValues()
    g.hasHiddenExtension = true
    try? u.setResourceValues(g)
    return u
  }

  /// The list is only as good as the index of macOS. So this looks itself, has macOS take in what is missing, and says so if that doesn't help.
  private static func tamamla(_ tur: String, _ y: String) {
    var var_ = [String: String]()
    let k: Set<URLResourceKey> = [.isDirectoryKey, .isPackageKey], u = URL(fileURLWithPath: y, isDirectory: true)
    for case let x as URL in FileManager.default.enumerator(at: u, includingPropertiesForKeys: Array(k), options: [.skipsHiddenFiles, .skipsPackageDescendants]) ?? .init() {
      guard let d = try? x.resourceValues(forKeys: k), d.isDirectory != true || d.isPackage == true else { continue }
      if tur == "filmler", !uzantilar.contains(x.pathExtension.lowercased()) { continue }
      var_[x.resolvingSymlinksInPath().path.precomposedStringWithCanonicalMapping] = x.path
      if var_.count > 100_000 { return }
    }
    let eksik = { () -> [String] in
      guard let m = MDQueryCreate(nil, soru(tur) as CFString, nil, nil) else { return [] }
      MDQuerySetSearchScope(m, [y] as CFArray, 0)
      guard MDQueryExecute(m, CFOptionFlags(kMDQuerySynchronous.rawValue)) else { return Array(var_.values) }
      var e = var_
      for i in 0..<MDQueryGetResultCount(m) {
        guard let p = MDQueryGetResultAtIndex(m, i), let s = MDItemCopyAttribute(Unmanaged<MDItem>.fromOpaque(p).takeUnretainedValue(), kMDItemPath) as? String else { continue }
        e[URL(fileURLWithPath: s.hasPrefix("/System/Volumes/Data/") ? String(s.dropFirst(20)) : s).resolvingSymlinksInPath().path.precomposedStringWithCanonicalMapping] = nil
      }
      return Array(e.values)
    }
    var e = eksik()
    iz("arama \(tur): \(var_.count) dosya, dizinde olmayan \(e.count)")
    if e.isEmpty { return }
    for b in stride(from: 0, to: min(e.count, 20_000), by: 200) {
      let p = Process()
      (p.executableURL, p.arguments) = (URL(fileURLWithPath: "/usr/bin/mdimport"), Array(e[b..<min(b + 200, e.count)]))
      (p.standardOutput, p.standardError) = (FileHandle.nullDevice, FileHandle.nullDevice)
      if (try? p.run()) != nil { p.waitUntilExit() }
    }
    for _ in 0..<10 where !e.isEmpty { sleep(2); e = eksik() }
    iz("arama \(tur): sonunda eksik \(e.count)")
    if e.isEmpty { return }
    CFUserNotificationDisplayNotice(0, kCFUserNotificationNoteAlertLevel, nil, nil, nil, "Listede \(e.count) dosya eksik" as CFString, "macOS bu klasörü henüz tam dizine almamış (Spotlight). Dosyalar yerinde duruyor, sadece bu listede görünmüyor." as CFString, "Tamam" as CFString)
  }

  // MARK: Newest first

  /// Finder's own menu "Sort by": the letters 0 to 7 with ⌃⌥⌘ are the same in every language, 4 is the date added.
  private func sirala() {
    guard let pid = FinderGozu.pid, let o = on(), let cubuk = Ekranda.al(AXUIElementCreateApplication(pid), kAXMenuBarAttribute) else { return NSSound.beep() }
    let harf = { (e: AXUIElement) -> String? in
      let s = Ekranda.yazi(e, kAXMenuItemCmdCharAttribute)
      return (Ekranda.al(e, kAXMenuItemCmdModifiersAttribute) as? Int) == 6 && s.count == 1 && "01234567".contains(s) ? s : nil
    }
    var liste = [String: AXUIElement]()
    ara: for m in Ekranda.cocuklar(cubuk as! AXUIElement) {
      for menu in Ekranda.cocuklar(m) { for o in Ekranda.cocuklar(menu) { for alt in Ekranda.cocuklar(o) {
        let l = Ekranda.cocuklar(alt)
        guard l.contains(where: { harf($0) == "4" }) else { continue }
        for x in l { if let h = harf(x) { liste[h] = x } }
        break ara
      } } }
    }
    let simdi = liste.first { !Ekranda.yazi($0.value, kAXMenuItemMarkCharAttribute).isEmpty }?.key
    var eski = UserDefaults.standard.dictionary(forKey: "siraEski") as? [String: String] ?? [:]
    let yeni: String
    if simdi == "4" { yeni = eski.removeValue(forKey: o.yol) ?? "1" } else {
      yeni = "4"
      if eski.count > 300 { eski = [:] }
      eski[o.yol] = simdi ?? "0"
    }
    guard let e = liste[yeni], AXUIElementPerformAction(e, kAXPressAction as CFString) == .success else { return NSSound.beep() }
    UserDefaults.standard.set(eski, forKey: "siraEski")
    iz("sıra \(simdi ?? "-") -> \(yeni)")
  }
}
