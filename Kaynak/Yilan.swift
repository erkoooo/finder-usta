import Foundation

/// One thing on the desktop.
struct Simge: Equatable {
  var ad: String, disk: Bool, x: Double, y: Double
}

/// The way over the desktop, like in the game Snake: down the right column, one to the left, up again, one to the left, down.
/// The disks sit at its beginning. What is new takes the first place after them, and what is in the way moves on by one, up to the first gap.
/// Knows neither Finder nor the screen, so that it can be tested alone.
struct Yilan {
  let x0: Double, y0: Double, dx: Double, dy: Double, satir: Int, sutun: Int

  /// - Parameters:
  ///   - alan: the usable part of the main screen, measured from the top left like Finder does it
  ///   - boy: icon size, aralik: grid spacing from the view options of the desktop
  init(simgeler: [Simge], baslangic: String?, alan: (sol: Double, ust: Double, sag: Double, alt: Double), boy: Double, aralik: Double) {
    // How Finder spaces new icons, measured on macOS 26. Only a first guess: with a narrow grid the size of the icon decides.
    let tx = max(124 + (aralik - 54) * 1.44, boy * 1.2 + 4), ty = boy + 49
    var a = (x: alan.sag - tx / 2 - 4, y: alan.ust + 8 + boy / 2)
    // The startup disk at the top right is where the way begins, exactly there.
    if let b = simgeler.first(where: { $0.disk && $0.ad == baslangic }), b.x <= alan.sag, b.x > alan.sag - max(tx, 160) * 1.3, b.y >= 0, b.y < alan.ust + max(ty, 130) * 1.2 { a = (b.x, b.y) }
    let ekranda = simgeler.filter { $0.x >= alan.sol && $0.x <= alan.sag && $0.y >= 0 }
    // The person's own icons know the spacing best.
    (x0, dx) = Yilan.izgara(ekranda.map { $0.x }, baslangic: a.x, tahmin: tx, en: (boy * 0.95, max(boy * 2.4, tx * 1.2)))
    (y0, dy) = Yilan.izgara(ekranda.map { $0.y }, baslangic: a.y, tahmin: ty, en: (boy + 26, max(boy * 1.9, boy + 90)))
    satir = max(1, Int((alan.alt - (dy - boy / 2) - y0) / dy + 1.001))
    sutun = max(1, Int((x0 - alan.sol - dx * 0.45) / dx + 1.001))
  }

  /// The lines that most icons stand on: how far apart they are, and which one is next to the start.
  /// With too few icons the guess stays, beginning exactly at the start.
  static func izgara(_ yerler: [Double], baslangic a: Double, tahmin t: Double, en: (Double, Double)) -> (Double, Double) {
    // Icons in one line count together, with their number.
    var hat = [(v: Double, n: Double)]()
    for v in yerler.sorted() {
      if let s = hat.last, v - s.v < 3 { hat[hat.count - 1] = ((s.v * s.n + v) / (s.n + 1), s.n + 1) } else { hat.append((v, 1)) }
    }
    let uyan = { (d: Double, o: Double) in hat.filter { abs($0.v - o - (($0.v - o) / d).rounded() * d) < 4 } }
    var aday = [(d: Double, o: Double, puan: Double)]()
    for (i, p) in hat.enumerated() {
      for q in hat[(i + 1)...] {
        for k in stride(from: 1.0, through: 30, by: 1) {
          let d = (q.v - p.v) / k
          if d < en.0 { break }
          if d > en.1 { continue }
          let u = uyan(d, p.v)
          // Two lines alone prove nothing, unless they agree with the guess.
          if u.count >= 3 || abs(d - t) < t * 0.12 { aday.append((d, p.v, u.reduce(0) { $0 + $1.n })) }
        }
      }
    }
    // Half a step fits as well as a whole one, so the longest of the good ones is right.
    guard let iyi = aday.map({ $0.puan }).max(), let s = aday.filter({ $0.puan >= iyi * 0.95 }).max(by: { $0.d < $1.d }) else { return (a, t) }
    let u = uyan(s.d, s.o).map { (k: (($0.v - s.o) / s.d).rounded(), v: $0.v, n: $0.n) }
    let n = u.reduce(0) { $0 + $1.n }, mk = u.reduce(0) { $0 + $1.k * $1.n } / n, mv = u.reduce(0) { $0 + $1.v * $1.n } / n
    let d = u.reduce(0) { $0 + $1.n * ($1.k - mk) * ($1.v - mv) } / u.reduce(0) { $0 + $1.n * ($1.k - mk) * ($1.k - mk) }
    let o = mv - mk * d, cizgi = o + ((a - o) / d).rounded() * d
    return (abs(cizgi - a) <= d * 0.3 ? cizgi : a, d)
  }

