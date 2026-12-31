import Foundation

/// Which folders "Nereye?" offers and in which order. Knows nothing of the screen.
enum NereyeKurali {
  struct Son: Codable, Equatable { var sayi: Double, zaman: Double }

  /// Without accents and capitals, so that "calisma" finds "Çalışma"
  static func sade(_ s: String) -> String {
    s.precomposedStringWithCanonicalMapping.replacingOccurrences(of: "ı", with: "i").replacingOccurrences(of: "İ", with: "i").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US"))
  }

  /// Often and lately used counts most. After a week without use it is worth half.
  static func puan(_ s: Son?, _ simdi: Double) -> Double { s.map { $0.sayi / (1 + max(0, simdi - $0.zaman) / 604_800) } ?? 0 }

  static func ogren(_ l: [String: Son], _ yol: String, _ simdi: Double) -> [String: Son] {
    var l = l
    l[yol] = Son(sayi: min(20, puan(l[yol], simdi)) + 1, zaman: simdi)
    if l.count > 60 { for (y, _) in l.sorted(by: { puan($0.value, simdi) < puan($1.value, simdi) }).prefix(l.count - 60) { l[y] = nil } }
    return l
  }

  /// Folders of the system and of programs are of no use here.
  static func uygun(_ yol: String, ev: String) -> Bool {
    guard yol.hasPrefix(ev + "/") || yol.hasPrefix("/Volumes/") else { return false }
    if yol.hasPrefix(ev + "/Library") && !yol.hasPrefix(ev + "/Library/Mobile Documents/com~apple~CloudDocs") { return false }
    let paket: Set<String> = ["app", "bundle", "framework", "photoslibrary", "musiclibrary", "tvlibrary", "fcpbundle", "imovielibrary", "xcodeproj", "xcworkspace", "appex", "plugin", "lproj", "logicx", "band"]
    for p in yol.dropFirst(yol.hasPrefix(ev + "/") ? ev.count : 0).split(separator: "/") where p.hasPrefix(".") || p == "node_modules" || p.hasPrefix("$") || paket.contains((String(p) as NSString).pathExtension.lowercased()) { return false }
    return true
  }

  /// - Parameter kaynak: what is to be moved. It can't go into itself or to where it is.
  static func olur(_ hedef: String, _ kaynak: [String]) -> Bool {
    if kaynak.contains(where: { hedef == $0 || hedef.hasPrefix($0 + "/") }) { return false }
    return kaynak.isEmpty || kaynak.contains { ($0 as NSString).deletingLastPathComponent != hedef }
  }

  /// The folder these files lie in. Nothing if they come from several.
  static func ortakYer(_ neler: [String]) -> String? {
    let y = Set(neler.map { ($0 as NSString).deletingLastPathComponent })
    return y.count == 1 ? y.first : nil
  }

  /// The name of a new folder, as it may stand on the disk. Nothing if it can't be one.
  static func yeniAd(_ yazi: String) -> String? {
    // Finder shows a colon on the disk as "/", so what is written as "/" is a colon there.
    let a = yazi.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ":", with: "-").replacingOccurrences(of: "/", with: ":")
    return a.isEmpty || a.hasPrefix(".") || a.utf8.count > 240 || a.unicodeScalars.contains { $0.properties.generalCategory == .control } ? nil : a
  }

  /// The folders every home has, by the names Finder shows for them in Turkish and German
  private static let adlar = ["Desktop": ["masaustu", "schreibtisch"], "Downloads": ["indirilenler"], "Documents": ["belgeler", "dokumente"], "Movies": ["filmler", "filme"], "Pictures": ["resimler", "bilder"], "Music": ["muzik", "musik"]]

  static func sirala(_ yollar: [String], _ aranan: String, _ sonlar: [String: Son], _ simdi: Double, enCok: Int) -> [String] {
    let a = sade(aranan.trimmingCharacters(in: .whitespaces)), parca = a.split(separator: " ").map(String.init)
    var gorulen = Set<String>()
    let r: [(String, Int, Double, Int)] = yollar.compactMap { y in
      guard gorulen.insert(y).inserted else { return nil }
      let son = (y as NSString).lastPathComponent, evde = y.hasPrefix("/Users/") && y.split(separator: "/").count == 3
      guard let ad = ([sade(son)] + (evde ? adlar[son] ?? [] : [])).first(where: { ad in parca.allSatisfy { ad.contains($0) } }) else { return nil }
      let sozcuk = ad.split { !$0.isLetter && !$0.isNumber }
      let k = a.isEmpty ? 0 : ad == a ? 0 : ad.hasPrefix(a) ? 1 : sozcuk.contains { $0.hasPrefix(parca[0]) } ? 2 : 3
      return (y, k, puan(sonlar[y], simdi), y.split(separator: "/").count)
    }
    return r.sorted {
      // A folder in use comes before every other one.
      if ($0.2 > 0) != ($1.2 > 0) { return $0.2 > 0 }
      if $0.2 > 0, $0.2 != $1.2 { return $0.2 > $1.2 }
      if $0.1 != $1.1 { return $0.1 < $1.1 }
      if $0.3 != $1.3 { return $0.3 < $1.3 }
      return $0.0.localizedStandardCompare($1.0) == .orderedAscending
    }.prefix(enCok).map { $0.0 }
  }
}
