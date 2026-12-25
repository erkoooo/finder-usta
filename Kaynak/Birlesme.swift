import Foundation

/// A path that keeps every name exactly as it is on the disk. `URL` rewrites letters like "ş" and "ü", and a moved file would then have another spelling.
struct Yol: Hashable {
  let path: String
  init(_ p: String) { path = p.count > 1 && p.hasSuffix("/") ? String(p.dropLast()) : p }
  init(_ u: URL) { self.init(u.path) }
  var url: URL { URL(fileURLWithPath: path) }
  var lastPathComponent: String { path.split(separator: "/").last.map(String.init) ?? "/" }
  var pathExtension: String { (lastPathComponent as NSString).pathExtension }
  func deletingLastPathComponent() -> Yol { let i = path.lastIndex(of: "/") ?? path.startIndex; return Yol(i == path.startIndex ? "/" : String(path[..<i])) }
  func appendingPathComponent(_ s: String) -> Yol { Yol(path == "/" ? "/" + s : path + "/" + s) }
}

/// Puts a folder into another one of the same name. First it only looks (`init`), then it does what was decided.
/// Nothing is ever overwritten and nothing is lost: what has to make room goes to the Trash.
struct Birlesme {
  enum Karar { case degistir, ikisi, atla }
  struct Cakisma { let gelen: Yol, duran: Yol }
  enum Hata: Error { case okunamadi(Yol) }

  let kaynak: Yol, hedef: Yol
  /// Whole files and folders that the target doesn't have, and the folder they belong in
  private(set) var yeni = [(ne: Yol, nereye: Yol)]()
  /// The same name on both sides, at least one of them is a file
  private(set) var cakisan = [Cakisma]()
  /// The folders of the source that exist on both sides, the outer ones first
  private(set) var ortak = [Yol]()
  /// Both are on the same disk, so moving only changes names.
  let ayniDisk: Bool