  var uzunluk: Int { satir * sutun }
  func yer(_ i: Int) -> (x: Double, y: Double) {
    let s = i / satir, r = i % satir
    return ((x0 - Double(s) * dx).rounded(), (y0 + Double(s % 2 == 0 ? r : satir - 1 - r) * dy).rounded())
  }

  /// Puts the new ones in. Returns only what has to move.
  func ekle(_ yeni: [Simge], arasina simgeler: [Simge]) -> [Simge] {
    var yolda = [[Simge]](repeating: [], count: uzunluk), kapali = Set<Int>()
    for s in simgeler {
      let c = ((x0 - s.x) / dx).rounded(), r = ((s.y - y0) / dy).rounded()
      let i = c >= 0 && r >= 0 && Int(c) < sutun && Int(r) < satir ? Int(c) * satir + (Int(c) % 2 == 0 ? Int(r) : satir - 1 - Int(r)) : -1
      if i >= 0, abs(yer(i).x - s.x) <= dx * 0.3, abs(yer(i).y - s.y) <= dy * 0.3 { yolda[i].append(s); continue }
      // Beside the way: it stays where the person put it, and nothing is put on top of it.
      for j in 0..<uzunluk where abs(yer(j).x - s.x) < dx * 0.65 && abs(yer(j).y - s.y) < dy * 0.65 { kapali.insert(j) }
    }
    var tasinan = [String: Simge]()
    // The first of several sits first, and a disk before every file.
    for n in yeni.filter({ !$0.disk }).reversed() + yeni.filter({ $0.disk }).reversed() {
      let diskli = { (i: Int) in yolda[i].contains { $0.disk } }
      var i = 0
      if n.disk {
        while i < uzunluk, diskli(i) { i += 1 }
      } else {
        // One place may be free among the disks: one of them is unplugged at the moment.
        let sayi = (0..<satir).filter(diskli).count
        i = (0..<min(satir, sayi + 1)).filter(diskli).max().map { $0 + 1 } ?? 0
      }
      var elde = [n]
      while i < uzunluk, !elde.isEmpty {
        // A disk somewhere else on the way was put there by the person.
        if kapali.contains(i) || yolda[i].contains(where: { $0.disk }) { i += 1; continue }
        let y = yer(i)
        // One icon for every place, so that icons lying on each other come apart on the way.
        let o = elde.removeFirst(), oturan = Simge(ad: o.ad, disk: o.disk, x: y.x, y: y.y)
        tasinan[(o.disk ? "d" : "f") + o.ad] = oturan
        elde += yolda[i]
        yolda[i] = [oturan]
        i += 1
      }
    }
    let eski = Dictionary((simgeler + yeni).map { (($0.disk ? "d" : "f") + $0.ad, $0) }, uniquingKeysWith: { a, _ in a })
    return tasinan.filter { eski[$0.key] != $0.value }.map { $0.value }.sorted { $0.ad < $1.ad }
  }
}

/// Finds out what was added to the desktop. Only that counts: a new name, new contents or a new place are not an addition.
struct Fark {
  private struct Giden { var simge: Simge, zaman: TimeInterval }
  private var once: [String: Simge]?
  /// What is gone, for a while. Programs often save by taking a file away and putting it back.
  private var gidenler = [String: Giden]()
  /// Seen once. Whatever is gone again at the next look was only a helper file.
  private var adaylar = [String: TimeInterval]()
  /// The number the disk gives every file. It stays when the name changes.
  private var kimlik = [String: UInt64]()
  private var genisSure = -1.0
  static let onay = 0.3, sabir = 20.0

