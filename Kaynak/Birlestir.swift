import AppKit

/// Folders of the same name are put together, as on Windows. Finder only offers that when it copies, and then it silently keeps the newer of two files.
/// So this answers Finder's question itself: it lets Finder merge where no file is there twice, and otherwise does it with `Birlesme` and asks about each file.
final class Birlestir {
  private struct Hareket { var neler: [URL], yerler: [URL], tasima: Bool, zaman: TimeInterval }
  private static let metin = """
  on yerler()
    with timeout of 3 seconds
      tell application id "com.apple.finder"
        set r to {}
        repeat with n in (get id of every Finder window)
          try
            set k to bounds of Finder window id n
            set r to r & {item 1 of k, item 2 of k, item 3 of k, item 4 of k, POSIX path of (target of Finder window id n as alias)}
          end try
        end repeat
        return r
      end tell
    end timeout
  end yerler

  on yapistirma()
    with timeout of 3 seconds
      tell application id "com.apple.finder" to return POSIX path of (insertion location as alias)
    end timeout
  end yapistirma
  """
  private let betik = Betik(Birlestir.metin)
  private lazy var gozu = FinderGozu([kAXWindowCreatedNotification]) { [weak self] _ in self?.bak() }
  private var dinleyiciler = [Any](), saatci: Timer?, baslangic = 0.0, sonSoru = "", soruZamani = 0.0, soruBitti = false, sonTik = 0.0, panoSayisi = 0
  private var suruklenen: Hareket?, yapistirilan: Hareket?, kuyruk = [() -> Void](), mesgul = false
  private var saat: TimeInterval { ProcessInfo.processInfo.systemUptime }
  private(set) var calisiyor = false

  func basla() {
    dur()
    calisiyor = true
    panoSayisi = NSPasteboard(name: .drag).changeCount
    let ekle = { (m: NSEvent.EventTypeMask, f: @escaping (NSEvent) -> Void) in
      if let d = NSEvent.addGlobalMonitorForEvents(matching: m, handler: f) { self.dinleyiciler.append(d) }
    }
    ekle([.leftMouseUp]) { [weak self] e in self?.birakildi(e) }
    ekle([.leftMouseDown]) { [weak self] _ in if let self = self { self.sonTik = self.saat } }
    ekle([.keyDown]) { [weak self] e in
      let t = e.modifierFlags.intersection([.command, .option, .control, .shift])
      guard let self = self, e.charactersIgnoringModifiers?.lowercased() == "v", t == .command || t == [.command, .option], NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Izci.finderKimligi else { return }
      self.yapistirilan = self.panodan(tasima: t.contains(.option))
    }
    gozu.basla()
    bak()
  }

  func dur() {
    calisiyor = false
    dinleyiciler.forEach { NSEvent.removeMonitor($0) }
    dinleyiciler = []
    gozu.dur()
    saatci?.invalidate()
    (saatci, suruklenen, yapistirilan, sonSoru) = (nil, nil, nil, "")
  }

  // MARK: What goes where

  private static func dosyalar(_ p: NSPasteboard) -> [URL] {
    (p.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []).map { URL(fileURLWithPath: ($0 as NSURL).filePathURL?.path ?? $0.path) }
  }

  private func panodan(tasima: Bool) -> Hareket? {
    let n = Birlestir.dosyalar(.general)
    guard n.contains(where: { Birlesme.klasorMu(Yol($0)) }), let y = betik.cagir("yapistirma", [])?.stringValue else { return nil }
    return Hareket(neler: n, yerler: [URL(fileURLWithPath: y)], tasima: tasima, zaman: saat)
  }

  /// The mouse was let go. Was something carried, and where to?
  private func birakildi(_ e: NSEvent) {
    let p = NSPasteboard(name: .drag)
    guard p.changeCount != panoSayisi, let yer = e.cgEvent?.location else { return }
    panoSayisi = p.changeCount
    let n = Birlestir.dosyalar(p)
    guard n.contains(where: { Birlesme.klasorMu(Yol($0)) }) else { return }
    suruklenen = Hareket(neler: n, yerler: hedefler(yer), tasima: e.modifierFlags.contains(.command), zaman: saat)
    iz("bırakıldı: \(n.map { $0.path }) -> \(suruklenen!.yerler.map { $0.path })")
  }

