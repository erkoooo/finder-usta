import AppKit
import CoreServices
import QuickLookThumbnailing
import SwiftUI
import UniformTypeIdentifiers

/// ⌘esc in Finder: a small field asks where the selected files should go. Two or three letters and Enter, and Finder moves them.
/// Finder does the moving itself, see `Tasi`. So there is its progress and ⌘Z, and for equal names its own question.
final class Nereye {
  private static let metin = """
  on secili()
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set r to {}
        repeat with a in (get selection as alias list)
          set r to r & {POSIX path of a}
        end repeat
        return r
      end tell
    end timeout
  end secili

  on git(y)
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set k to (POSIX file y) as alias
        if (count of Finder windows) is 0 then
          open k
        else
          set target of front Finder window to k
        end if
      end tell
    end timeout
  end git

  on ac(y)
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set w to make new Finder window to ((POSIX file y) as alias)
        return id of w
      end tell
    end timeout
  end ac

  -- Is the new window really the one that a paste would go to?
  on yer(n)
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        if id of front Finder window is not n then return ""
        return POSIX path of (insertion location as alias)
      end tell
    end timeout
  end yer

  on kapat(n)
    with timeout of 5 seconds
      tell application id "com.apple.finder" to close Finder window id n
    end timeout
  end kapat
  """
  private let betik = Betik(Nereye.metin), izci: Izci
  private var musluklar = [CFMachPort](), dongu: CFRunLoop?, uyari: NSObjectProtocol?, son = [String: NereyeKurali.Son]()
  private var panel: NereyePaneli?, tiklama: Any?
  private var tasiniyor = false, pano = 0
  private(set) var calisiyor = false

  init(_ izci: Izci) {
    self.izci = izci
    if let d = UserDefaults.standard.data(forKey: "nereyeSon"), let s = try? JSONDecoder().decode([String: NereyeKurali.Son].self, from: d) { son = s }
  }

  // MARK: The key