  static let yarim: Set<String> = ["download", "crdownload", "part", "partial", "opdownload", "aria2", "ytdl", "tmp", "temp"]
  static func yarimMi(_ ad: String) -> Bool { yarim.contains((ad as NSString).pathExtension.lowercased()) || ad.contains(".sb-") || ad.hasPrefix("~$") }
  private static func anahtar(_ s: Simge) -> String { (s.disk ? "d" : "f") + s.ad }

  mutating func unut() { (once, gidenler, adaylar) = (nil, [:], [:]) }
  /// Finder starts again and fills the desktop bit by bit: what comes back is not new.
  mutating func finderYeniden(_ zaman: TimeInterval) { genisSure = zaman + 120 }
  /// The disk tells which file carries this name.
  mutating func tani(_ ad: String, _ no: UInt64) { kimlik["f" + ad] = no }
  var bekleyenVar: Bool { !adaylar.isEmpty }
  /// Nearly everything gone at once? Then Finder is busy, and the list is worth nothing.
  func supheli(_ simdi: [Simge]) -> Bool {
    let e = (once ?? [:]).values.filter { !$0.disk }.count
    return e >= 4 && simdi.filter { !$0.disk }.count * 3 < e
  }

  mutating func bak(_ simdi: [Simge], zaman: TimeInterval) -> [Simge] {
    let harita = Dictionary(simdi.map { (Fark.anahtar($0), $0) }, uniquingKeysWith: { a, _ in a })
    guard let eski = once else { once = harita; return [] }
    for (k, s) in eski where harita[k] == nil { gidenler[k] = Giden(simge: s, zaman: zaman) }
    gidenler = gidenler.filter { zaman - $0.value.zaman < (zaman < genisSure ? 120 : 60) }
    adaylar = adaylar.filter { harita[$0.key] != nil }
    var yeni = [Simge](), tutulan = harita
    for s in simdi {
      let k = Fark.anahtar(s)
      guard eski[k] == nil else { continue }
      if let e = tanidik(s, k, harita, zaman) {
        // The old name is used up. Another file at that place is a new one again.
        (gidenler[e], adaylar[k]) = (nil, nil)
        continue
      }
      if !s.disk, Fark.yarimMi(s.ad) { continue }
      if let ilk = adaylar[k], zaman - ilk >= Fark.onay { adaylar[k] = nil; yeni.append(s); continue }
      if adaylar[k] == nil { adaylar[k] = zaman }
      tutulan[k] = nil
    }
    for k in harita.keys { gidenler[k] = nil }
    once = tutulan
    return yeni
  }

  /// Was it on the desktop before, under this name or another one?
  private func tanidik(_ s: Simge, _ k: String, _ harita: [String: Simge], _ zaman: TimeInterval) -> String? {
    if let g = gidenler[k], zaman - g.zaman < (zaman < genisSure ? 120 : s.disk ? 60 : Fark.sabir) {
      // A disk that comes back needs a free place, otherwise it has to push again.
      return !s.disk || !harita.contains { $0.key != k && abs($0.value.x - s.x) < 40 && abs($0.value.y - s.y) < 40 } ? k : nil
    }
    let adini = gidenler.filter { $0.value.simge.disk == s.disk && harita[$0.key] == nil && (s.disk || !Fark.yarimMi($0.value.simge.ad)) }
    let ayniYer = { (g: Giden) in zaman - g.zaman < 5 && abs(g.simge.x - s.x) < 3 && abs(g.simge.y - s.y) < 3 }
    guard !s.disk, let no = kimlik[k] else { return adini.first { ayniYer($0.value) }?.key }
    // The number decides. Only where it is missing for the old name, the place does.
    return (adini.first { kimlik[$0.key] == no } ?? adini.first { kimlik[$0.key] == nil && ayniYer($0.value) })?.key
  }

  /// Where the icons are after they were moved.
  mutating func tasindi(_ s: [Simge]) { for x in s { once?[Fark.anahtar(x)] = x } }
}
