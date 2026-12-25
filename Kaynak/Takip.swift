import CoreGraphics
import Foundation

/// How a folder is shown.
struct Gorunum: Codable, Equatable {
  /// simge, liste, sutun or galeri
  var bicim: String
  /// Icon size in the icon view, in points
  var simge: Int
  /// Icon size in the list view: kucuk or buyuk
  var listeSimge: String
  /// Text size in the list view
  var yazi: Int

  /// Looks the same. Only what belongs to the current kind of view counts.
  func ayni(_ o: Gorunum) -> Bool {
    guard bicim == o.bicim else { return false }
    switch bicim {
    case "simge": return simge == o.simge
    case "liste": return listeSimge == o.listeSimge && yazi == o.yazi
    default: return true
    }
  }
}

/// Decides what a change in a Finder window means: did the person choose another view, or did Finder carry it over from the last folder?
/// Knows neither Finder nor the disk, so that it can be tested alone.
final class Takip {
  enum Is: Equatable { case yok, uygula(Gorunum), kaydet(Gorunum) }
  private struct Kare { var yol: String; var gorunum: Gorunum; var giris: TimeInterval }
  private var pencereler = [Int: Kare]()
  /// For this long after entering a folder, changes come from Finder, which is still loading it.
  static let yerlesme = 0.7

  /// - Parameter elle: the person has just pressed a key for a view, so the change is certainly wanted.
  func bak(pencere: Int, yol: String, simdi: Gorunum, zaman: TimeInterval, kayit: Gorunum?, elle: Bool = false) -> Is {
    guard var k = pencereler[pencere], k.yol == yol else {
      if pencereler.count > 300 { pencereler.removeAll() }
      pencereler[pencere] = Kare(yol: yol, gorunum: simdi, giris: zaman)
      if let kayit = kayit, !kayit.ayni(simdi) { return .uygula(kayit) }
      return .yok
    }
    if k.gorunum.ayni(simdi) { return .yok }
    k.gorunum = simdi
    pencereler[pencere] = k
    if zaman - k.giris < Takip.yerlesme, !elle {
      if let kayit = kayit, !kayit.ayni(simdi) { return .uygula(kayit) }
      return .yok
    }
    return .kaydet(simdi)
  }

  /// What the window really shows after a view was applied.
  func uygulandi(pencere: Int, gorunum: Gorunum) { pencereler[pencere]?.gorunum = gorunum }
  func unut() { pencereler.removeAll() }
}

/// The views of all folders, in one small file.
final class Defter {
  private(set) var klasorler: [String: Gorunum]
  private let dosya: URL
  private var bekleyen: DispatchWorkItem?

  init(_ dosya: URL) {
    self.dosya = dosya
    klasorler = (try? JSONDecoder().decode([String: Gorunum].self, from: Data(contentsOf: dosya))) ?? [:]
  }

  static func anahtar(_ yol: String) -> String { yol.count > 1 && yol.hasSuffix("/") ? String(yol.dropLast()) : yol }
  subscript(yol: String) -> Gorunum? { klasorler[Defter.anahtar(yol)] }

  func yaz(_ yol: String, _ g: Gorunum) {
    klasorler[Defter.anahtar(yol)] = g
    bekleyen?.cancel()
    let is_ = DispatchWorkItem { [weak self] in self?.kaydet() }
    bekleyen = is_
    DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: is_)
  }

  func kaydet() {
    bekleyen?.cancel()
    bekleyen = nil
    try? FileManager.default.createDirectory(at: dosya.deletingLastPathComponent(), withIntermediateDirectories: true)
    let e = JSONEncoder()
    e.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
    try? e.encode(klasorler).write(to: dosya, options: .atomic)
  }
}

/// Which folder was used last? Knows neither Finder nor the disk.
struct SonKlasor {
  private(set) var yol: String?
  private var on: Int?, bilinen = Set<Int>(), aday: (id: Int, yol: String, zaman: TimeInterval)?
  /// A window that only came to light because the one before it was closed counts after this long.
  static let sabir = 1.5
  var bekliyor: Bool { aday != nil }

  init(_ yol: String? = nil) { self.yol = yol }

  /// - Parameter acik: the numbers of all open windows. Is only asked for when another window is in front.
  /// - Returns: true if the last folder is another one now.
  mutating func bak(pencere: Int, yol y: String, zaman: TimeInterval, acik: () -> Set<Int>) -> Bool {
    if pencere != on {
      let a = acik()
      let ortayaCikti = on.map { !a.contains($0) } ?? false
      let yeni = !bilinen.contains(pencere)
      bilinen = a.union([pencere])
      on = pencere
      aday = ortayaCikti && !yeni ? (pencere, y, zaman) : nil
    }
    if let k = aday, k.id == pencere, k.yol == y, zaman - k.zaman < SonKlasor.sabir { return false }
    aday = nil
    if yol == y { return false }
    yol = y
    return true
  }
}

/// Where a new window goes: a part of the screen, in the middle, a little further down if one is already there. Everything counted from the top left.
enum OrtaYer {
  static func hesapla(ekran: CGRect, bos: CGRect, oran: Double = 0.6, dolu: [CGPoint] = []) -> CGRect {
    let b = CGSize(width: min((ekran.width * oran).rounded(), bos.width), height: min((ekran.height * oran).rounded(), bos.height))
    var k = CGRect(origin: .init(x: (bos.midX - b.width / 2).rounded(), y: (bos.midY - b.height / 2).rounded()), size: b)
    for _ in 0..<8 where dolu.contains(where: { abs($0.x - k.minX) < 12 && abs($0.y - k.minY) < 12 }) && k.maxX + 26 <= bos.maxX && k.maxY + 26 <= bos.maxY { k = k.offsetBy(dx: 26, dy: 26) }
    return k
  }
}
