import Foundation

@main enum YenilerTesti {
  static var hata = 0, sayi = 0
  static func esit<T: Equatable>(_ ne: String, _ a: T, _ b: T) { sayi += 1; if a != b { hata += 1; print("HATA: \(ne): \(a), olması gereken \(b)") } }

  static func main() throws {
    // Clipboard
    let A = { (h: String) in PanoKurali.adres(h)?.absoluteString }
    esit("Chrome", A("<meta charset='utf-8'><img src=\"https://a.com/b.webp?x=1&amp;y=2\" alt=\"q\"/>"), "https://a.com/b.webp?x=1&y=2")
    esit("tek tırnak", A("<IMG class='a' SRC='http://a.com/ş.jpg'>").map { $0.hasPrefix("http://a.com/") }, true)
    esit("data", A("<img src=\"data:image/png;base64,AAAA\">"), "data:image/png;base64,AAAA")
    esit("iki resim", A("<img src=\"https://a/1\"><img src=\"https://a/2\">"), nil)
    esit("data-src sayılmaz", A("<img data-src=\"https://a/1\">"), nil)
    esit("dosya adresi olmaz", A("<img src=\"file:///etc/x\">"), nil)
    esit("ad", PanoKurali.ad("\n  Merhaba dünya, bu uzun bir metin ve burada biter mi acaba?\nikinci"), "Merhaba dünya, bu uzun bir metin ve")
    esit("ad yasaklı", PanoKurali.ad("a/b:c. "), "a b c")
    esit("ad boş", PanoKurali.ad(" \n ... "), nil)
    esit("ad nokta", PanoKurali.ad(".gizli"), "gizli")
    esit("ad uzun", PanoKurali.ad(String(repeating: "x", count: 90))?.count, 40)
    esit("adres", PanoKurali.sadeceAdres(" https://a.com/x.png "), true)
    esit("adres değil", PanoKurali.sadeceAdres("bak https://a.com"), false)
    // New folder
    esit("yeni ad", NereyeKurali.yeniAd(" Tatil 1/2 "), "Tatil 1:2")
    esit("nokta", NereyeKurali.yeniAd(".x"), nil); esit("boş", NereyeKurali.yeniAd("  "), nil)
    esit("ortak", NereyeKurali.ortakYer(["/a/b", "/a/c"]), "/a"); esit("ortak yok", NereyeKurali.ortakYer(["/a/b", "/x/c"]), nil)
    // Closed windows
    var d = KapananDefteri(); let p = { (i: Int, y: String) in KapananDefteri.Pencere(id: i, yol: y, yer: [1, 2, 3, 4]) }
    d.gor([p(1, "/a"), p(2, "/b"), p(3, "/c")]); d.gor([p(1, "/a2"), p(3, "/c")]); d.gor([p(3, "/c")]); d.gor([])
    esit("son kapanan", d.al { _ in true }?.yol, "/c"); esit("öncekinin son klasörü", d.al { _ in true }?.yol, "/a2"); esit("silinen atlanır", d.al { $0 != "/b" }?.yol, nil)
    d.gor([p(4, "/ön"), p(5, "/arka")]); d.gor([]); esit("birlikte: öndeki önce", d.al { _ in true }?.yol, "/ön")
    d.gor([p(9, "/x")]); d.unut(); d.gor([]); esit("yeni Finder", d.kapanan.map { $0.yol }, ["/arka"])
    // Unpacking
    let m = FileManager.default, t = NSTemporaryDirectory() + "yeniler-\(UUID().uuidString)"
    let yaz = { (y: String) in try m.createDirectory(atPath: ((t + "/" + y) as NSString).deletingLastPathComponent, withIntermediateDirectories: true); try Data(y.utf8).write(to: URL(fileURLWithPath: t + "/" + y)) }
    for y in ["a.txt", "K/a.txt", "K/b.txt", "K/x/a.txt", "K/x/a 2.txt", "K/x/y/A.TXT", "K/K", "K/Prog.app/Contents/i", "K/.DS_Store", "K/z/şu.txt", "K/.gizli"] { try yaz(y) }
    try m.createDirectory(atPath: t + "/K/bos/bos2", withIntermediateDirectories: true)
    let k = Yol(t + "/K"), b = try BosaltmaPlani(k), adlar = b.ogeler.map { $0.ad }
    esit("öge sayısı", b.ogeler.count, 9); esit("klasör sayısı", b.klasorSayisi, 4)
    esit("adlar tek", Set(adlar.map { $0.lowercased() }).count, adlar.count)
    esit("üstteki ad alınmaz", adlar.contains("a.txt"), false); esit("paket bütün", adlar.contains("Prog.app"), true); esit("klasörün kendi adı", adlar.contains("K"), false)
    let once = try b.ogeler.map { try? String(contentsOfFile: $0.ne.path + ($0.ad == "Prog.app" ? "/Contents/i" : ""), encoding: .utf8) }
    let l = try b.adlandir()
    esit("boş değil", BosaltmaPlani.bosMu(k), false)
    for x in l { try Birlesme.adDegistir(x.yeni, Yol(t + "/" + x.yeni.lastPathComponent)) }
    esit("boş", BosaltmaPlani.bosMu(k), true)
    let sonra = l.map { x in try? String(contentsOfFile: t + "/" + x.yeni.lastPathComponent + (x.yeni.lastPathComponent == "Prog.app" ? "/Contents/i" : ""), encoding: .utf8) }
    esit("içerik aynı", sonra, once); esit("üstteki durur", try String(contentsOfFile: t + "/a.txt", encoding: .utf8), "a.txt")
    try yaz("Q/a.txt"); let q = try BosaltmaPlani(Yol(t + "/Q")), ql = try q.adlandir(); BosaltmaPlani.geriAl(ql); esit("vazgeçince eski ad", m.fileExists(atPath: t + "/Q/a.txt"), true)
    // ZIP
    for i in 0..<30 { try yaz("Z/klasör \(i % 3)/dosya \(i).txt") }
    let zip = { (a: [String]) in let s = Process(); (s.executableURL, s.arguments, s.currentDirectoryURL, s.standardOutput) = (URL(fileURLWithPath: "/usr/bin/zip"), a, URL(fileURLWithPath: t), FileHandle.nullDevice); try s.run(); s.waitUntilExit() }
    try zip(["-qr", "z.zip", "Z"])
    let z = ZipOku(URL(fileURLWithPath: t + "/z.zip")); esit("zip dosya", z?.ogeler.filter { !$0.klasor }.count, 30)
    let agac = z?.agac(); esit("zip kök", agac?.altlar.map { $0.ad }, ["Z"]); esit("zip klasörler", agac?.altlar.first?.altlar.map { $0.ad }, ["klasör 0", "klasör 1", "klasör 2"])
    esit("zip boy", agac?.boy, Int64((0..<30).reduce(0) { $0 + "Z/klasör \($1 % 3)/dosya \($1).txt".utf8.count }))
    try zip(["-q", "-P", "gizli", "s.zip", "a.txt"]); esit("şifreli", ZipOku(URL(fileURLWithPath: t + "/s.zip"))?.ogeler.first?.sifreli, true)
    let ham = try Data(contentsOf: URL(fileURLWithPath: t + "/z.zip"))
    try (Data(repeating: 7, count: 999) + ham).write(to: URL(fileURLWithPath: t + "/on.zip")); esit("önünde veri", ZipOku(URL(fileURLWithPath: t + "/on.zip"))?.ogeler.count, z?.ogeler.count)
    try Data("bu zip değil, sadece uzun bir metin".utf8).write(to: URL(fileURLWithPath: t + "/yok.zip")); esit("zip değil", ZipOku(URL(fileURLWithPath: t + "/yok.zip")) == nil, true)
    // Broken ones must never end the program.
    var g = SystemRandomNumberGenerator()
    for _ in 0..<3000 { var h = ham; for _ in 0..<Int.random(in: 1...12, using: &g) { h[h.count - 1 - Int.random(in: 0..<min(h.count, 3000), using: &g)] = .random(in: 0...255, using: &g) }; try h.write(to: URL(fileURLWithPath: t + "/bozuk.zip")); _ = ZipOku(URL(fileURLWithPath: t + "/bozuk.zip"))?.agac() }
    try m.removeItem(atPath: t)
    print("yeniler: \(sayi) deneme, \(hata) hata"); exit(hata == 0 ? 0 : 1)
  }
}
