import AppKit

/// Moves by Finder without any window: Finder gets the order as from a script. It shows its progress and can take it back with ⌘Z.
/// To another disk Finder only copies for a script. The originals are then removed here, and only if every single file has arrived.
enum Tasi {
  enum Sonuc: Equatable {
    case tamam
    /// Better left to Finder's own ⌥⌘V: something there has the same name, or this app may not look at the files.
    case pencere
    /// Finder was stopped by hand. The originals are all still in their place.
    case durduruldu
    /// Not everything arrived. All originals are still in their place.
    case yarim(String)
  }

  struct Parca: Equatable {
    let yol: String, tur: mode_t, boy: Int64, zaman: Double, no: UInt64, disk: Int32
  }

  static func bilgi(_ yol: String) -> Parca? {
    var s = stat()
    guard lstat(yol, &s) == 0 else { return nil }
    return Parca(yol: yol, tur: s.st_mode & S_IFMT, boy: Int64(s.st_size), zaman: Double(s.st_mtimespec.tv_sec) + Double(s.st_mtimespec.tv_nsec) / 1e9, no: UInt64(s.st_ino), disk: s.st_dev)
  }

  private static func icinde(_ yol: String) -> [String]? {
    guard let d = opendir(yol) else { return nil }
    defer { closedir(d) }
    var r = [String]()
    errno = 0
    while let e = readdir(d) {
      let ad = withUnsafePointer(to: &e.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: Int(e.pointee.d_namlen) + 1) { String(cString: $0) } }
      if ad != ".", ad != ".." { r.append(ad) }
      errno = 0
    }
    return errno == 0 ? r : nil
  }

  /// Everything in it, a folder always before what is inside. Nothing if a part can't be read.
  static func agac(_ yol: String) -> [Parca]? {
    guard let p = bilgi(yol) else { return nil }
    switch p.tur {
    case S_IFREG: return access(yol, R_OK) == 0 ? [p] : nil
    case S_IFLNK: return [p]
    case S_IFDIR:
      guard let l = icinde(yol) else { return nil }
      var r = [p]
      for ad in l { guard let a = agac(yol + "/" + ad) else { return nil }; r += a }
      return r
    default: return nil
    }
  }

  /// Files that Finder makes for itself. They don't have to arrive.
  private static func onemsiz(_ yol: String, _ hepsi: Set<String>) -> Bool {
    let ad = (yol as NSString).lastPathComponent
    if ad == ".DS_Store" { return true }
    return ad.hasPrefix("._") && hepsi.contains((yol as NSString).deletingLastPathComponent + "/" + ad.dropFirst(2))
  }

  private static func ayniIcerik(_ a: String, _ b: String) -> Bool {
    let x = open(a, O_RDONLY), y = open(b, O_RDONLY)
    defer { if x >= 0 { close(x) }; if y >= 0 { close(y) } }
    guard x >= 0, y >= 0 else { return false }
    let n = 1 << 20
    var p = [UInt8](repeating: 0, count: n), q = p
    while true {
      let i = read(x, &p, n)
      guard i >= 0 else { return false }
      if i == 0 { return read(y, &q, 1) == 0 }
      var j = 0
      while j < i { let k = q.withUnsafeMutableBytes { read(y, $0.baseAddress! + j, i - j) }; guard k > 0 else { return false }; j += k }
      guard memcmp(p, q, i) == 0 else { return false }
    }
  }

  /// Is this file completely there? Finder gives a file its old date only when it is finished, so size and date tell. Without the date, every byte is compared.
  private static func vardi(_ p: Parca, _ hedef: String) -> Bool {
    guard let h = bilgi(hedef), h.tur == p.tur else { return false }
    switch p.tur {
    case S_IFDIR: return true
    case S_IFLNK: return (try? FileManager.default.destinationOfSymbolicLink(atPath: p.yol)) == (try? FileManager.default.destinationOfSymbolicLink(atPath: hedef))
    default: return h.boy == p.boy && (abs(h.zaman - p.zaman) < 2 || ayniIcerik(p.yol, hedef))
    }
  }

  /// - Returns: what is missing at the target, or has changed meanwhile. Nothing if all of it is there.
  static func eksik(_ agaclar: [[Parca]], _ klasor: String) -> String? {
    for a in agaclar {
      let kok = (a[0].yol as NSString).deletingLastPathComponent, hepsi = Set(a.map { $0.yol })
      for p in a where !onemsiz(p.yol, hepsi) {
        guard let s = bilgi(p.yol), s.no == p.no, s.tur == p.tur, p.tur == S_IFDIR || (s.boy == p.boy && s.zaman == p.zaman) else { return p.yol }
        guard vardi(p, klasor + (kok == "/" ? "/" : "") + p.yol.dropFirst(kok.count)) else { return p.yol }
      }
    }
    return nil
  }

  /// Removes exactly these files, one by one, and then folders only if they are empty. What came later stays.
  static func kaldir(_ agaclar: [[Parca]]) -> String? {
    var kalan: String?
    for a in agaclar {
      for p in a.reversed() {
        guard let s = bilgi(p.yol) else { continue }
        guard s.no == p.no, s.tur == p.tur, p.tur == S_IFDIR || p.tur == S_IFLNK || (p.yol as NSString).lastPathComponent == ".DS_Store" || (s.boy == p.boy && s.zaman == p.zaman) else { kalan = p.yol; continue }
        if (p.tur == S_IFDIR ? rmdir(p.yol) : unlink(p.yol)) == 0 { continue }
        // Finder may have written its own note about the folder meanwhile. Only that one may go too.
        if p.tur == S_IFDIR, icinde(p.yol) == [".DS_Store"], unlink(p.yol + "/.DS_Store") == 0, rmdir(p.yol) == 0 { continue }
        kalan = p.yol
      }
    }
    return kalan
  }

  /// Runs in the background and answers there.
  static func kos(_ neler: [String], _ klasor: String) -> Sonuc {
    guard let h = bilgi(klasor), h.tur == S_IFDIR, icinde(klasor) != nil else { return .pencere }
    var adlar = Set<String>(), uzak = [[Parca]]()
    for y in neler {
      let ad = (y as NSString).lastPathComponent
      guard let p = bilgi(y), adlar.insert(ad.precomposedStringWithCanonicalMapping.lowercased()).inserted, bilgi(klasor + "/" + ad) == nil, errno == ENOENT else { return .pencere }
      if p.disk == h.disk { continue }
      guard access((y as NSString).deletingLastPathComponent, W_OK) == 0, let a = agac(y) else { return .pencere }
      uzak.append(a)
    }
    let e = NSAppleEventDescriptor(eventClass: AEEventClass(kAECoreSuite), eventID: AEEventID(kAEMove), targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: Izci.finderKimligi), returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
    let l = NSAppleEventDescriptor.list()
    let belge = { (y: String) -> NSAppleEventDescriptor in let f = NSAppleEventDescriptor(fileURL: URL(fileURLWithPath: y)); return f.coerce(toDescriptorType: DescType(typeAlias)) ?? f }
    for y in neler { l.insert(belge(y), at: 0) }
    e.setParam(l, forKeyword: AEKeyword(keyDirectObject))
    e.setParam(belge(klasor), forKeyword: AEKeyword(keyAEInsertHere))
    let cevap: NSAppleEventDescriptor
    do { cevap = try e.sendEvent(options: [.waitForReply, .canInteract], timeout: 7 * 86400) } catch { return .yarim("\(error)") }
    if let n = cevap.paramDescriptor(forKeyword: AEKeyword(keyErrorNumber))?.int32Value, n != 0 { return .yarim("Finder \(n)") }
    // Stopped by hand, Finder still says that all went well. So its word counts for nothing here.
    if neler.contains(where: { bilgi(klasor + "/" + ($0 as NSString).lastPathComponent) == nil }) { return .durduruldu }
    if uzak.isEmpty { return .tamam }
    if let y = eksik(uzak, klasor) {
      let kok = uzak.map { ($0[0].yol as NSString).deletingLastPathComponent }.first { y.hasPrefix($0) } ?? ""
      let asil = bilgi(y), h = bilgi(klasor + y.dropFirst(kok.count))
      return h == nil || h!.boy < (asil?.boy ?? 0) ? .durduruldu : .yarim(y)
    }
    // Really on the disk, not only on its way there
    let d = open(klasor, O_RDONLY)
    guard d >= 0 else { return .yarim(klasor) }
    let s = fsync_volume_np(d, SYNC_VOLUME_FULLSYNC | SYNC_VOLUME_WAIT)
    if s != 0 { sync() }
    close(d)
    if let y = eksik(uzak, klasor) { return .yarim(y) }
    return kaldir(uzak).map { .yarim($0) } ?? .tamam
  }
}
