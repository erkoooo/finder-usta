import Foundation

/// Takes everything out of a folder and its folders. First it only looks (`init`), so that the person can be asked.
struct BosaltmaPlani {
  let klasor: Yol, ust: Yol
  /// Every file, and the name it gets above. Programs and other packages stay whole and count as one file.
  private(set) var ogeler = [(ne: Yol, ad: String)]()
  /// How many folders they come from
  private(set) var klasorSayisi = 0

  init(_ k: Yol) throws {
    (klasor, ust) = (k, k.deletingLastPathComponent())
    let sade = { (s: String) -> String in s.precomposedStringWithCanonicalMapping.lowercased() }
    guard let duran = Birlesme.icindekiler(ust) else { throw Birlesme.Hata.okunamadi(ust) }
    var dolu = Set(duran.map { sade($0.lastPathComponent) }), sira = [k]
    while !sira.isEmpty {
      let u = sira.removeFirst()
      guard let l = Birlesme.icindekiler(u) else { throw Birlesme.Hata.okunamadi(u) }
      let dosyalar = l.filter { !Birlesme.onemsiz($0.lastPathComponent) }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
      let alt = dosyalar.filter(Birlesme.klasorMu), burada = Set(l.map { sade($0.lastPathComponent) })
      if dosyalar.count > alt.count { klasorSayisi += 1 }
      sira += alt
      for d in dosyalar where !alt.contains(d) {
        let ad = d.lastPathComponent, uz = d.pathExtension, kok = uz.isEmpty ? ad : String(ad.dropLast(uz.count + 1))
        var yeni = ad, n = 2
        // The new name must be free above, and also where the file is now, because it is renamed there first.
        while dolu.contains(sade(yeni)) || (n > 2 && burada.contains(sade(yeni))) { yeni = uz.isEmpty ? "\(kok) \(n)" : "\(kok) \(n).\(uz)"; n += 1 }
        dolu.insert(sade(yeni))
        ogeler.append((d, yeni))
      }
    }
  }

  /// Is nothing left in it but empty folders and Finder's own notes?
  static func bosMu(_ k: Yol) -> Bool {
    guard let l = Birlesme.icindekiler(k) else { return false }
    return l.allSatisfy { Birlesme.onemsiz($0.lastPathComponent) || (Birlesme.klasorMu($0) && bosMu($0)) }
  }

  /// Gives those that need one their new name, still in their old place.
  /// - Returns: where every file is now
  func adlandir() throws -> [(eski: Yol, yeni: Yol)] {
    var r = [(eski: Yol, yeni: Yol)]()
    do {
      for (ne, ad) in ogeler {
        let y = ne.deletingLastPathComponent().appendingPathComponent(ad)
        if ad != ne.lastPathComponent { try Birlesme.adDegistir(ne, y) }
        r.append((ne, y))
      }
    } catch { BosaltmaPlani.geriAl(r); throw error }
    return r
  }

  /// What is still in its old place has its old name again.
  static func geriAl(_ l: [(eski: Yol, yeni: Yol)]) {
    for (e, y) in l where e != y && Birlesme.varMi(y) { try? Birlesme.adDegistir(y, e) }
  }
}
