import CoreGraphics
import Foundation

@main struct Deneme {
  static var hata = 0
  static func esit<T: Equatable>(_ ad: String, _ a: T, _ b: T) { if a == b { print("İYİ: \(ad)") } else { hata += 1; print("HATA: \(ad): \(a), olması gereken \(b)") } }
  static func pencereler() {
    var k = SonKlasor(), acik: Set<Int> = [1]
    func bak(_ p: Int, _ y: String, _ t: Double) -> String? { _ = k.bak(pencere: p, yol: y, zaman: t, acik: { acik }); return k.yol }
    esit("son klasör: ilk pencere", bak(1, "/a", 0), "/a")
    esit("içeri girince hemen", bak(1, "/a/b", 0.1), "/a/b")
    acik = [1, 2]; esit("yeni pencere hemen", bak(2, "/c", 1), "/c")
    esit("öbür pencereye tıklayınca hemen", bak(1, "/a/b", 2), "/a/b"); _ = bak(2, "/c", 3)
    acik = [1]; esit("öndeki kapandı, alttaki sayılmaz", bak(1, "/a/b", 4), "/c"); esit("bekliyor", k.bekliyor, true)
    esit("alttaki kalırsa sayılır", bak(1, "/a/b", 5.6), "/a/b")
    acik = [1, 2, 3]; _ = bak(3, "/x", 7); acik = [1, 2]; _ = bak(2, "/y", 8); acik = [1]; _ = bak(1, "/z", 8.1)
    esit("hepsi birden kapandı: en öndeki", k.yol, "/x")
    acik = [1]; esit("alttakinde gezinince hemen", bak(1, "/z/q", 8.3), "/z/q")
    let e = CGRect(x: 0, y: 0, width: 1920, height: 1080), b = CGRect(x: 0, y: 30, width: 1920, height: 970)
    let o = OrtaYer.hesapla(ekran: e, bos: b)
    esit("orta pencere", o, CGRect(x: 384, y: 191, width: 1152, height: 648))
    esit("ikincisi biraz aşağıda", OrtaYer.hesapla(ekran: e, bos: b, dolu: [o.origin]).origin, CGPoint(x: 410, y: 217))
    esit("ikinci ekran", OrtaYer.hesapla(ekran: .init(x: 1920, y: -100, width: 1000, height: 1000), bos: .init(x: 1920, y: -100, width: 1000, height: 1000)), CGRect(x: 2120, y: 100, width: 600, height: 600))
  }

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
    // His own desktop, measured in his pictures: big icons, the narrowest grid, some icons a little beside their place
    let yerler: [(Double, Double)] = [(0, 0), (0, 1), (0, 2), (0, 3), (0, 4), (0, 5), (1, 0), (1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (2, 0), (2, 1), (2, 2), (2, 3), (3, 0), (3, 1), (3, 2), (3, 3), (3, 4), (4, 1), (4, 1.95), (5, 0), (5, 1), (5, 2), (5, 3), (6, 0), (7, 3), (8, 2), (8, 4), (9, 2), (9, 3), (9, 4), (10, 3), (10, 4)]
    let o = yerler.enumerated().map { i, p in Simge(ad: i == 0 ? "Macintosh HD" : "\(i)", disk: i < 3, x: 1853 - p.0 * 126, y: 92 + p.1 * 156) }
    let z = Yilan(simgeler: o, baslangic: "Macintosh HD", alan: (0, 32, 1920, 1005), boy: 104, aralik: 1)
    esit("Baran: başlangıç ve aralık", [z.x0.rounded(), z.y0.rounded(), z.dx.rounded(), z.dy.rounded()], [1853, 92, 126, 156])
    esit("Baran: altı satır", z.satir, 6)
    let g = z.ekle([Simge(ad: "Gemini", disk: false, x: 900, y: 500)], arasina: o)
    esit("Baran: yeni resim disklerin altında", g.first { $0.ad == "Gemini" }, Simge(ad: "Gemini", disk: false, x: 1853, y: 560))
    // The startup disk stands a little higher than the row of the others, as after a change of the icon size.
    let kayik = o.map { $0.ad == "Macintosh HD" ? Simge(ad: $0.ad, disk: true, x: 1855, y: 70) : $0 }
    let k = Yilan(simgeler: kayik, baslangic: "Macintosh HD", alan: (0, 32, 1920, 1005), boy: 104, aralik: 1)
    esit("kayık diskte de aynı sıralar", [k.x0.rounded(), k.y0.rounded(), k.dx.rounded(), k.dy.rounded()], [1853, 92, 126, 156])
    esit("Baran: diskler yerinde", g.contains { $0.disk }, false)
    esit("Baran: yeni resim ve ilk boşluğa kadar 13 simge", g.count, 14)
    var f = Fark(), z0 = 0.0
    // Two looks, half a second apart, as in the app
    func iki(_ l: [Simge], sonra: Double = 3) -> [String] { z0 += sonra; let a = f.bak(l, zaman: z0); z0 += 0.5; return (a + f.bak(l, zaman: z0)).map { $0.ad } }
    let a1 = s("a", 1, 1), b1 = s("b", 2, 2)
    esit("ilk bakışta yeni yok", iki([hd, a1, b1]), [])
    esit("eklenen yeni sayılır", iki([hd, a1, b1, s("v.mp4", 1, 2)]), ["v.mp4"])
    esit("aynı liste, yeni yok", iki([hd, a1, b1, s("v.mp4", 1, 2)]), [])
    f.tani("b", 7); f.tani("b yeni", 7)
    esit("taşınmış ve adı değişmiş: yeni değil", iki([hd, a1, s("b yeni", 4, 0), s("v.mp4", 1, 2)]), [])
    esit("numarasız ad değişikliği, aynı yer: yeni değil", iki([hd, s("a2", 1, 1), s("b yeni", 4, 0), s("v.mp4", 1, 2)]), [])
    f.tani("a2", 8); f.tani("başka dosya", 9)
    esit("silinenin yerine gelen başka dosya: yeni", iki([hd, s("başka dosya", 1, 1), s("b yeni", 4, 0), s("v.mp4", 1, 2)]), ["başka dosya"])
    let dolu = [hd, s("başka dosya", 1, 1), s("b yeni", 4, 0), s("v.mp4", 1, 2)]
    esit("kaydederken bir an kaybolur", iki([hd, s("başka dosya", 1, 1), s("b yeni", 4, 0)]), [])
    esit("ve geri gelir: yeni değil", iki(dolu), [])
    esit("yardımcı kayıt dosyası", iki(dolu + [s("v.mp4.sb-1a2b-x", 3, 3)]), [])
    z0 += 1; _ = f.bak(dolu + [s("gecici", 3, 3)], zaman: z0)
    esit("bir an görünüp giden", iki(dolu, sonra: 0.2), [])
    esit("yarım inen beklenir", iki(dolu + [s("w.mp4.crdownload", 3, 0)]), [])
    f.tani("w.mp4.crdownload", 11); f.tani("w.mp4", 11)
    esit("inince yeni sayılır", iki(dolu + [s("w.mp4", 3, 0)]), ["w.mp4"])
    let son = dolu + [s("w.mp4", 3, 0)]
    esit("Finder bir an boş gösterirse", f.supheli([hd]), true)
    f.finderYeniden(z0)
    esit("Finder yeniden başlar, yarısı var", iki(Array(son.prefix(3))), [])
    esit("kalanı sonra gelir: yeni değil", iki(son, sonra: 60), [])
    esit("takılan disk yeni", iki(son + [ssd]), ["SSD"])
    _ = iki(son)
    esit("uykudan dönen disk yerinde", iki(son + [ssd]), [])
    _ = iki(son)
    esit("yeri dolduysa disk yine iter", iki(son + [ssd, s("w2", 0, 1)]).contains("SSD"), true)
  }

  static func main() {
    pencereler()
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
