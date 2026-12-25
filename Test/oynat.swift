import AVFoundation

/// Plays a film without a window, jumps, stops and goes on, and prints where it is.
@main struct Oynat {
  static func main() {
    setbuf(stdout, nil)
    NSSetUncaughtExceptionHandler { print("istisna:", $0, $0.callStackSymbols.prefix(12).joined(separator: "\n")) }
    for y in CommandLine.arguments.dropFirst() {
      let ad = (y as NSString).lastPathComponent
      guard let o = Oynatici(URL(fileURLWithPath: y)) else { print("açılmadı", ad); continue }
      var durumlar = [String]()
      o.degisti = { durumlar.append("\($0)") }
      let bekle = { (s: Double) in RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
      var hazir = false
      o.basla(oyna: true) { hazir = true }
      bekle(1.5); let a = o.simdi
      o.oyna(false); bekle(0.5); let b = o.simdi; bekle(0.4); let c = o.simdi
      o.git(4); bekle(0.6); let d = o.simdi
      o.oyna(true); bekle(1); let e = o.simdi
      o.git(max(0, o.sure - 0.5)); bekle(1.5); let f = o.simdi
      o.oyna(true); bekle(0.8); let g = o.simdi
      o.kapat(); bekle(0.3)
      let tamam = hazir && a > 0.6 && a < 1.6 && abs(b - c) < 0.02 && abs(d - 4) < 0.3 && e > 4.5 && e < 5.3 && durumlar.contains("bitti") && g > 0.1 && g < 1
      print(tamam ? "İYİ:" : "HATA:", "oynatıcı \(ad)", [a, b, c, d, e, f, g].map { String(format: "%.2f", $0) }.joined(separator: " "), durumlar.joined(separator: ","))
    }
  }
}