  /// Finder's own notes about a folder. They are not worth a question.
  static func onemsiz(_ ad: String) -> Bool { ad == ".DS_Store" || ad.hasPrefix("._") || ad == ".localized" || ad == "Icon\r" }
  static func klasorMu(_ u: Yol) -> Bool {
    guard let d = try? u.url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey]) else { return false }
    return d.isDirectory == true && d.isPackage != true && d.isSymbolicLink != true
  }
  private static func disk(_ u: Yol) -> dev_t? { var s = stat(); return lstat(u.path, &s) == 0 ? s.st_dev : nil }
  static func varMi(_ u: Yol) -> Bool { var s = stat(); return lstat(u.path, &s) == 0 }

  init(kaynak: Yol, hedef: Yol) throws {
    (self.kaynak, self.hedef) = (kaynak, hedef)
    ayniDisk = Birlesme.disk(kaynak) != nil && Birlesme.disk(kaynak) == Birlesme.disk(hedef)
    let duyarli = (try? hedef.url.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey]))?.volumeSupportsCaseSensitiveNames ?? false
    let anahtar = { (s: String) -> String in let n = s.precomposedStringWithCanonicalMapping; return duyarli ? n : n.lowercased() }
    var sira = [(kaynak, hedef)]
    while !sira.isEmpty {
      let (k, h) = sira.removeFirst()
      guard let kler = Birlesme.icindekiler(k) else { throw Hata.okunamadi(k) }
      guard let hler = Birlesme.icindekiler(h) else { throw Hata.okunamadi(h) }
      ortak.append(k)
      let duranlar = Dictionary(hler.map { (anahtar($0.lastPathComponent), $0) }, uniquingKeysWith: { a, _ in a })
      for u in kler.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) where !Birlesme.onemsiz(u.lastPathComponent) {
        guard let d = duranlar[anahtar(u.lastPathComponent)] else { yeni.append((u, h)); continue }
        if Birlesme.klasorMu(u), Birlesme.klasorMu(d) { sira.append((u, d)) } else { cakisan.append(Cakisma(gelen: u, duran: d)) }
      }
    }
  }

  /// Straight from the system: FileManager respells the names as well.
  private static func icindekiler(_ u: Yol) -> [Yol]? {
    guard let d = opendir(u.path) else { return nil }
    defer { closedir(d) }
    var r = [Yol]()
    while let e = readdir(d) {
      let ad = withUnsafeBytes(of: &e.pointee.d_name) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
      if ad != ".", ad != ".." { r.append(u.appendingPathComponent(ad)) }
    }
    return r
  }

  // MARK: Doing it

  /// Changes the place or the name. Refuses if something is there already.
  static func adDegistir(_ a: Yol, _ b: Yol) throws {
    let ayni = a.path.withCString { x in b.path.withCString { y in renamex_np(x, y, UInt32(RENAME_EXCL)) } }
    if ayni == 0 { return }
    // Sticks don't know this way. There it has to be looked up first.
    if errno == ENOTSUP || errno == EINVAL, !varMi(b), rename(a.path, b.path) == 0 { return }
    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EEXIST)
  }

  /// - Returns: where it is now, so that it can come back
  static func cope(_ u: Yol) throws -> Yol {
    var y: NSURL?
    try FileManager.default.trashItem(at: u.url, resultingItemURL: &y)
    return y.map { Yol($0 as URL) } ?? u
  }

  /// "film.mkv" becomes "film 2.mkv", or the next number that is free in all these folders.
  static func bosAd(_ u: Yol, _ klasorler: [Yol]) -> String {
    let uzanti = u.pathExtension, kok = uzanti.isEmpty ? u.lastPathComponent : String(u.lastPathComponent.dropLast(uzanti.count + 1))
    var n = 2
    while true {
      let ad = uzanti.isEmpty ? "\(kok) \(n)" : "\(kok) \(n).\(uzanti)"
      if !klasorler.contains(where: { varMi($0.appendingPathComponent(ad)) }) { return ad }
      n += 1
    }
  }

  /// Moves everything on the same disk. Takes no time, however big the files are.
  /// - Parameter kararlar: one for each of `cakisan`
  /// - Returns: what didn't work
  func tasi(_ kararlar: [Karar]) -> [String] {
    var hatalar = [String]()
    let dene = { (u: Yol, f: () throws -> Void) in do { try f() } catch { hatalar.append("\(u.lastPathComponent): \(error.localizedDescription)") } }
    for (ne, nereye) in yeni { dene(ne) { try Birlesme.adDegistir(ne, nereye.appendingPathComponent(ne.lastPathComponent)) } }
    for (c, k) in zip(cakisan, kararlar) {
      let klasor = c.duran.deletingLastPathComponent()
      switch k {
      case .atla: break
      case .ikisi: dene(c.gelen) { try Birlesme.adDegistir(c.gelen, klasor.appendingPathComponent(Birlesme.bosAd(c.gelen, [klasor]))) }
      case .degistir: dene(c.gelen) {
        let cop = try Birlesme.cope(c.duran)
        do { try Birlesme.adDegistir(c.gelen, klasor.appendingPathComponent(c.gelen.lastPathComponent)) } catch { try? Birlesme.adDegistir(cop, c.duran); throw error }
      }
      }
    }
    bosalaniKaldir()
    return hatalar
  }

  /// The source folders that are empty now go away. A folder with anything left in it stays.
  func bosalaniKaldir() {
    for u in ortak.reversed() {
      guard let kalan = Birlesme.icindekiler(u), kalan.allSatisfy({ Birlesme.onemsiz($0.lastPathComponent) }) else { continue }
      kalan.forEach { unlink($0.path) }
      rmdir(u.path)
    }
  }

  /// Copies, or moves to another disk. Finder does the copying, so it shows its own progress and can be stopped there.
  /// Not on the main thread: this waits until Finder is done.
  func kopyala(_ kararlar: [Karar], tasima: Bool, finder: (_ neler: [URL], _ nereye: URL) throws -> Void) -> [String] {
    var hatalar = [String](), isler = [(nereye: Yol, neler: [Yol])](), kenara = [(eski: Yol, yer: Yol)](), copte = [(eski: Yol, yer: Yol)]()
    let ekle = { (u: Yol, h: Yol) in if let i = isler.firstIndex(where: { $0.nereye == h }) { isler[i].neler.append(u) } else { isler.append((h, [u])) } }
    yeni.forEach { ekle($0.ne, $0.nereye) }
    for (c, k) in zip(cakisan, kararlar) where k != .atla {
      let klasor = c.duran.deletingLastPathComponent()
      do {
        if k == .degistir { copte.append((c.duran, try Birlesme.cope(c.duran))) } else {
          // The old one steps aside under a good name. Afterwards the two change names, so that the new one has the number.
          let y = klasor.appendingPathComponent(Birlesme.bosAd(c.gelen, [klasor]))
          try Birlesme.adDegistir(c.duran, y)
          kenara.append((c.duran, y))
        }
        ekle(c.gelen, klasor)
      } catch { hatalar.append("\(c.gelen.lastPathComponent): \(error.localizedDescription)") }
    }
    for i in isler {
      do {
        try finder(i.neler.map { $0.url }, i.nereye.url)
        guard tasima else { continue }
        // Only what has really arrived leaves its old place, and only into the Trash.
        for u in i.neler where Birlesme.boyu(u) == Birlesme.boyu(i.nereye.appendingPathComponent(u.lastPathComponent)) { _ = try Birlesme.cope(u) }
      } catch { hatalar.append(error.localizedDescription); break }
    }
    // Nothing came in its place, so the old one comes back.
    for (eski, yer) in copte where !Birlesme.varMi(eski) { try? Birlesme.adDegistir(yer, eski) }
    for (eski, yer) in kenara {
      let ara = eski.deletingLastPathComponent().appendingPathComponent(".finderusta-\(UUID().uuidString)")
      if !Birlesme.varMi(eski) { try? Birlesme.adDegistir(yer, eski); continue }
      guard (try? Birlesme.adDegistir(yer, ara)) != nil else { continue }
      try? Birlesme.adDegistir(eski, yer)
      try? Birlesme.adDegistir(ara, Birlesme.varMi(eski) ? yer : eski)
    }
    if tasima { bosalaniKaldir() }
    return hatalar
  }

  /// All bytes in it, and how many files there are
  private static func boyu(_ u: Yol) -> [Int]? {
    guard varMi(u) else { return nil }
    let bak = { (u: URL) -> Int in (try? u.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0 }
    var toplam = bak(u.url), sayi = 1
    for case let a as URL in FileManager.default.enumerator(at: u.url, includingPropertiesForKeys: [.fileSizeKey, .isDirectoryKey]) ?? .init() where !onemsiz(a.lastPathComponent) {
      sayi += 1
      if (try? a.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory != true { toplam += bak(a) }
    }
    return [toplam, sayi]
  }
}