  func basla() {
    dur()
    let geri: CGEventTapCallBack = { _, tur, olay, ben in
      guard let ben = ben else { return Unmanaged.passUnretained(olay) }
      return Unmanaged<Nereye>.fromOpaque(ben).takeUnretainedValue().gelen(tur, olay) ? nil : Unmanaged.passUnretained(olay)
    }
    // As early as possible, because macOS has a use of its own for ⌘esc while a game runs.
    musluklar = [CGEventTapLocation.cghidEventTap, .cgSessionEventTap].compactMap { CGEvent.tapCreate(tap: $0, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: 1 << CGEventType.keyDown.rawValue, callback: geri, userInfo: Unmanaged.passUnretained(self).toOpaque()) }
    guard !musluklar.isEmpty else { return gunluk("nereye: tuşlar dinlenemiyor") }
    calisiyor = true
    ac(NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi)
    let m = musluklar
    let t = Thread { [weak self] in
      for x in m { CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, x, 0), .commonModes) }
      self?.dongu = CFRunLoopGetCurrent()
      CFRunLoopRun()
    }
    t.qualityOfService = .userInteractive
    t.start()
    uyari = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] n in
      let f = (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi
      self?.ac(f)
      if !f { self?.kapat() }
    }
  }

  func dur() {
    kapat()
    if let u = uyari { NSWorkspace.shared.notificationCenter.removeObserver(u) }
    for m in musluklar { CGEvent.tapEnable(tap: m, enable: false); CFMachPortInvalidate(m) }
    if let d = dongu { CFRunLoopStop(d) }
    (uyari, musluklar, dongu, calisiyor) = (nil, [], nil, false)
  }

  private func ac(_ evet: Bool) { for m in musluklar { CGEvent.tapEnable(tap: m, enable: evet) } }

  /// - Returns: true if the key was meant for this and must not go on
  private func gelen(_ tur: CGEventType, _ e: CGEvent) -> Bool {
    if tur == .tapDisabledByTimeout { ac(true); return false }
    guard tur == .keyDown, e.getIntegerValueField(.keyboardEventKeycode) == 53, e.flags.intersection([.maskCommand, .maskAlternate, .maskShift, .maskControl]) == .maskCommand else { return false }
    if e.getIntegerValueField(.keyboardEventAutorepeat) == 0 { DispatchQueue.main.async { [weak self] in self?.tus() } }
    return true
  }

  private func tus() {
    if panel != nil { return kapat() }
    guard calisiyor, !tasiniyor, NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi else { return }
    var neler = [String]()
    if let d = betik.cagir("secili", []), d.numberOfItems > 0 { neler = (1...d.numberOfItems).compactMap { d.atIndex($0)?.stringValue }.map(Nereye.duz) }
    // A disk itself can't be moved.
    neler.removeAll { $0 == "/" || ($0 as NSString).deletingLastPathComponent == "/Volumes" }
    iz("nereye: \(neler)")
    let s = NereyeSecim(neler, son)
    s.sec = { [weak self] y in self?.secildi(y.yol, neler, yeni: y.yeni) }
    s.vazgec = { [weak self] in self?.kapat() }
    let p = NereyePaneli(s)
    panel = p
    p.goster()
    // A click anywhere else closes it.
    tiklama = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in self?.kapat() }
  }

  private func kapat() {
    if let t = tiklama { NSEvent.removeMonitor(t) }
    tiklama = nil
    panel?.orderOut(nil)
    panel = nil
  }

  private static func duz(_ y: String) -> String { y.count > 1 && y.hasSuffix("/") ? String(y.dropLast()) : y }

  /// A folder something was moved into, by this field or by ⌘V
  func ogren(_ yol: String) {
    let y = Nereye.duz(yol)
    guard NereyeKurali.uygun(y, ev: NSHomeDirectory()) else { return }
    son = NereyeKurali.ogren(son, y, Date().timeIntervalSince1970)
    UserDefaults.standard.set(try? JSONEncoder().encode(son), forKey: "nereyeSon")
  }

  // MARK: Moving

  private func secildi(_ yol: String, _ neler: [String], yeni: Bool) {
    kapat()
    if yeni {
      do { try FileManager.default.createDirectory(atPath: yol, withIntermediateDirectories: false) } catch { gunluk("nereye: \(error.localizedDescription)"); return NSSound.beep() }
      iz("nereye: yeni klasör \(yol)")
    }
    guard FileManager.default.fileExists(atPath: yol) else { return NSSound.beep() }
    if neler.isEmpty {
      if betik.cagir("git", [.init(string: yol)]) != nil { ogren(yol) } else { NSSound.beep() }
      return
    }
    let kalan = neler.filter { ($0 as NSString).deletingLastPathComponent != yol && FileManager.default.fileExists(atPath: $0) }
    guard !kalan.isEmpty else { return NSSound.beep() }
    ogren(yol)
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let s = Tasi.kos(kalan, yol)
      // Nothing came into the new folder, so it goes again. One with something in it can't go this way.
      if yeni, s != .tamam { rmdir(yol) }
      DispatchQueue.main.async {
        switch s {
        case .tamam: iz("nereye: taşındı")
        case .durduruldu: iz("nereye: durduruldu")
        case .pencere: self?.pencereyle(yol, kalan)
        case .yarim(let n):
          gunluk("nereye: yarım kaldı: \(n)")
          // Shown by macOS, so nothing here waits for the click.
          CFUserNotificationDisplayNotice(0, kCFUserNotificationNoteAlertLevel, nil, nil, nil, "Taşıma tamamlanmadı" as CFString, "Hiçbir dosya kaybolmadı. Hedefe tam ulaşmayan dosyaların aslı eski yerinde duruyor." as CFString, "Tamam" as CFString)
        }
      }
    }
  }

  /// Only if something of the same name is there: Finder asks its own question for that, and it does so only when pasting into a window.
  private func pencereyle(_ yol: String, _ kalan: [String]) {
    guard !tasiniyor, NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi else { return NSSound.beep() }
    tasiniyor = true
    // The window that opens for a moment is nobody's last folder.
    izci.beklet(true)
    let p = NSPasteboard.general
    p.clearContents()
    let yazildi = p.writeObjects(kalan.map { NSURL(fileURLWithPath: $0) })
    pano = p.changeCount
    guard yazildi, let n = betik.cagir("ac", [.init(string: yol)])?.int32Value else { return bitti(nil, "pencere açılmadı") }
    yapistir(n, yol, kalan, 0)
  }

  private func yapistir(_ n: Int32, _ yol: String, _ neler: [String], _ deneme: Int) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [self] in
      let hazir = FinderGozu.pid.map { pid -> Bool in
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid, let w = Ekranda.al(AXUIElementCreateApplication(pid), kAXFocusedWindowAttribute) else { return false }
        return Ekranda.yazi(w as! AXUIElement, kAXIdentifierAttribute) == "FinderWindow"
      } ?? false
      // Never paste blindly: it would land in another folder.
      guard hazir, betik.cagir("yer", [.init(int32: n)])?.stringValue.map(Nereye.duz) == yol else {
        return deneme < 25 ? yapistir(n, yol, neler, deneme + 1) : bitti(n, "pencere öne gelmedi")
      }
      // Something else was copied in this moment? Then that would be pasted.
      guard NSPasteboard.general.changeCount == pano else { return bitti(n, "pano değişti") }
      let k = CGEventSource(stateID: .privateState)
      for basili in [true, false] { let t = CGEvent(keyboardEventSource: k, virtualKey: 9, keyDown: basili); t?.flags = [.maskCommand, .maskAlternate]; t?.post(tap: .cgSessionEventTap) }
      basladiMi(n, yol, neler, 0)
    }
  }

  /// Finder has begun when a file is gone or its progress window is there. Then its window isn't needed any more.
  private func basladiMi(_ n: Int32, _ yol: String, _ neler: [String], _ deneme: Int) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [self] in
      let gitti = neler.contains { !FileManager.default.fileExists(atPath: $0) }
      let ilerleme = FinderGozu.pid.map { (Ekranda.al(AXUIElementCreateApplication($0), kAXWindowsAttribute) as? [AXUIElement] ?? []).contains { Ekranda.yazi($0, kAXIdentifierAttribute) == "Progress" } } ?? false
      if gitti || ilerleme { return bitti(n, nil) }
      deneme < 50 ? basladiMi(n, yol, neler, deneme + 1) : bitti(n, "Finder taşımaya başlamadı")
    }
  }

  private func bitti(_ n: Int32?, _ hata: String?) {
    if let h = hata { gunluk("nereye: \(h)"); NSSound.beep() } else { iz("nereye: taşınıyor") }
    if let n = n { _ = betik.cagir("kapat", [.init(int32: n)]) }
    tasiniyor = false
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.izci.beklet(false) }
  }
}

