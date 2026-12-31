import Foundation

/// Reads the list at the end of a ZIP. Nothing is unpacked, so it takes no time, however big the file is.
struct ZipOku {
  struct Oge: Equatable { let yol: String, boy: Int64, klasor: Bool, sifreli: Bool }
  private(set) var ogeler = [Oge]()
  /// More are in it than are listed here
  private(set) var kesik = false
  static let enCok = 20_000

  init?(_ u: URL) {
    guard let f = try? FileHandle(forReadingFrom: u) else { return nil }
    defer { try? f.close() }
    guard let son = try? f.seekToEnd(), son >= 22 else { return nil }
    let al = { (yer: UInt64, n: Int) -> [UInt8]? in
      guard yer <= son, n >= 0, UInt64(n) <= son - yer, (try? f.seek(toOffset: yer)) != nil, let d = try? f.read(upToCount: n) ?? Data(), d.count == n else { return nil }
      return [UInt8](d)
    }
    let kuyruk = Int(min(son, 22 + 65_535)), taban = son - UInt64(kuyruk)
    guard let k = al(taban, kuyruk) else { return nil }
    // The end record, sought from behind. Its comment must reach exactly to the end, or nearly so.
    guard let e = stride(from: kuyruk - 22, through: 0, by: -1).first(where: { ZipOku.say(k, $0, 4) == 0x06054b50 && $0 + 22 + Int(ZipOku.say(k, $0 + 20, 2)) <= kuyruk }) else { return nil }
    var adet = ZipOku.say(k, e + 10, 2), boy = ZipOku.say(k, e + 12, 4), yer = ZipOku.say(k, e + 16, 4), bitis = taban + UInt64(e)
    if adet == 0xffff || boy == 0xffff_ffff || yer == 0xffff_ffff, bitis >= 20, let l = al(bitis - 20, 20), ZipOku.say(l, 0, 4) == 0x07064b50 {
      let y64 = ZipOku.say(l, 8, 8)
      guard let s = al(y64, 56), ZipOku.say(s, 0, 4) == 0x06064b50 else { return nil }
      (adet, boy, yer, bitis) = (ZipOku.say(s, 32, 8), ZipOku.say(s, 40, 8), ZipOku.say(s, 48, 8), y64)
    }
    guard boy <= bitis else { return nil }
    // Something may stand before the ZIP, so it counts from behind.
    let basi = bitis - boy, okunan = Int(min(boy, 64 << 20))
    guard yer <= basi || boy == 0, let d = al(basi, okunan) else { return nil }
    var i = 0
    while i + 46 <= d.count, ZipOku.say(d, i, 4) == 0x02014b50 {
      let bayrak = ZipOku.say(d, i + 8, 2), adBoyu = Int(ZipOku.say(d, i + 28, 2)), ekBoyu = Int(ZipOku.say(d, i + 30, 2)), notBoyu = Int(ZipOku.say(d, i + 32, 2))
      var acikBoy = ZipOku.say(d, i + 24, 4)
      let a = i + 46, x = a + adBoyu
      guard x + ekBoyu + notBoyu <= d.count else { break }
      if acikBoy == 0xffff_ffff {
        var j = x
        while j + 4 <= x + ekBoyu {
          let n = Int(ZipOku.say(d, j + 2, 2))
          if ZipOku.say(d, j, 2) == 1, n >= 8, j + 12 <= x + ekBoyu { acikBoy = ZipOku.say(d, j + 4, 8); break }
          j += 4 + n
        }
      }
      let ham = Data(d[a..<x]), ad = String(data: ham, encoding: .utf8) ?? ZipOku.dos(ham)
      let yol = ad.replacingOccurrences(of: "\\", with: "/").precomposedStringWithCanonicalMapping
      let sonAd = yol.split(separator: "/").last.map(String.init) ?? ""
      // What a Mac adds for itself is of no interest.
      if !sonAd.isEmpty, !yol.hasPrefix("__MACOSX/"), sonAd != ".DS_Store" {
        if ogeler.count == ZipOku.enCok { kesik = true; break }
        ogeler.append(Oge(yol: yol.hasSuffix("/") ? String(yol.dropLast()) : yol, boy: Int64(clamping: acikBoy), klasor: yol.hasSuffix("/"), sifreli: bayrak & 1 == 1))
      }
      i = x + ekBoyu + notBoyu
    }
    if okunan < Int(clamping: boy) { kesik = true }
    if ogeler.isEmpty, adet > 0, i == 0 { return nil }
  }

  private static func dos(_ d: Data) -> String {
    String(data: d, encoding: String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.dosLatinUS.rawValue)))) ?? String(decoding: d, as: UTF8.self)
  }
  private static func say(_ d: [UInt8], _ i: Int, _ n: Int) -> UInt64 {
    guard i >= 0, i + n <= d.count else { return 0 }
    return (0..<n).reduce(0) { $0 | UInt64(d[i + $1]) << (8 * UInt64($1)) }
  }

  /// The same as a tree, folders first, each sorted as in Finder
  final class Dal {
    let ad: String, klasor: Bool
    fileprivate(set) var boy: Int64 = 0, altlar = [Dal](), sifreli = false
    fileprivate var bul = [String: Dal]()
    init(_ ad: String, _ klasor: Bool) { (self.ad, self.klasor) = (ad, klasor) }
    fileprivate func diz() {
      altlar.sort { $0.klasor != $1.klasor ? $0.klasor : $0.ad.localizedStandardCompare($1.ad) == .orderedAscending }
      altlar.forEach { $0.diz() }
    }
  }
  func agac() -> Dal {
    let kok = Dal("", true)
    for o in ogeler {
      var d = kok
      let p = o.yol.split(separator: "/").map(String.init)
      // No real folder is nested that deep.
      guard p.count < 200 else { continue }
      kok.boy += o.boy
      for (i, ad) in p.enumerated() {
        let dosya = i == p.count - 1 && !o.klasor
        if let v = d.bul[ad], v.klasor || dosya { d = v } else { let y = Dal(ad, !dosya); d.bul[ad] = y; d.altlar.append(y); d = y }
        d.boy += o.boy
      }
      if o.sifreli { d.sifreli = true }
    }
    kok.diz()
    return kok
  }
}
