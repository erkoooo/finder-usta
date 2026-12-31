import AppKit
import ServiceManagement

struct Ozellik: Identifiable {
  let id: String, ad: String, aciklama: String
  /// Not built yet. It is shown, but it can't be switched on.
  var hazir = false

  static let bolumler: [(String, [Ozellik])] = [
    ("Görünüm", [
      .init(id: "gorunum", ad: "Klasör görünümünü hatırla", aciklama: "Her klasör, seçtiğin görünüm ve simge boyutuyla açılır.", hazir: true),
      .init(id: "son", ad: "Son klasörden devam", aciklama: "Yeni Finder penceresi en son kullandığın klasörde açılır.", hazir: true),
      .init(id: "boyut", ad: "Klasör boyutunu göster", aciklama: "Listede her klasörün boyutunu yazar.", hazir: true),
      .init(id: "video", ad: "Video önizlemesi", aciklama: "MKV, WebM, FLV ve WMV videoların küçük resmini gösterir, boşluk tuşuyla oynatır.", hazir: true)]),
    ("Masaüstü", [
      .init(id: "yilan", ad: "Yılan düzeni", aciklama: "Masaüstüne gelen her şey disklerin hemen ardına oturur, yoldakiler birer adım kayar.", hazir: true)]),
    ("Dosyalar", [
      .init(id: "nereye", ad: "Nereye? (⌘esc)", aciklama: "Dosyaları seç, ⌘esc’ye bas, klasörün adını yaz, Enter ile taşı. Yolu kırmızı yazılan klasörün diskinde yer yetmiyor.", hazir: true),
      .init(id: "kes", ad: "Kes ve taşı", aciklama: "⌘X dosyayı keser, ⌘V bulunduğun klasöre taşır.", hazir: true),
      .init(id: "txt", ad: "Sağ tıkla yeni TXT", aciklama: "Ad sormadan boş bir TXT dosyası oluşturur. Aynı ad varsa sonuna 2, 3 diye numara ekler.", hazir: true),
      .init(id: "ust", ad: "Çift tıkla, üst klasöre çık", aciklama: "Penceredeki boş bir yere çift tıklayınca üst klasöre geçer.", hazir: true),
      .init(id: "birlestir", ad: "Klasörleri birleştir", aciklama: "Aynı isimli klasörlerin içi birleşir. Aynı isimli dosya çıkarsa sana sorar.", hazir: true)]),
    ("Deney", [
      .init(id: "mission", ad: "Mission Control (deneysel)", aciklama: "Boş masaüstünde tekerleği yukarı çevirerek aç, aşağı çevirerek kapat. Erişilebilirlik izni gerekir.", hazir: true)]),
    ("USB", [
      .init(id: "usb", ad: "USB’yi temiz tut", aciklama: "USB belleklerdeki gizli .DS_Store ve ._ dosyalarını hemen siler. Mac biçimindeki disklere dokunmaz.", hazir: true)])
  ]
}

/// Everything the window shows and changes. Switches the parts on and off.
final class Durum: ObservableObject {
  private let d = UserDefaults.standard
  @Published var etkin: Bool { didSet { d.set(etkin, forKey: "etkin"); uygula(); acilis() } }
  // Geçici duraklatma, kayıtlı seçimleri ve giriş öğesini değiştirmez.
  @Published var duraklatildi = false {
    didSet { if oldValue != duraklatildi { uygula() } }
  }
  var etkinSimdi: Bool { etkin && !duraklatildi }
  @Published private(set) var acik: Set<String>
  @Published private(set) var erisim = Izin.erisim
  @Published private(set) var finder = false
  @Published private(set) var sorunca = false
  /// The size of the main screen as System Settings shows it. The snake reads it anew every time, so it fits every Mac.
  @Published private(set) var ekran = Durum.ekranBoyu
  private static var ekranBoyu: String { NSScreen.screens.first.map { "\(Int($0.frame.width)) × \(Int($0.frame.height))" } ?? "bulunamadı" }
  private let mission = Tekerlek()
  private var bakiliyor = false
  @Published private(set) var missionHata: String?
  let izci: Izci
  private let masaustu = Masaustu(), kes = Kes(), ust = Ust(), txt = YeniTxt(), birlestir = Birlestir(), usb = Usb()
  private lazy var nereye = Nereye(izci)
  private var saat: Timer?, ilk = true, videoAcik = false