// MARK: - What the field shows

final class NereyeSecim: ObservableObject {
  struct Yer: Identifiable, Equatable {
    let yol: String, ad: String, aciklama: String
    /// Is there room? Nothing while it isn't known yet.
    var sigar: Bool?, bos: Int64 = 0
    /// Not there yet: it is made when it is chosen.
    var yeni = false
    var id: String { yol }
  }
  @Published var yazi = "" { didSet { if yazi != oldValue { ara() } } }
  @Published private(set) var yerler = [Yer]()
  @Published private(set) var secili = 0
  @Published private(set) var resimler = [NSImage?]()
  @Published private(set) var boy: Int64?
  /// The icon of each folder as Finder shows it, in the colour of its tag
  @Published private(set) var simgeler = [String: NSImage]()
  private var istenen = Set<String>()
  let neler: [String]
  var sec: (Yer) -> Void = { _ in }, vazgec: () -> Void = {}
  private let son: [String: NereyeKurali.Son], ev = NSHomeDirectory(), kuyruk = DispatchQueue(label: "local.finderusta.nereye", qos: .userInitiated)
  private var sira = 0
  static let enCok = 5

  init(_ neler: [String], _ son: [String: NereyeKurali.Son]) {
    (self.neler, self.son) = (neler, son)
    ara()
    guard !neler.isEmpty else { return }
    // Nothing is known to fit before the size is known, except on the same disk.
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let b = neler.reduce(Int64(0)) { $0 + NereyeSecim.boyu($1) }
      DispatchQueue.main.async { self?.boy = b; self?.ara() }
    }
    // The pictures come later. The field never waits for them.
    resimler = neler.prefix(3).map { _ in nil }
    for (i, y) in neler.prefix(3).enumerated() {
      let koy = { (r: NSImage) in DispatchQueue.main.async { [weak self] in self?.resimler[i] = r } }
      let r = QLThumbnailGenerator.Request(fileAt: URL(fileURLWithPath: y), size: CGSize(width: 34, height: 24), scale: 2, representationTypes: .thumbnail)
      QLThumbnailGenerator.shared.generateBestRepresentation(for: r) { t, _ in
        if let t = t { koy(t.nsImage) } else { DispatchQueue.global().async { koy(NSWorkspace.shared.icon(forFile: y)) } }
      }
    }
  }

  var baslik: String { neler.isEmpty ? "Hangi klasöre gidelim?" : neler.count == 1 ? "1 öğe nereye?" : "\(neler.count) öğe nereye?" }

  private static func boyu(_ y: String) -> Int64 {
    let k: Set<URLResourceKey> = [.fileSizeKey, .isDirectoryKey, .isSymbolicLinkKey], u = URL(fileURLWithPath: y)
    guard let d = try? u.resourceValues(forKeys: k) else { return 0 }
    guard d.isDirectory == true, d.isSymbolicLink != true else { return Int64(d.fileSize ?? 0) }
    var t = Int64(0)
    if let e = FileManager.default.enumerator(at: u, includingPropertiesForKeys: Array(k)) { for case let x as URL in e { t += Int64((try? x.resourceValues(forKeys: k))?.fileSize ?? 0) } }
    return t
  }

  /// Does the list belong to what is written? Until then nothing may be chosen, or a quick Enter would take a folder of the word before.
  @Published private(set) var hazir = false
  private var bekleyenOnay = false

  func gez(_ n: Int) { if hazir, !yerler.isEmpty { secili = min(max(0, secili + n), yerler.count - 1) } }

  func onayla(_ yol: String? = nil) {
    // Enter came before the list: it counts as soon as the list is there.
    guard hazir else { if yol == nil { bekleyenOnay = true }; return }
    guard let i = yol.map({ y in yerler.firstIndex { $0.yol == y } }) ?? secili, yerler.indices.contains(i) else { return NSSound.beep() }
    secili = i
    // Red: there is no room, so nothing is moved. Grey: not known yet.
    guard let s = yerler[i].sigar else { bekleyenOnay = true; return }
    guard s else { return NSSound.beep() }
    sec(yerler[i])
  }

  private var bulunan = (yazi: "", yollar: [String]())
  /// The upper folders of the disks and of the home, read once per field. So they are found even where the index of macOS has gaps. Only on the queue.
  private lazy var ustler: [String] = {
    let m = FileManager.default, basla = Date()
    var r = [String]()
    for kok in NereyeSecim.diskler() + [ev] {
      var sirada = [kok]
      for _ in 0..<2 {
        var alt = [String]()
        for y in sirada where Date().timeIntervalSince(basla) < 1.5 && r.count < 5000 {
          let u = (try? m.contentsOfDirectory(at: URL(fileURLWithPath: y), includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey], options: [.skipsHiddenFiles])) ?? []
          for x in u { if let d = try? x.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]), d.isDirectory == true, d.isPackage != true { alt.append(y + "/" + x.lastPathComponent) } }
        }
        // What macOS protects in the home stays closed here, or it would ask for each of them.
        if kok == ev { r += alt; break }
        r += alt
        sirada = alt
      }
    }
    return r
  }()

  private lazy var yandakiler: [String] = {
    guard let y = NereyeKurali.ortakYer(neler), let l = try? FileManager.default.contentsOfDirectory(atPath: y) else { return [] }
    return l.map { (y == "/" ? "" : y) + "/" + $0 }.filter { Tasi.bilgi($0)?.tur == S_IFDIR }
  }()

  /// Shows the folders known already at once, and what macOS finds a moment later, below them. What is on the screen never changes its place under the finger.
  private func ara() {
    sira += 1
    (hazir, bekleyenOnay) = (gosterilen == yazi, gosterilen == yazi && bekleyenOnay)
    let no = sira, a = yazi, bos = a.trimmingCharacters(in: .whitespaces).isEmpty, son = son, neler = neler, boy = neler.isEmpty ? 0 : boy, ev = ev
    let once = gosterilen == yazi ? yerler.filter { !$0.yeni }.map { $0.yol } : [], eski = bulunan
    kuyruk.async { [weak self] in
      guard self?.sira == no else { return }
      let m = FileManager.default, simdi = Date().timeIntervalSince1970
      let bilinen = [.desktopDirectory, .downloadsDirectory, .documentDirectory, .moviesDirectory, .picturesDirectory, .musicDirectory].compactMap { m.urls(for: $0, in: .userDomainMask).first?.path }
      let diskler = NereyeSecim.diskler()
      let olur = { (y: String) -> Bool in
        guard NereyeKurali.uygun(y, ev: ev), NereyeKurali.olur(y, neler) else { return false }
        // Only disks that belong to the Mac. No sticks.
        return !y.hasPrefix("/Volumes/") || diskler.contains { y == $0 || y.hasPrefix($0 + "/") }
      }
      let listele = { (yollar: [String], once: [Yer]) -> [Yer] in
        var y = once
        for yol in yollar where y.count < NereyeSecim.enCok && !y.contains(where: { $0.yol == yol }) {
          var k: ObjCBool = false
          guard m.fileExists(atPath: yol, isDirectory: &k), k.boolValue, m.isWritableFile(atPath: yol) else { continue }
          y.append(NereyeSecim.yer(yol, neler, boy, ev))
        }
        return y
      }
      // The folders beside the files, which macOS may not have in its index yet
      let yer = NereyeKurali.ortakYer(neler), yanda = bos ? [] : self?.yandakiler ?? []
      let eldeki = (Array(son.keys) + bilinen + diskler + yanda).filter(olur)
      var ilk = listele(once, [])
      if bos {
        // Without a word: what was used last, then the usual folders in their usual order
        ilk = listele(NereyeKurali.sirala(eldeki.filter { son[$0] != nil }, "", son, simdi, enCok: 20) + (bilinen + diskler).filter(olur), ilk)
        let l = ilk
        return DispatchQueue.main.async { self?.goster(no, a, l, true) }
      }
      ilk = listele(NereyeKurali.sirala(eldeki, a, son, simdi, enCok: 20), ilk)
      // Without any, the list waits for macOS.
      if !ilk.isEmpty { let l = ilk; DispatchQueue.main.async { self?.goster(no, a, l, false) } }
      let s = eski.yazi == a ? eski.yollar : NereyeSecim.spotlight(a)
      ilk = listele(NereyeKurali.sirala(s.filter(olur) + eldeki, a, son, simdi, enCok: 40), ilk)
      if !ilk.isEmpty { let l = ilk; DispatchQueue.main.async { self?.goster(no, a, l, false) } }
      var hepsi = ilk.count == NereyeSecim.enCok ? ilk : listele(NereyeKurali.sirala((self?.ustler ?? []).filter(olur), a, son, simdi, enCok: 40), ilk)
      if let y = yer, let ad = NereyeKurali.yeniAd(a), Tasi.bilgi(y + "/" + ad) == nil, m.isWritableFile(atPath: y) {
        hepsi.append(Yer(yol: y + "/" + ad, ad: "Yeni klasör: “\(m.displayName(atPath: y + "/" + ad))”", aciklama: m.displayName(atPath: y), sigar: true, yeni: true))
      }
      let l = hepsi
      DispatchQueue.main.async {
        if self?.yazi == a { self?.bulunan = (a, s) }
        self?.goster(no, a, l, true)
      }
    }
  }
  private var gosterilen: String?

  private func goster(_ no: Int, _ a: String, _ l: [Yer], _ bitti: Bool) {
    guard sira == no, yazi == a else { return }
    let onceki = gosterilen == a && yerler.indices.contains(secili) ? yerler[secili].yol : nil
    // The line for a new folder is only known at the end. Until then the one from before stays, it may be chosen already.
    let l = !bitti && gosterilen == a ? l + yerler.filter { y in y.yeni && !l.contains { $0.yol == y.yol } } : l
    yerler = l
    secili = onceki.flatMap { y in l.firstIndex { $0.yol == y } } ?? 0
    (gosterilen, hazir) = (a, true)
    for y in l where istenen.insert(y.yol).inserted {
      // In the background, because macOS can take its time with icons.
      DispatchQueue.global(qos: .userInitiated).async { [weak self] in
        let r = y.yeni ? NereyeSecim.yeniSimge : NereyeSecim.simge(y.yol)
        DispatchQueue.main.async { self?.simgeler[y.yol] = r }
      }
    }
    if bitti { iz("nereye yerler: \(a) -> \(l.map { "\($0.yol) \($0.sigar.map { $0 ? "yeşil" : "kırmızı" } ?? "?")" })") }
    if bekleyenOnay { bekleyenOnay = false; onayla() }
  }

  /// The disks under /Volumes that may be offered
  private static func diskler() -> [String] {
    let k: Set<URLResourceKey> = [.volumeIsRemovableKey, .volumeIsReadOnlyKey, .volumeTotalCapacityKey, .volumeIsLocalKey]
    var r = [String]()
    for u in FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: Array(k), options: [.skipHiddenVolumes]) ?? [] where u.path.hasPrefix("/Volumes/") {
      guard let d = try? u.resourceValues(forKeys: k), d.volumeIsReadOnly != true, d.volumeIsLocal != false else { continue }
      // Some cases for SSDs call themselves removable too, but no stick is that big.
      if d.volumeIsRemovable == true, d.volumeTotalCapacity ?? 0 < 240_000_000_000 { continue }
      r.append(u.path)
    }
    return r.sorted()
  }

  private static let yeniSimge = NSWorkspace.shared.icon(for: .folder)

  private static func simge(_ yol: String) -> NSImage {
    let asil = NSWorkspace.shared.icon(forFile: yol), kenar = CGFloat(64), alan = NSRect(x: 0, y: 0, width: kenar, height: kenar)
    let d = try? URL(fileURLWithPath: yol).resourceValues(forKeys: [.labelColorKey, .labelNumberKey, .isVolumeKey])
    let renk = d?.isVolume != true && (d?.labelNumber ?? 0) > 0 ? d?.labelColor?.usingColorSpace(.sRGB) : nil
    guard let b = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(kenar), pixelsHigh: Int(kenar), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0), let c = NSGraphicsContext(bitmapImageRep: b) else { return asil }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = c
    c.imageInterpolation = .high
    asil.draw(in: alan)
    if let r = renk {
      // The shades of the folder stay, only its colour changes.
      c.cgContext.setBlendMode(.sourceAtop)
      c.cgContext.beginTransparencyLayer(auxiliaryInfo: nil)
      asil.draw(in: alan)
      c.cgContext.setBlendMode(.color)
      c.cgContext.setFillColor(r.cgColor)
      c.cgContext.fill(alan)
      c.cgContext.endTransparencyLayer()
    }
    NSGraphicsContext.restoreGraphicsState()
    let i = NSImage(size: NSSize(width: kenar / 2, height: kenar / 2))
    i.addRepresentation(b)
    return i
  }

  /// Is this the disk of the files already? Then moving needs no room at all.
  private static func yer(_ yol: String, _ neler: [String], _ boy: Int64?, _ ev: String) -> Yer {
    let k: Set<URLResourceKey> = [.volumeIdentifierKey, .volumeAvailableCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
    let d = try? URL(fileURLWithPath: yol).resourceValues(forKeys: k)
    let bos = max(Int64(d?.volumeAvailableCapacity ?? 0), d?.volumeAvailableCapacityForImportantUsage ?? 0)
    let ayni = neler.allSatisfy { y in
      guard let a = (try? URL(fileURLWithPath: y).resourceValues(forKeys: [.volumeIdentifierKey]))?.volumeIdentifier, let b = d?.volumeIdentifier else { return false }
      return a.isEqual(b)
    }
    let m = FileManager.default, ust = (yol as NSString).deletingLastPathComponent
    let parcalar: [String]
    if yol.hasPrefix("/Volumes/") { parcalar = ust == "/Volumes" ? ["Disk"] : ust.split(separator: "/").dropFirst().map(String.init) }
    else { parcalar = ust == ev ? [m.displayName(atPath: ev)] : ust.dropFirst(ev.count).split(separator: "/").map(String.init) }
    return Yer(yol: yol, ad: m.displayName(atPath: yol), aciklama: parcalar.joined(separator: " › "), sigar: ayni ? true : boy.map { $0 < bos }, bos: bos)
  }

  /// Asks the index macOS keeps anyway. Nothing on the disks is searched for this.
  private static func spotlight(_ s: String) -> [String] {
    let p = s.split(separator: " ").map { $0.filter { !"*\"\\'".contains($0) } }.filter { !$0.isEmpty }
    guard !p.isEmpty else { return [] }
    let q = "kMDItemContentType == \"public.folder\" && " + p.map { "kMDItemFSName == \"*\($0)*\"cd" }.joined(separator: " && ")
    guard let m = MDQueryCreate(nil, q as CFString, nil, nil) else { return [] }
    MDQuerySetSearchScope(m, [kMDQueryScopeComputer] as CFArray, 0)
    MDQuerySetMaxCount(m, 4000)
    guard MDQueryExecute(m, CFOptionFlags(kMDQuerySynchronous.rawValue)) else { return [] }
    return (0..<MDQueryGetResultCount(m)).compactMap { i in
      MDQueryGetResultAtIndex(m, i).flatMap { MDItemCopyAttribute(Unmanaged<MDItem>.fromOpaque($0).takeUnretainedValue(), kMDItemPath) as? String }
    }.map { $0.hasPrefix("/System/Volumes/Data/") ? String($0.dropFirst("/System/Volumes/Data".count)) : $0 }
  }
}

