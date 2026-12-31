import Foundation
@main struct T {
  static func main() {
    typealias K = NereyeKurali
    var hata = 0
    let bak = { (ad: String, t: Bool) in if !t { hata += 1; print("HATA: nereye \(ad)") } }
    let e = "/Users/b", y = [e + "/Desktop/Eski Video", e + "/Movies/Videos", e + "/x/y/Videos", "/Volumes/SSD/AI Videos", e + "/Çalışma", e + "/vid"]
    bak("sıra", K.sirala(y, "vid", [:], 0, enCok: 9) == [e + "/vid", e + "/Movies/Videos", e + "/x/y/Videos", "/Volumes/SSD/AI Videos", e + "/Desktop/Eski Video"])
    bak("kullanılan önce", K.sirala(y, "vid", ["/Volumes/SSD/AI Videos": .init(sayi: 1, zaman: 0)], 9, enCok: 1) == ["/Volumes/SSD/AI Videos"])
    bak("türkçe", K.sirala(y, "calis", [:], 0, enCok: 9) == [e + "/Çalışma"] && K.sirala(y, "ÇALIŞ", [:], 0, enCok: 9).count == 1)
    bak("iki sözcük", K.sirala(y, "vid ai", [:], 0, enCok: 9) == ["/Volumes/SSD/AI Videos"])
    let ev = [e + "/Desktop", e + "/Downloads", e + "/x/Desktop"]
    bak("üç dilde", K.sirala(ev, "schreib", [:], 0, enCok: 9) == [e + "/Desktop"] && K.sirala(ev, "MASAÜ", [:], 0, enCok: 9) == [e + "/Desktop"] && K.sirala(ev, "desk", [:], 0, enCok: 9).count == 2 && K.sirala(ev, "indir", [:], 0, enCok: 9) == [e + "/Downloads"])
    bak("sistem", !K.uygun("/System/Library", ev: e) && !K.uygun(e + "/Library/Caches", ev: e) && !K.uygun(e + "/a/X.app/Contents", ev: e) && !K.uygun("/Volumes/SSD/.gizli/a", ev: e) && K.uygun("/Volumes/SSD/a", ev: e))
    bak("kendisi", !K.olur("/a/b", ["/a/b"]) && !K.olur("/a/b/c", ["/a/b"]) && !K.olur("/a", ["/a/b"]) && K.olur("/a/bc", ["/a/b"]) && K.olur("/a", []))
    var l = [String: K.Son](); for i in 0..<80 { l = K.ogren(l, "/\(i)", Double(i)) }
    bak("en çok 60", l.count == 60 && l["/79"] != nil && l["/0"] == nil)
    bak("eskiyen", K.puan(.init(sayi: 2, zaman: 0), 604_800) == 1)
    print(hata == 0 ? "nereye kuralları tamam" : "nereye: \(hata) hata"); exit(hata == 0 ? 0 : 1)
  }
}