  init() {
    d.register(defaults: ["etkin": true, "gorunum": true, "yilan": true, "son": true, "boyut": true, "kes": true, "ust": true, "txt": true, "birlestir": true, "usb": true, "video": true, "nereye": true])
    etkin = d.bool(forKey: "etkin")
    acik = Set(Ozellik.bolumler.flatMap { $0.1 }.filter { $0.hazir && UserDefaults.standard.bool(forKey: $0.id) }.map { $0.id })
    let klasor = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Finder Usta")
    izci = Izci(Defter(klasor.appendingPathComponent("klasorler.json")))
    NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in self?.ekran = Durum.ekranBoyu }
  }

  var izinTamam: Bool { erisim && finder }
  var yerinde: Bool { Bundle.main.bundlePath.hasPrefix("/Applications/") }

  func degistir(_ id: String, _ deger: Bool) {
    if deger { acik.insert(id) } else { acik.remove(id) }
    d.set(deger, forKey: id)
    if id == "mission" { missionHata = nil; tekerlekAyarla() } else { uygula() }
  }

  func tekerlekAyarla() {
    mission.hata = { [weak self] mesaj in self?.missionHata = mesaj }
    let gerekli = etkinSimdi && erisim && acik.contains("mission")
    if gerekli { mission.basla() } else { mission.dur() }
    if !gerekli { missionHata = nil }
    else if !mission.calisiyor {
      missionHata = "Fare tekerleği etkinleştirilemedi. Kapatıp tekrar aç."
    }
  }

  func uygula() {
    let etkin = etkinSimdi
    tekerlekAyarla()
    izci.ayarla(etkin && finder ? acik.intersection(["gorunum", "son", "boyut"]) : [])
    // Not with the main switch: Finder has to start anew for this one.
    if etkin && finder { Boyut.genel(acik.contains("boyut"), finder: izci.finder) }
    let cevir = { (olsun: Bool, acikMi: Bool, ac: () -> Void, kapat: () -> Void) in if olsun != acikMi { if olsun { ac() } else { kapat() } } }
    let tus = etkin && erisim
    cevir(tus && acik.contains("kes"), kes.calisiyor, kes.basla, kes.dur)
    kes.tasidi = { [weak self] in if let s = self, s.nereye.calisiyor, let p = s.izci.finder.onPencere() { s.nereye.ogren(p.yol) } }
    cevir(tus && finder && acik.contains("nereye"), nereye.calisiyor, nereye.basla, nereye.dur)
    cevir(tus && acik.contains("ust"), ust.calisiyor, ust.basla, ust.dur)
    cevir(tus && finder && acik.contains("birlestir"), birlestir.calisiyor, birlestir.basla, birlestir.dur)
    cevir(etkin && finder && acik.contains("txt"), txt.calisiyor, txt.basla, txt.dur)
    // Switched off, but the entry is still there from before
    if ilk, !acik.contains("txt") { Ekler.kapat(Ekler.menu) }
    let video = etkin && acik.contains("video")
    if ilk || video != videoAcik { videoAcik = video; if video { Ekler.ac(Ekler.video) } else { Ekler.kapat(Ekler.video) } }
    ilk = false
    cevir(etkin && acik.contains("usb"), usb.calisiyor, usb.basla, usb.dur)
    let yilan = etkin && finder && acik.contains("yilan")
    cevir(yilan, masaustu.calisiyor, masaustu.basla, masaustu.dur)
  }

  /// Starts with the Mac, as long as the main switch is on.
  func acilis() {
    // Monterey users manage login items in Users & Groups.
    guard #available(macOS 13.0, *), yerinde else { return }
    do {
      if etkin, SMAppService.mainApp.status != .enabled { try SMAppService.mainApp.register() }
      if !etkin, SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
    } catch { gunluk("açılış: \(error.localizedDescription)") }
  }

  /// Asks macOS what is allowed by now.
  func bak() {
    guard !bakiliyor else { return }
    bakiliyor = true
    DispatchQueue.global().async {
      var f = Izin.finder(sor: false)
      for _ in 0..<60 where f == nil { sleep(1); f = Izin.finder(sor: false) }
      DispatchQueue.main.async {
        let e = Izin.erisim, yeni = e != self.erisim
        self.bakiliyor = false
        let finderDegisti = f.map { $0 != self.finder } ?? false
        guard self.ilk || yeni || finderDegisti else { return }
        if yeni { self.erisim = e }
        if let f = f, f != self.finder { self.finder = f }
        // Keys can only be heard by a listener that was made after the permission.
        if yeni { self.izci.ayarla([]) }
        self.uygula()
        if self.izinTamam { self.bekle(false) }
      }
    }
  }

  /// While the window is open and something is missing, looks every second.
  func bekle(_ evet: Bool) {
    saat?.invalidate()
    saat = evet ? Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.bak() } : nil
  }

  func finderIste() {
    if sorunca { Izin.ayarAc("Privacy_Automation"); return }
    DispatchQueue.global().async {
      _ = Izin.finder(sor: true)
      DispatchQueue.main.async { self.sorunca = true; self.bak() }
    }
  }
}
