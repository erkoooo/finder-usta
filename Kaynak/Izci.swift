import AppKit

/// Watches the windows of Finder: keeps the view of every folder, puts new windows in the middle, knows the last folder and has folder sizes shown.
/// Nothing runs on a timer. It only looks after a click, a key or a message from Finder.
final class Izci {
  let finder = FinderBag()
  private let takip = Takip()
  let defter: Defter
  private var dinleyiciler = [Any](), uyarilar = [NSObjectProtocol]()
  private var gozlem: AXObserver?, bekleyen = [DispatchWorkItem](), sonraki: DispatchWorkItem?, sonTus = 0.0, son = 0.0
  private var sonKlasor = SonKlasor(), bilinen = Set<Int>(), acilis = 0.0, boyut = Boyut()
  /// What is switched on: gorunum, pencere, son, boyut
  private(set) var isler = Set<String>()
  var calisiyor: Bool { !isler.isEmpty }
  static let finderKimligi = "com.apple.finder"

  init(_ defter: Defter) {
    self.defter = defter
    // The app was ended the hard way last time
    YeniPencereHedefi.geriAl()
  }

  private var saat: TimeInterval { ProcessInfo.processInfo.systemUptime }
  private var finderOnde: Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi }

  func ayarla(_ yeni: Set<String>) {
    guard yeni != isler else { return }
    let eski = isler
    isler = yeni
    if eski.contains("son"), !yeni.contains("son") { YeniPencereHedefi.geriAl() }
    if yeni.contains("son"), !eski.contains("son") {
      let y = UserDefaults.standard.string(forKey: "sonKlasor").flatMap { FileManager.default.fileExists(atPath: $0) ? $0 : nil }
      sonKlasor = SonKlasor(y)
      if let y = y { YeniPencereHedefi.yaz(y) }
    }
    if yeni.isEmpty { dur() } else if eski.isEmpty { basla() } else { sirala([0]) }
  }

  private func basla() {
    takip.unut()
    bilinen = Set(finder.pencereler().map { $0.id })
    let ekle = { (m: NSEvent.EventTypeMask, f: @escaping (NSEvent) -> Void) in
      if let d = NSEvent.addGlobalMonitorForEvents(matching: m, handler: f) { self.dinleyiciler.append(d) }
    }
    ekle([.leftMouseDown]) { [weak self] _ in self?.simdi() }
    ekle([.leftMouseUp, .rightMouseUp]) { [weak self] _ in self?.sirala([0.12, 0.35, 0.68]) }
    ekle([.keyDown]) { [weak self] e in
      guard let self = self, self.finderOnde else { return }
      // Command with 1 to 4 chooses a view, with + and - the size.
      if e.modifierFlags.contains(.command), let c = e.charactersIgnoringModifiers, "1234+-=".contains(c) { self.sonTus = self.saat }
      self.sirala([0.15, 0.40, 0.68])
    }
    let m = NSWorkspace.shared.notificationCenter
    uyarilar.append(m.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] n in
      if (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi { self?.sirala([0, 0.3]) }
    })
    uyarilar.append(m.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
      guard let self = self, (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi else { return }
      // Finder brings its old windows back. They stay where they were.
      self.acilis = self.saat
      self.takip.unut()
      self.gozle()
    })
    uyarilar.append(m.addObserver(forName: NSWorkspace.didUnmountNotification, object: nil, queue: .main) { [weak self] n in
      guard let self = self, self.isler.contains("son"), let u = n.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL, let y = self.sonKlasor.yol, (y + "/").hasPrefix(u.path + "/") else { return }
      // The last folder was on this disk.
      self.sonKlasor = SonKlasor()
      YeniPencereHedefi.geriAl()
    })
    gozle()
    sirala([0])
  }

  private func dur() {
    dinleyiciler.forEach { NSEvent.removeMonitor($0) }
    uyarilar.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
    (dinleyiciler, uyarilar) = ([], [])
    bekleyen.forEach { $0.cancel() }
    bekleyen = []
    birak()
  }

  private func birak() {
    if let g = gozlem { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(g), .defaultMode) }
    gozlem = nil
  }

  /// Finder says when a window opens, comes to the front or shows another folder.
  private func gozle(_ deneme: Int = 0) {
    birak()
    guard calisiyor, Izin.erisim, let pid = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first?.processIdentifier else { return }
    var g: AXObserver?
    let geri: AXObserverCallback = { _, _, ad, ben in
      guard let ben = ben else { return }
      let i = Unmanaged<Izci>.fromOpaque(ben).takeUnretainedValue()
      if ad as String == kAXWindowCreatedNotification { i.yeniPencere() }
      i.sirala([0, 0.25, 0.68])
    }
    let uyg = AXUIElementCreateApplication(pid), ben = Unmanaged.passUnretained(self).toOpaque()
    var tamam = AXObserverCreate(pid, geri, &g) == .success
    if tamam, let gozlem = g {
      for ad in [kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification, kAXMainWindowChangedNotification, kAXTitleChangedNotification] {
        if AXObserverAddNotification(gozlem, uyg, ad as CFString, ben) != .success { tamam = false }
      }
      CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(gozlem), .defaultMode)
      self.gozlem = gozlem
    }
    // Right after its start Finder doesn't answer yet.
    if !tamam, deneme < 10 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.gozle(deneme + 1) } }
  }

  /// A window has just opened. If it is one for folders and not a tab, it goes to the middle.
  private func yeniPencere() {
    guard isler.contains("pencere") else { return }
    let hepsi = finder.pencereler(), yeniler = hepsi.filter { !bilinen.contains($0.id) }
    bilinen = Set(hepsi.map { $0.id })
    guard saat - acilis > 6 else { return }
    for y in yeniler {
      let obur = hepsi.filter { $0.id != y.id }
      // Tabs share the place of their window.
      if obur.contains(where: { $0.alan == y.alan }) { iz("sekme \(y.id)"); continue }
      guard let ana = NSScreen.screens.first else { continue }
      let cevir = { (r: CGRect) in CGRect(x: r.minX, y: ana.frame.maxY - r.maxY, width: r.width, height: r.height) }
      let e = NSScreen.screens.first { cevir($0.frame).contains(CGPoint(x: y.alan.midX, y: y.alan.minY + 10)) } ?? ana
      let k = OrtaYer.hesapla(ekran: cevir(e.frame), bos: cevir(e.visibleFrame), dolu: obur.map { $0.alan.origin })
      iz("yeni pencere \(y.id) \(y.alan) -> \(k)")
      finder.yerlestir(y.id, k)
    }
  }

  /// Looks at these times from now. New ones replace the ones still waiting.
  private func sirala(_ sureler: [Double]) {
    guard calisiyor else { return }
    bekleyen.forEach { $0.cancel() }
    bekleyen = sureler.map { s in
      let is_ = DispatchWorkItem { [weak self] in self?.simdi() }
      DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: is_)
      return is_
    }
  }

  /// One more look, later than the others, which don't replace this one.
  private func yineBak(_ s: Double) {
    sonraki?.cancel()
    let is_ = DispatchWorkItem { [weak self] in self?.simdi() }
    sonraki = is_
    DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: is_)
  }

  private func simdi() {
    guard calisiyor, finderOnde, saat - son > 0.03 else { return }
    guard let p = finder.onPencere() else { son = saat; return }
    let t = saat
    if isler.contains("gorunum") {
      switch takip.bak(pencere: p.id, yol: p.yol, simdi: p.gorunum, zaman: t, kayit: defter[p.yol], elle: t - sonTus < 0.6) {
      case .yok: break
      case .uygula(let g):
        finder.uygula(g, pencere: p.id)
        if let q = finder.onPencere(), q.id == p.id, q.yol == p.yol { takip.uygulandi(pencere: p.id, gorunum: q.gorunum) }
      case .kaydet(let g): defter.yaz(p.yol, g)
      }
    }
    if isler.contains("son") {
      if sonKlasor.bak(pencere: p.id, yol: p.yol, zaman: t, acik: { Set(self.finder.pencereler().map { $0.id }) }) {
        iz("son klasör \(p.yol)")
        UserDefaults.standard.set(p.yol, forKey: "sonKlasor")
        YeniPencereHedefi.yaz(p.yol)
      }
      if sonKlasor.bekliyor { yineBak(SonKlasor.sabir + 0.1) }
    }
    if let s = boyut.bak(p, finder, acik: isler.contains("boyut")) { yineBak(s) }
    son = saat
  }
}

/// The folder Finder opens new windows in. The person's own choice is kept and comes back when the function is switched off.
enum YeniPencereHedefi {
  private static let id = "com.apple.finder" as CFString, anahtarlar = ["NewWindowTarget", "NewWindowTargetPath"], eski = "yeniPencereEski"

  static func yaz(_ yol: String) {
    let d = UserDefaults.standard
    if d.object(forKey: eski) == nil {
      CFPreferencesAppSynchronize(id)
      d.set(Dictionary(uniqueKeysWithValues: anahtarlar.compactMap { k in (CFPreferencesCopyAppValue(k as CFString, id) as? String).map { (k, $0) } }), forKey: eski)
    }
    koy(["NewWindowTarget": "PfLo", "NewWindowTargetPath": URL(fileURLWithPath: yol, isDirectory: true).absoluteString])
  }

  static func geriAl() {
    guard let e = UserDefaults.standard.dictionary(forKey: eski) as? [String: String] else { return }
    koy(e)
    UserDefaults.standard.removeObject(forKey: eski)
  }

  private static func koy(_ d: [String: String]) {
    for k in anahtarlar { CFPreferencesSetAppValue(k as CFString, d[k] as CFString?, id) }
    CFPreferencesAppSynchronize(id)
  }
}
