import Foundation

@main struct Deneme {
  static var hata = 0
  static func esit<T: Equatable>(_ ad: String, _ a: T, _ b: T) { if a == b { print("İYİ: \(ad)") } else { hata += 1; print("HATA: \(ad): \(a), olması gereken \(b)") } }
  static func main() {
    let l = Gorunum(bicim: "liste", simge: 64, listeSimge: "kucuk", yazi: 12), s = Gorunum(bicim: "simge", simge: 64, listeSimge: "kucuk", yazi: 12), s96 = Gorunum(bicim: "simge", simge: 96, listeSimge: "kucuk", yazi: 12)
    let t = Takip()
    esit("yeni klasör olduğu gibi kalır", t.bak(pencere: 1, yol: "/A/", simdi: s, zaman: 0, kayit: nil), .yok)
    esit("sonradan değişen kaydedilir", t.bak(pencere: 1, yol: "/A/", simdi: l, zaman: 5, kayit: nil), .kaydet(l))
    esit("Finder'ın taşıdığı kaydedilmez", t.bak(pencere: 1, yol: "/B/", simdi: l, zaman: 6, kayit: nil), .yok)
    esit("geç yüklenen de kaydedilmez", t.bak(pencere: 1, yol: "/B/", simdi: s, zaman: 6.3, kayit: nil), .yok)
    esit("tuşla seçilen hemen kaydedilir", t.bak(pencere: 1, yol: "/B/", simdi: s96, zaman: 6.4, kayit: nil, elle: true), .kaydet(s96))
    esit("kayıtlı görünüm geri gelir", t.bak(pencere: 1, yol: "/A/", simdi: s96, zaman: 9, kayit: l), .uygula(l))
    t.uygulandi(pencere: 1, gorunum: l)
    esit("Finder geri alırsa yine uygulanır", t.bak(pencere: 1, yol: "/A/", simdi: s, zaman: 9.4, kayit: l), .uygula(l))
    t.uygulandi(pencere: 1, gorunum: l)
    esit("doğruysa dokunulmaz", t.bak(pencere: 1, yol: "/A/", simdi: l, zaman: 12, kayit: l), .yok)
    esit("yeni pencere de hatırlar", t.bak(pencere: 2, yol: "/B/", simdi: s, zaman: 13, kayit: s96), .uygula(s96))
    let u = FileManager.default.temporaryDirectory.appendingPathComponent("defter-\(UUID()).json"), d = Defter(u)
    d.yaz("/A/", l); d.yaz("/Ağaç İ/", s96); d.kaydet()
    let e = Defter(u)
    esit("defter diskten okunur", e["/A"], l); esit("Türkçe adlar", e["/Ağaç İ/"], s96); esit("kayıtsız klasör", e["/C/"], nil)
    try? "bozuk".write(to: u, atomically: true, encoding: .utf8)
    esit("bozuk defter boş sayılır", Defter(u).klasorler.count, 0)
    exit(hata == 0 ? 0 : 1)
  }
}