// MARK: - How it looks: as the list under the helmet

final class NereyePaneli: NSPanel {
  init(_ s: NereyeSecim) {
    super.init(contentRect: NSRect(x: 0, y: 0, width: 420, height: 200), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    (isOpaque, backgroundColor, hasShadow, level, hidesOnDeactivate) = (false, .clear, true, .floating, false)
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    title = "Nereye"
    // The same light ground as under the helmet. The bare material is a shade darker in a window of its own.
    let v = NSVisualEffectView(), h = NSHostingView(rootView: NereyeGorunumu(s: s).background(Color(nsColor: .windowBackgroundColor).opacity(0.55)))
    (v.material, v.blendingMode, v.state) = (.popover, .behindWindow, .active)
    v.wantsLayer = true
    let r: CGFloat = 16
    v.maskImage = {
      let i = NSImage(size: NSSize(width: 2 * r + 1, height: 2 * r + 1), flipped: false) { NSBezierPath(roundedRect: $0, xRadius: r, yRadius: r).fill(); return true }
      (i.capInsets, i.resizingMode) = (NSEdgeInsets(top: r, left: r, bottom: r, right: r), .stretch)
      return i
    }()
    h.translatesAutoresizingMaskIntoConstraints = false
    v.addSubview(h)
    NSLayoutConstraint.activate([h.topAnchor.constraint(equalTo: v.topAnchor), h.leadingAnchor.constraint(equalTo: v.leadingAnchor), h.trailingAnchor.constraint(equalTo: v.trailingAnchor), h.bottomAnchor.constraint(equalTo: v.bottomAnchor)])
    contentView = v
    setContentSize(h.fittingSize)
  }
  override var canBecomeKey: Bool { true }

  func goster() {
    let e = NSScreen.main ?? NSScreen.screens[0], a = e.visibleFrame
    setFrameOrigin(NSPoint(x: a.midX - frame.width / 2, y: a.minY + (a.height - frame.height) * 0.62))
    makeKeyAndOrderFront(nil)
  }
}

private struct NereyeGorunumu: View {
  @ObservedObject var s: NereyeSecim
  private static let satir: CGFloat = 46
  /// The green of macOS is too pale for small letters on a light ground.
  private static let yesil = Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .systemGreen : NSColor(srgbRed: 0.10, green: 0.52, blue: 0.22, alpha: 1) })

  var body: some View {
    VStack(spacing: 0) {
      ZStack(alignment: .trailing) {
        Text(s.baslik).font(.system(size: 20, weight: .bold)).frame(maxWidth: .infinity)
        HStack(spacing: -9) {
          ForEach(Array(s.resimler.enumerated()), id: \.offset) { _, r in
            (r.map { Image(nsImage: $0) } ?? Image(systemName: "doc.fill")).resizable().scaledToFit().frame(width: 34, height: 26).clipShape(RoundedRectangle(cornerRadius: 4)).shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
          }
        }
      }
      .frame(height: 52)
      Divider()
      HStack(spacing: 10) {
        Image(systemName: "magnifyingglass").foregroundColor(.secondary)
        AramaAlani(s: s)
      }
      .frame(height: 44)
      Divider()
      ZStack(alignment: .top) {
        if s.yerler.isEmpty, s.hazir { Text("Böyle bir klasör yok.").foregroundColor(.secondary).frame(height: Self.satir) }
        VStack(spacing: 0) {
          ForEach(Array(s.yerler.enumerated()), id: \.element.id) { i, y in
            satir(i, y)
            if i < s.yerler.count - 1 { Divider() }
          }
        }
        .opacity(s.hazir ? 1 : 0.35)
      }
      .frame(height: (Self.satir + 1) * CGFloat(NereyeSecim.enCok + (s.neler.isEmpty ? 0 : 1)) + 3, alignment: .top)
      Divider()
      HStack {
        Button("Vazgeç") { s.vazgec() }
        Spacer()
        if let b = s.boy { Text(NereyeGorunumu.yaz(b)).font(.caption).foregroundColor(.secondary) }
        Spacer()
        Button(s.neler.isEmpty ? "Git" : "Taşı") { s.onayla() }
          .disabled(!s.hazir || !s.yerler.indices.contains(s.secili) || s.yerler[s.secili].sigar == false)
      }
      .frame(height: 44)
    }
    .padding(.horizontal, 18).padding(.bottom, 2)
    .frame(width: 420)
    .fixedSize()
  }

  static func yaz(_ n: Int64) -> String { ByteCountFormatter.string(fromByteCount: n, countStyle: .file) }

  private func satir(_ i: Int, _ y: NereyeSecim.Yer) -> some View {
    // Only the small line tells whether there is room, like a light: green or red. Everything else looks as in Finder.
    let isik: Color = y.sigar == false ? .red : y.sigar == nil ? .secondary : Self.yesil
    return HStack(spacing: 11) {
      Group {
        if let r = s.simgeler[y.yol] { Image(nsImage: r).resizable().interpolation(.high) } else { Color.clear }
      }
      .frame(width: 30, height: 30)
      VStack(alignment: .leading, spacing: 1) {
        Text(y.ad).lineLimit(1)
        Text(y.sigar == false ? "Yer yetmiyor, \(NereyeGorunumu.yaz(y.bos)) boş" : y.aciklama).font(.system(size: 11)).foregroundColor(isik).lineLimit(1).truncationMode(.middle)
      }
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 10).frame(height: Self.satir)
    .background(RoundedRectangle(cornerRadius: 9).fill(Color.primary.opacity(i == s.secili ? 0.09 : 0)).padding(.vertical, 2))
    .contentShape(Rectangle())
    .onTapGesture { s.onayla(y.yol) }
    .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    .padding(.horizontal, -8)
  }
}

