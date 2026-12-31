import AppKit

/// "Klasörü boşalt" in Finder's menu: all files come out of the folder and its folders, up to where the folder is.
/// Finder does the moving, so ⌘Z brings everything back: once for the folder, once for the files.
final class Bosalt {
  static let haber = Notification.Name("local.finderusta.app.bosalt")
  private static let metin = """
  on cope(y)
    with timeout of 30 seconds
      tell application id "com.apple.finder" to delete ((POSIX file y) as alias)
    end timeout
  end cope
  """
  private let betik = Betik(Bosalt.metin)
  private var uyari: NSObjectProtocol?, mesgul = false
  var calisiyor: Bool { uyari != nil }

  func basla() {
    dur()
    uyari = DistributedNotificationCenter.default().addObserver(forName: Bosalt.haber, object: nil, queue: .main) { [weak self] n in if let y = n.object as? String { DispatchQueue.main.async { self?.sor(y) } } }
  }
  func dur() {
    if let u = uyari { DistributedNotificationCenter.default().removeObserver(u) }
    uyari = nil
  }

  /// The home, what every home has, disks and all of the system stay as they are.
  static func olur(_ y: String, ev: String) -> Bool {
    let p = y.split(separator: "/"), hazir = ["Desktop", "Documents", "Downloads", "Movies", "Music", "Pictures", "Public", "Library", "Applications"]
    guard NereyeKurali.uygun(y, ev: ev), access((y as NSString).deletingLastPathComponent, W_OK) == 0 else { return false }
    return y.hasPrefix("/Volumes/") ? p.count > 2 : !hazir.contains { y == ev + "/" + $0 }
  }

  private func sor(_ yol: String) {
    guard calisiyor, !mesgul else { return }
    let y = Yol(yol)
    guard Bosalt.olur(y.path, ev: NSHomeDirectory()), Birlesme.klasorMu(y) else { return NSSound.beep() }
    mesgul = true
    DispatchQueue.global(qos: .userInitiated).async {
      let p = try? BosaltmaPlani(y)
      // Shown by macOS itself, on this thread, so nothing of the app waits for the answer.
      let bitti = { DispatchQueue.main.async { self.mesgul = false } }
      let ad = FileManager.default.displayName(atPath: y.path), ust = FileManager.default.displayName(atPath: y.deletingLastPathComponent().path)
      guard let p = p else { Bosalt.goster("“\(ad)” okunamadı", "Hiçbir şey değişmedi."); return bitti() }
      guard !p.ogeler.isEmpty else { Bosalt.goster("“\(ad)” içinde dosya yok", "Hiçbir şey değişmedi."); return bitti() }
      let n = p.ogeler.count
      let soru = p.klasorSayisi > 1 ? "\(p.klasorSayisi) klasördeki \(n) dosya dışarı çıkarılsın mı?" : "\(n) dosya dışarı çıkarılsın mı?"
      let bilgi = "“\(ad)” içindeki her şey “\(ust)” içine gelir. Aynı isimlilere numara eklenir, hiçbir dosyanın üzerine yazılmaz. Boşalan klasör Çöp Sepeti’ne gider.\n\nGeri almak için iki kez ⌘Z."
      var cevap = CFOptionFlags(0)
      CFUserNotificationDisplayAlert(0, kCFUserNotificationNoteAlertLevel, nil, nil, nil, soru as CFString, bilgi as CFString, "Çıkar" as CFString, "Vazgeç" as CFString, nil, &cevap)
      guard cevap & 3 == kCFUserNotificationDefaultResponse else { iz("boşalt: vazgeçildi"); return bitti() }
      self.yap(y)
      bitti()
    }
  }

  private static func goster(_ a: String, _ b: String) { CFUserNotificationDisplayNotice(0, kCFUserNotificationNoteAlertLevel, nil, nil, nil, a as CFString, b as CFString, "Tamam" as CFString) }

  private func yap(_ y: Yol) {
    // Looked at once more, in case something has changed while the question was there
    guard let p = try? BosaltmaPlani(y), let l = try? p.adlandir() else { return Bosalt.goster("Klasör boşaltılamadı", "Hiçbir şey değişmedi.") }
    let s = Tasi.kos(l.map { $0.yeni.path }, p.ust.path)
    guard s == .tamam, BosaltmaPlani.bosMu(y) else {
      BosaltmaPlani.geriAl(l)
      gunluk("boşalt: \(s)")
      return Bosalt.goster("Klasör tam boşalmadı", "Hiçbir dosya kaybolmadı. Çıkmayan dosyalar klasörün içinde duruyor.")
    }
    DispatchQueue.main.async { if self.betik.cagir("cope", [.init(string: y.path)]) == nil { NSSound.beep() } else { iz("boşaltıldı \(l.count)") } }
  }
}
