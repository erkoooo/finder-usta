import AppKit
import Darwin

enum BosMetin {
  @MainActor static func varsayilanAd(_ dil: String) -> String {
    switch Locale(identifier: dil).languageCode {
    case "tr": return "Yeni metin"
    case "de": return "Neuer Text"
    case "en": return "New text"
    default: return NSDocument().defaultDraftName()
    }
  }

  static func olustur(_ klasor: URL, ad: String) throws -> URL {
    var i = 1
    while true {
      let isim = i == 1 ? ad : "\(ad) \(i)"
      let url = klasor.appendingPathComponent(isim + ".txt", isDirectory: false)
      // Adı tek işlemde al. Var olan dosyayı veya simgesel bağı açma.
      let fd = url.withUnsafeFileSystemRepresentation { yol -> Int32 in
        guard let yol = yol else { errno = EINVAL; return -1 }
        return Darwin.open(yol, O_WRONLY | O_CREAT | O_EXCL, mode_t(0o666))
      }
      if fd >= 0 {
        Darwin.close(fd)
        return url
      }
      let hata = errno
      guard hata == EEXIST else { throw POSIXError(POSIXErrorCode(rawValue: hata) ?? .EIO) }
      i += 1
    }
  }
}

#if !TXT_TEST
final class YeniTxt {
  static let haber = Notification.Name("local.finderusta.app.yenitxt")
  private let kuyruk = DispatchQueue(label: "local.finderusta.txt", qos: .userInitiated)
  private var uyari: NSObjectProtocol?
  var calisiyor: Bool { uyari != nil }

  func basla() {
    dur()
    uyari = DistributedNotificationCenter.default().addObserver(forName: YeniTxt.haber, object: nil, queue: .main) { [weak self] n in if let y = n.object as? String { DispatchQueue.main.async { [weak self] in self?.yap(y) } } }
    Ekler.ac(Ekler.menu)
  }

  func dur() {
    guard let u = uyari else { return }
    DistributedNotificationCenter.default().removeObserver(u)
    uyari = nil
    Ekler.kapat(Ekler.menu)
  }

  @MainActor private func yap(_ yol: String) {
    guard calisiyor, yol.hasPrefix("/") else { return }
    let ad = BosMetin.varsayilanAd(Locale.preferredLanguages.first ?? Locale.current.identifier)
    kuyruk.async {
      do {
        let dosya = try BosMetin.olustur(URL(fileURLWithPath: yol, isDirectory: true), ad: ad)
        iz("yeni txt \(dosya.path)")
      } catch {
        gunluk("TXT oluşturulamadı: \(error.localizedDescription)")
        DispatchQueue.main.async { NSSound.beep() }
      }
    }
  }
}
#endif