/// The line to write in. The arrows, Enter and esc belong to the list.
private struct AramaAlani: NSViewRepresentable {
  let s: NereyeSecim

  final class Yardimci: NSObject, NSTextFieldDelegate {
    let s: NereyeSecim
    init(_ s: NereyeSecim) { self.s = s }
    func controlTextDidChange(_ n: Notification) { if let f = n.object as? NSTextField { s.yazi = f.stringValue } }
    func control(_ c: NSControl, textView: NSTextView, doCommandBy k: Selector) -> Bool {
      switch k {
      case #selector(NSResponder.moveUp(_:)): s.gez(-1)
      case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.insertTab(_:)): s.gez(1)
      case #selector(NSResponder.insertNewline(_:)): s.onayla()
      case #selector(NSResponder.cancelOperation(_:)): s.vazgec()
      default: return false
      }
      return true
    }
  }

  private final class Alan: NSTextField {
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); DispatchQueue.main.async { [weak self] in self?.window?.makeFirstResponder(self) } }
  }

  func makeCoordinator() -> Yardimci { Yardimci(s) }
  func makeNSView(context: Context) -> NSTextField {
    let f = Alan()
    (f.isBordered, f.drawsBackground, f.focusRingType, f.font, f.placeholderString) = (false, false, .none, .systemFont(ofSize: 17), "Klasör adı")
    f.delegate = context.coordinator
    f.setContentHuggingPriority(.defaultLow, for: .horizontal)
    return f
  }
  func updateNSView(_ f: NSTextField, context: Context) {}
}