  /// The folders that may be meant by this place, the likeliest first
  private func hedefler(_ yer: CGPoint) -> [URL] {
    let yol = Ekranda.noktada(yer)
    var r = [URL]()
    let ekle = { (u: URL?) in if let u = u, !r.contains(u) { r.append(u) } }
    let adres = { (e: AXUIElement) -> URL? in (Ekranda.al(e, kAXURLAttribute) as? URL).flatMap { ($0 as NSURL).filePathURL }.map { URL(fileURLWithPath: $0.path) } }
    // The file or folder under the mouse: into it, or next to it
    for (i, e) in yol.prefix(4).enumerated() {
      let rol = Ekranda.yazi(e, kAXRoleAttribute)
      guard [kAXImageRole, kAXTextFieldRole, kAXStaticTextRole, kAXCellRole, kAXRowRole, kAXGroupRole].contains(rol) else {
        // An empty place in a column: next to what is in it
        if rol == kAXListRole, i == 0 { ekle(Ekranda.icinde(e, 2).lazy.compactMap(adres).first?.deletingLastPathComponent()) }
        break
      }
      if let u = Ekranda.icinde(e, 2).lazy.compactMap(adres).first {
        if Birlesme.klasorMu(Yol(u)) { ekle(u) }
        ekle(u.deletingLastPathComponent())
        break
      }
    }
    // A disk or a place in the sidebar
    if yol.contains(where: { Ekranda.yazi($0, kAXRoleAttribute) == kAXOutlineRole && Ekranda.yazi($0, kAXIdentifierAttribute) != "ListView" }), let s = yol.first(where: { Ekranda.yazi($0, kAXRoleAttribute) == kAXRowRole }) ?? yol.first {
      let adlar = Set(Ekranda.icinde(s, 3).map { Ekranda.yazi($0, kAXValueAttribute) }), m = FileManager.default
      let yerler = (m.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes]) ?? []) + [m.homeDirectoryForCurrentUser] + [.desktopDirectory, .documentDirectory, .downloadsDirectory, .moviesDirectory, .musicDirectory, .picturesDirectory].compactMap { m.urls(for: $0, in: .userDomainMask).first }
      yerler.filter { adlar.contains(m.displayName(atPath: $0.path)) }.forEach { ekle($0) }
      return r
    }
    if let w = yol.first(where: { Ekranda.yazi($0, kAXIdentifierAttribute) == "FinderWindow" }) {
      var alan = CGRect.zero
      if let a = Ekranda.al(w, "AXFrame") { AXValueGetValue(a as! AXValue, .cgRect, &alan) }
      if let d = betik.cagir("yerler", []), d.numberOfItems >= 5 {
        for i in 0..<d.numberOfItems / 5 {
          let k: [Double] = (1...4).map { Double(d.atIndex(i * 5 + $0)?.int32Value ?? 0) }
          if abs(k[0] - alan.minX) < 3, abs(k[1] - alan.minY) < 3, abs(k[2] - alan.maxX) < 3, let y = d.atIndex(i * 5 + 5)?.stringValue { ekle(URL(fileURLWithPath: y)) }
        }
      }
    } else if yol.contains(where: { Ekranda.yazi($0, kAXDescriptionAttribute) == "desktop" }) {
      ekle(FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first)
    }
    return r
  }

  /// The two folders this question is about. Only if everything fits: the name, the folder that comes and the one that is there.
  /// - Parameter sure: how long ago it may have been, in seconds
  private func eslestir(_ soru: String, sure: Double) -> (kaynak: URL, hedef: URL, tasima: Bool)? {
    let bul = { (h: Hareket?) -> (kaynak: URL, hedef: URL, tasima: Bool, zaman: Double)? in
      guard let h = h, self.saat - h.zaman < sure else { return nil }
      for k in h.neler where Birlestir.geciyor(k.lastPathComponent, soru) && Birlesme.klasorMu(Yol(k)) {
        for y in h.yerler {
          let d = y.appendingPathComponent(k.lastPathComponent)
          if y.path != k.deletingLastPathComponent().path, !(y.path + "/").hasPrefix(k.path + "/"), Birlesme.klasorMu(Yol(d)) { return (k, d, h.tasima, h.zaman) }
        }
      }
      return nil
    }
    // Something was carried since, and where it was let go isn't known yet.
    guard NSPasteboard(name: .drag).changeCount == panoSayisi else { return nil }
    let a = bul(suruklenen), b = bul(yapistirilan)
    guard let x = a.map({ x in b.map { $0.zaman > x.zaman ? $0 : x } ?? x }) ?? b else {
      // Neither carried nor pasted by key. Then it was the menu, but only if a click was the last thing.
      guard sonTik > max(suruklenen?.zaman ?? 0, yapistirilan?.zaman ?? 0) + 0.2 else { return nil }
      return bul(panodan(tasima: false)).map { ($0.kaynak, $0.hedef, false) }
    }
    // Clicked since then? Then it may as well have been the menu. If that would mean other folders, nobody can tell, and it stays Finder's question.
    if sonTik > x.zaman + 0.2, let m = bul(panodan(tasima: false)), m.kaynak != x.kaynak || m.hedef != x.hedef { return nil }
    return (x.kaynak, x.hedef, x.tasima)
  }

  /// Every folder is answered for once. What was carried or pasted earlier must never be taken for something new.
  private func kullanildi(_ u: URL) {
    suruklenen?.neler.removeAll { $0 == u }
    yapistirilan?.neler.removeAll { $0 == u }
  }

  /// Is this name in the text, in quotation marks of whatever kind?
  static func geciyor(_ ad: String, _ metin: String) -> Bool {
    let a = NSRegularExpression.escapedPattern(for: ad.replacingOccurrences(of: ":", with: "/").precomposedStringWithCanonicalMapping)
    return metin.precomposedStringWithCanonicalMapping.range(of: "[“”„«»‹›‚‘’「『\"'][\\s\u{a0}\u{202f}]*\(a)[\\s\u{a0}\u{202f}]*[“”„«»‹›‚‘’」』\"']", options: .regularExpression) != nil
  }

  // MARK: Finder's question

  /// Finder's words for its buttons, in every language it speaks
  private static let sozler: [String: Set<String>] = {
    let anahtar = ["birlestir": ("PE109", ["Merge", "Zusammenführen", "Birleştir"]), "atla": ("PE112", ["Skip", "Überspringen", "Atla"]), "dur": ("PE107", ["Stop", "Stoppen", "Durdur"]), "degistir": ("PE108", ["Replace", "Ersetzen", "Değiştir"])]
    var r = anahtar.mapValues { Set($0.1) }
    let y = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app/Contents/Resources/LocalizableMerged.loctable")
    guard let d = try? Data(contentsOf: y), let t = try? PropertyListSerialization.propertyList(from: d, format: nil) as? [String: Any], let en = t["en"] as? [String: Any] else { return r }
    for (ad, (no, bilinen)) in anahtar where en[no] as? String == bilinen[0] {
      for case let dil as [String: Any] in t.values { if let s = dil[no] as? String { r[ad]?.insert(s) } }
    }
    return r
  }()

  /// Looks at Finder's progress window. Only while there is one, a clock runs.
  private func bak() {
    guard calisiyor, let pid = FinderGozu.pid else { return }
    let f = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(f, 0.5)
    let ilerleme = (Ekranda.al(f, kAXWindowsAttribute) as? [AXUIElement] ?? []).filter { Ekranda.yazi($0, kAXIdentifierAttribute) == "Progress" }
    guard !ilerleme.isEmpty else {
      saatci?.invalidate()
      (saatci, sonSoru) = (nil, "")
      return
    }
    if saatci == nil { baslangic = saat }
    // Often in the beginning, when questions come. Later once a second is enough.
    let ara = saat - baslangic < 10 ? 0.15 : 1
    if saatci?.timeInterval != ara {
      saatci?.invalidate()
      let t = Timer(timeInterval: ara, repeats: true) { [weak self] _ in self?.bak() }
      RunLoop.main.add(t, forMode: .common)
      saatci = t
    }
    for (metin, dugmeler) in ilerleme.flatMap(sorular) {
      let dugme = { (s: String) -> AXUIElement? in dugmeler.first { Birlestir.sozler[s]?.contains($0.ad) ?? false }?.e }
      guard dugme("degistir") != nil else { continue }
      if metin != sonSoru { (sonSoru, soruZamani, soruBitti) = (metin, saat, false) }
      // The news of the mouse or the key sometimes comes a moment after the question. First everything has to have arrived.
      if !soruBitti, saat - soruZamani > 0.3 {
        soruBitti = cevapla(metin, birlestir: dugme("birlestir"), gec: dugme("atla") ?? dugme("dur"))
        if !soruBitti, saat - soruZamani > 3 { soruBitti = true; iz("soru eşleşmedi: \(metin.prefix(80))") }
      }
      return
    }
    sonSoru = ""
  }

  /// The texts in the window, each with the buttons after it
  private func sorular(_ w: AXUIElement) -> [(String, [(ad: String, e: AXUIElement)])] {
    var r = [(String, [(ad: String, e: AXUIElement)])]()
    for e in Ekranda.icinde(w, 4) {
      switch Ekranda.yazi(e, kAXRoleAttribute) {
      case kAXStaticTextRole: r.append((Ekranda.yazi(e, kAXValueAttribute), []))
      case kAXButtonRole: let ad = Ekranda.yazi(e, kAXTitleAttribute); if !ad.isEmpty, !r.isEmpty { r[r.count - 1].1.append((ad, e)) }
      default: break
      }
    }
    return r.filter { $0.1.count > 1 }
  }

  /// - Returns: false if it isn't clear yet which folders are meant
  private func cevapla(_ soru: String, birlestir: AXUIElement?, gec: AXUIElement?) -> Bool {
    guard let (kaynak, hedef, tasima) = eslestir(soru, sure: birlestir == nil ? 30 : 300) else { return false }
    kullanildi(kaynak)
    DispatchQueue.global(qos: .userInitiated).async {
      // macOS may ask here whether this app may look into the folder. If not, Finder's question simply stays.
      guard let b = try? Birlesme(kaynak: Yol(kaynak), hedef: Yol(hedef)) else { return gunluk("birleştir: klasör okunamadı") }
      iz("birleştir \(kaynak.path) -> \(hedef.path): \(b.yeni.count) yeni, \(b.cakisan.count) çakışan, Finder birleştirir mi: \(birlestir != nil)")
      DispatchQueue.main.async {
        guard self.calisiyor else { return }
        if let d = birlestir, b.cakisan.isEmpty { AXUIElementPerformAction(d, kAXPressAction as CFString); return }
        guard let d = gec, AXUIElementPerformAction(d, kAXPressAction as CFString) == .success else { return gunluk("birleştir: Finder'ın sorusu kapanmadı") }
        self.kuyruk.append { [weak self] in self?.yap(b, kopya: birlestir != nil && !tasima) }
        self.sonraki()
      }
    }
    return true
  }

  private func sonraki() {
    guard !mesgul, !kuyruk.isEmpty else { return }
    mesgul = true
    // Finder has to let go of the folder first.
    bekletmeden(0.25) { self.kuyruk.removeFirst()() }
  }

  /// From the run loop and not from the main queue: a question on the screen would hold up everything else that waits there.
  private func bekletmeden(_ s: Double, _ f: @escaping () -> Void) { RunLoop.main.add(Timer(timeInterval: s, repeats: false) { _ in f() }, forMode: .common) }

  private func yap(_ b: Birlesme, kopya: Bool) {
    var kararlar = [Birlesme.Karar]()
    for (i, c) in b.cakisan.enumerated() {
      let (k, hepsi) = Birlestir.sor(c, b.hedef.lastPathComponent, kalan: b.cakisan.count - i - 1)
      kararlar.append(k)
      if hepsi { kararlar += Array(repeating: k, count: b.cakisan.count - i - 1); break }
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let h = !kopya && b.ayniDisk ? b.tasi(kararlar) : b.kopyala(kararlar, tasima: !kopya, finder: Birlestir.finderKopyala)
      iz("birleşti: \(b.hedef.path) \(h)")
      DispatchQueue.main.async {
        guard !h.isEmpty else { self.mesgul = false; self.sonraki(); return }
        gunluk("birleştir: \(h)")
        self.bekletmeden(0) {
          let a = NSAlert()
          a.messageText = "“\(b.hedef.lastPathComponent)” tam birleşmedi"
          a.informativeText = "Bunlar eski yerinde kaldı, hiçbir şey silinmedi:\n" + h.prefix(6).joined(separator: "\n")
          a.addButton(withTitle: "Tamam")
          NSApp.activate(ignoringOtherApps: true)
          a.runModal()
          self.mesgul = false
          self.sonraki()
        }
      }
    }
  }

  private static func sor(_ c: Birlesme.Cakisma, _ klasor: String, kalan: Int) -> (Birlesme.Karar, Bool) {
    let bilgi = { (u: Yol) -> String in
      let d = try? u.url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey])
      let f = DateFormatter()
      (f.locale, f.dateFormat) = (Locale(identifier: "tr_TR"), "d MMMM yyyy, HH:mm")
      let boy = d?.isDirectory == true ? "klasör" : ByteCountFormatter.string(fromByteCount: Int64(d?.fileSize ?? 0), countStyle: .file)
      return "\(boy), \(d?.contentModificationDate.map { f.string(from: $0) } ?? "")"
    }
    let a = NSAlert()
    a.messageText = "“\(c.gelen.lastPathComponent)” zaten var"
    a.informativeText = "“\(klasor)” klasörleri birleşiyor ve bu dosya ikisinde de var.\n\nBuradaki: \(bilgi(c.duran))\nGelen: \(bilgi(c.gelen))\n\nDeğiştirirsen buradaki dosya Çöp Sepeti’ne gider."
    a.addButton(withTitle: "İkisini de tut")
    a.addButton(withTitle: "Değiştir")
    a.addButton(withTitle: "Atla").keyEquivalent = "\u{1b}"
    if kalan > 0 {
      a.showsSuppressionButton = true
      a.suppressionButton?.title = kalan == 1 ? "Kalan 1 dosya için de aynısını yap" : "Kalan \(kalan) dosya için de aynısını yap"
    }
    a.window.level = .floating
    NSApp.activate(ignoringOtherApps: true)
    let r = a.runModal()
    return (r == .alertFirstButtonReturn ? .ikisi : r == .alertSecondButtonReturn ? .degistir : .atla, a.suppressionButton?.state == .on)
  }

  /// Has Finder copy these into that folder and waits for it.
  private static func finderKopyala(_ neler: [URL], _ nereye: URL) throws {
    let kod = { (s: String) -> UInt32 in s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
    let e = NSAppleEventDescriptor(eventClass: kod("core"), eventID: kod("clon"), targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: Izci.finderKimligi), returnID: -1, transactionID: 0)
    let l = NSAppleEventDescriptor.list()
    for (i, u) in neler.enumerated() { l.insert(NSAppleEventDescriptor(fileURL: u), at: i + 1) }
    e.setParam(l, forKeyword: kod("----"))
    e.setParam(NSAppleEventDescriptor(fileURL: nereye), forKeyword: kod("insh"))
    let r = try e.sendEvent(options: [.waitForReply], timeout: 7 * 86400)
    let no = r.paramDescriptor(forKeyword: kod("errn"))?.int32Value ?? 0
    guard no == 0 else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(no), userInfo: [NSLocalizedDescriptionKey: no == -128 ? "Kopyalama durduruldu." : r.paramDescriptor(forKeyword: kod("errs"))?.stringValue ?? "Finder hatası \(no)"]) }
  }
}
