import Foundation
enum Izci { static let finderKimligi = "com.apple.finder" }
@main struct T {
  static func main() {
    var hata = 0
    let bak = { (ad: String, t: Bool) in if !t { hata += 1; print("HATA: taşıma \(ad)") } }
    let m = FileManager.default, k = NSTemporaryDirectory() + "tasi-" + UUID().uuidString
    func sh(_ s: String) { let p = Process(); p.launchPath = "/bin/bash"; p.arguments = ["-c", "cd '\(k)' && " + s]; try! p.run(); p.waitUntilExit() }
    func yeni() { sh("rm -rf a b; mkdir -p a/kl/alt b; echo 1 > a/kl/bir; echo 2 > a/kl/alt/iki; ln -s bir a/kl/bag; : > a/kl/bos; echo x > a/kl/.DS_Store; cp -Rp a/kl b/; rm b/kl/.DS_Store") }
    try! m.createDirectory(atPath: k, withIntermediateDirectories: true)
    let al = { Tasi.agac(k + "/a/kl")! }
    yeni(); var a = al()
    bak("hepsi var", a.count == 7 && Tasi.eksik([a], k + "/b") == nil)
    bak("kaldırır", Tasi.kaldir([a]) == nil && !m.fileExists(atPath: k + "/a/kl") && m.fileExists(atPath: k + "/b/kl/alt/iki"))
    for (ad, s) in [("eksik dosya", "rm b/kl/alt/iki"), ("kısa dosya", ": > b/kl/bir"), ("aynı boyda başka içerik", "echo 9 > b/kl/bir; touch -t 202001010000 b/kl/bir"), ("eksik klasör", "rm -r b/kl/alt"), ("başka bağ", "ln -sfn bos b/kl/bag"), ("asıl değişti", "echo 11 > a/kl/bir"), ("asıl yenilendi", "rm a/kl/bir; echo 1 > a/kl/bir")] {
      yeni(); a = al(); sh(s); bak(ad, Tasi.eksik([a], k + "/b") != nil)
    }
    yeni(); a = al(); sh("touch -t 202001010000 b/kl/bir"); bak("tarihi başka, içeriği aynı", Tasi.eksik([a], k + "/b") == nil)
    yeni(); a = al(); sh("echo sonradan > a/kl/alt/yeni"); bak("sonradan gelen kalır", Tasi.kaldir([a]) != nil && m.fileExists(atPath: k + "/a/kl/alt/yeni"))
    yeni(); a = al(); sh("echo degisti > a/kl/bir"); bak("değişen silinmez", Tasi.kaldir([a]) != nil && m.fileExists(atPath: k + "/a/kl/bir"))
    yeni(); a = al(); sh("chflags uchg a/kl/bir"); bak("kilitli kalır", Tasi.kaldir([a]) != nil && m.fileExists(atPath: k + "/a/kl/bir")); sh("chflags nouchg a/kl/bir")
    yeni(); sh("chmod 000 a/kl/alt"); bak("okunamayan", Tasi.agac(k + "/a/kl") == nil); sh("chmod 755 a/kl/alt")
    try? m.removeItem(atPath: k)
    print(hata == 0 ? "taşıma kuralları tamam" : "taşıma: \(hata) hata"); exit(hata == 0 ? 0 : 1)
  }
}
