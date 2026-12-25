import Foundation

@main struct Deneme {
  static var hata = 0
  static func esit<T: Equatable>(_ ad: String, _ a: T, _ b: T) { if a == b { print("İYİ: \(ad)") } else { hata += 1; print("HATA: \(ad): \(a), olması gereken \(b)") } }
  /// Four rows and three columns, 100 apart
  static func yilan() {
    func s(_ ad: String, _ c: Int, _ r: Int, disk: Bool = false) -> Simge { Simge(ad: ad, disk: disk, x: 934 - Double(c) * 124, y: 71 + Double(r) * 112) }
    func yap(_ l: [Simge], _ yeni: [Simge]) -> [String] {
      let y = Yilan(simgeler: l, baslangic: "HD", alan: (600, 31, 1000, 530), boy: 64, aralik: 54)
      return y.ekle(yeni, arasina: l).map { "\($0.ad) \(Int(((934 - $0.x) / 124).rounded())),\(Int((($0.y - 71) / 112).rounded()))" }
    }
    let y = Yilan(simgeler: [s("HD", 0, 0, disk: true)], baslangic: "HD", alan: (600, 31, 1000, 530), boy: 64, aralik: 54)
    esit("yol: satır ve sütun", [y.satir, y.sutun], [4, 3])
    esit("yol yılan gibi", (0..<9).map { "\(Int(((934 - y.yer($0).x) / 124).rounded())),\(Int(((y.yer($0).y - 71) / 112).rounded()))" }, ["0,0", "0,1", "0,2", "0,3", "1,3", "1,2", "1,1", "1,0", "2,0"])
    let hd = s("HD", 0, 0, disk: true), ssd = s("SSD", 0, 1, disk: true), n = Simge(ad: "yeni", disk: false, x: 640, y: 400)
    esit("boşsa sadece yeni oturur", yap([hd, ssd], [n]), ["yeni 0,2"])
    esit("ilk boşluğa kadar kayar", yap([hd, ssd, s("a", 0, 2), s("b", 0, 3), s("c", 1, 3), s("d", 1, 1)], [n]), ["a 0,3", "b 1,3", "c 1,2", "yeni 0,2"])
    esit("yoldan uzaktaki kalır, üstüne konmaz", yap([hd, ssd, s("a", 0, 2), Simge(ad: "x", disk: false, x: 934 - 60, y: 71 + 3 * 112 + 50)], [n]), ["a 1,2", "yeni 0,2"])
    esit("yeni disk dosyalardan önce", yap([hd, ssd, s("a", 0, 2)], [Simge(ad: "Stick", disk: true, x: 700, y: 300)]), ["Stick 0,2", "a 0,3"])
    esit("iki yeni sırayla", yap([hd, ssd], [n, Simge(ad: "yeni 2", disk: false, x: 640, y: 500)]), ["yeni 0,2", "yeni 2 0,3"])
    esit("üst üste duranlar ayrılır", yap([hd, ssd, s("a", 0, 2), s("b", 0, 2), s("c", 1, 3)], [n]), ["a 0,3", "b 1,3", "c 1,2", "yeni 0,2"])
    let hdd = s("HDD", 0, 2, disk: true)
    esit("çıkan diskin yeri boş kalır", yap([hd, hdd], [n]), ["yeni 0,3"])
    esit("takılınca yerine döner", yap([hd, hdd, s("a", 0, 3)], [Simge(ad: "SSD", disk: true, x: 700, y: 300)]), ["SSD 0,1"])
    // His own spacing, taken from the picture of his desktop
    let o = [(0, 0), (0, 1), (0, 2), (1, 0), (1, 4), (3, 1), (5, 3), (9, 4)].map { Simge(ad: "\($0)", disk: false, x: 1148.5 - Double($0.0) * 95.3, y: 39 + Double($0.1) * 117.9) }
    let z = Yilan(simgeler: o + [Simge(ad: "HD", disk: true, x: 1148, y: 39)], baslangic: "HD", alan: (0, 30, 1200, 728), boy: 72, aralik: 34)
    esit("kendi aralığını bulur", [Int(z.dx.rounded()), Int(z.dy.rounded())], [95, 118])
    var f = Fark()
    esit("ilk bakışta yeni yok", f.bak([hd, s("a", 1, 1)]).count, 0)
    esit("yarım inen beklenir", f.bak([hd, s("a", 1, 1), s("v.mp4.crdownload", 1, 2)]).count, 0)
    esit("bitince yeni sayılır", f.bak([hd, s("a", 1, 1), s("v.mp4", 1, 2)]).map { $0.ad }, ["v.mp4"])
    esit("ad değişince yeni sayılmaz", f.bak([hd, s("başka", 1, 1), s("v.mp4", 1, 2)]).count, 0)
    esit("takılan disk yeni", f.bak([hd, ssd, s("başka", 1, 1), s("v.mp4", 1, 2)]).map { $0.ad }, ["SSD"])
  }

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
    yilan()
    exit(hata == 0 ? 0 : 1)
  }
}
