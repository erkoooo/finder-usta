import AppKit
import CoreServices
import QuickLookThumbnailing
import SwiftUI

/// ⌘esc in Finder: a small field asks where the selected files should go. Two or three letters and Enter, and Finder moves them.
/// Finder does the moving itself, by its own ⌥⌘V. So there is its progress, its sound, its question about equal names and ⌘Z.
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
  private var tasiniyor = false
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
    s.sec = { [weak self] y in self?.secildi(y, neler) }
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

  private func secildi(_ yol: String, _ neler: [String]) {
    kapat()
    guard FileManager.default.fileExists(atPath: yol) else { return NSSound.beep() }
    if neler.isEmpty {
      if betik.cagir("git", [.init(string: yol)]) != nil { ogren(yol) } else { NSSound.beep() }
      return
    }
    let kalan = neler.filter { ($0 as NSString).deletingLastPathComponent != yol && FileManager.default.fileExists(atPath: $0) }
    guard !kalan.isEmpty else { return NSSound.beep() }
    tasiniyor = true
    // The window that opens for a moment is nobody's last folder.
    izci.beklet(true)
    let p = NSPasteboard.general
    p.clearContents()
    guard p.writeObjects(kalan.map { NSURL(fileURLWithPath: $0) }), let n = betik.cagir("ac", [.init(string: yol)])?.int32Value else { return bitti(nil, "pencere açılmadı") }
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
      if gitti || ilerleme { ogren(yol); return bitti(n, nil) }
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
    var id: String { yol }
  }
  @Published var yazi = "" { didSet { if yazi != oldValue { ara() } } }
  @Published private(set) var yerler = [Yer]()
  @Published var secili = 0
  @Published private(set) var resimler = [NSImage?]()
  @Published private(set) var boy: Int64?
  let neler: [String]
  var sec: (String) -> Void = { _ in }, vazgec: () -> Void = {}
  private let son: [String: NereyeKurali.Son], ev = NSHomeDirectory(), kuyruk = DispatchQueue(label: "local.finderusta.nereye", qos: .userInitiated)
  private var sira = 0
  static let enCok = 5

  init(_ neler: [String], _ son: [String: NereyeKurali.Son]) {
    (self.neler, self.son) = (neler, son)
    ara()
    guard !neler.isEmpty else { return }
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

  func gez(_ n: Int) { if !yerler.isEmpty { secili = min(max(0, secili + n), yerler.count - 1) } }

  func onayla(_ i: Int? = nil) {
    let i = i ?? secili
    guard yerler.indices.contains(i) else { return NSSound.beep() }
    secili = i
    // Red: there is no room, so nothing is moved.
    guard yerler[i].sigar != false else { return NSSound.beep() }
    sec(yerler[i].yol)
  }

  private func ara() {
    sira += 1
    let no = sira, a = yazi, son = son, neler = neler, boy = boy, ev = ev
    kuyruk.async { [weak self] in
      guard self?.sira == no else { return }
      let m = FileManager.default
      let bilinen = [.desktopDirectory, .downloadsDirectory, .documentDirectory, .moviesDirectory, .picturesDirectory, .musicDirectory].compactMap { m.urls(for: $0, in: .userDomainMask).first?.path }
      let diskler = NereyeSecim.diskler()
      var hepsi = Array(son.keys) + bilinen + diskler.keys
      if a.trimmingCharacters(in: .whitespaces).count > 1 { hepsi += NereyeSecim.spotlight(a) }
      let tamam = hepsi.filter { y in
        guard NereyeKurali.uygun(y, ev: ev), NereyeKurali.olur(y, neler) else { return false }
        // Only disks that belong to the Mac. No sticks.
        if y.hasPrefix("/Volumes/") { return diskler.keys.contains { y == $0 || y.hasPrefix($0 + "/") } }
        return true
      }
      // Without a word: what was used last, then the usual folders in their usual order
      let simdi = Date().timeIntervalSince1970
      let r: [String]
      if a.trimmingCharacters(in: .whitespaces).isEmpty {
        let once = NereyeKurali.sirala(tamam.filter { son[$0] != nil }, "", son, simdi, enCok: 20)
        r = once + (bilinen + diskler.keys.sorted()).filter { tamam.contains($0) && !once.contains($0) }
      } else { r = NereyeKurali.sirala(tamam, a, son, simdi, enCok: 20) }
      var y = [Yer]()
      for yol in r where y.count < NereyeSecim.enCok {
        var k: ObjCBool = false
        guard m.fileExists(atPath: yol, isDirectory: &k), k.boolValue, m.isWritableFile(atPath: yol) else { continue }
        y.append(NereyeSecim.yer(yol, neler, boy, ev))
      }
      let sonuc = y
      DispatchQueue.main.async {
        guard let self = self, self.sira == no else { return }
        let eski = self.yerler.indices.contains(self.secili) ? self.yerler[self.secili].yol : nil
        self.yerler = sonuc
        // The same word, only the room is known now: the choice stays.
        if a == self.gosterilen, let e = eski, let i = sonuc.firstIndex(where: { $0.yol == e }) { self.secili = i } else { self.secili = 0 }
        self.gosterilen = a
        iz("nereye yerler: \(a) -> \(sonuc.map { "\($0.yol) \($0.sigar.map { $0 ? "yeşil" : "kırmızı" } ?? "?")" })")
      }
    }
  }
  private var gosterilen = ""

  /// The disks under /Volumes that may be offered
  private static func diskler() -> [String: Bool] {
    let k: Set<URLResourceKey> = [.volumeIsRemovableKey, .volumeIsReadOnlyKey, .volumeTotalCapacityKey, .volumeIsLocalKey]
    var r = [String: Bool]()
    for u in FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: Array(k), options: [.skipHiddenVolumes]) ?? [] where u.path.hasPrefix("/Volumes/") {
      guard let d = try? u.resourceValues(forKeys: k), d.volumeIsReadOnly != true, d.volumeIsLocal != false else { continue }
      // Some cases for SSDs call themselves removable too, but no stick is that big.
      if d.volumeIsRemovable == true, d.volumeTotalCapacity ?? 0 < 240_000_000_000 { continue }
      r[u.path] = true
    }
    return r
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
    let v = NSVisualEffectView(), h = NSHostingView(rootView: NereyeGorunumu(s: s))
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

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 10) {
        Text(s.baslik).font(.system(size: 20, weight: .bold))
        Spacer(minLength: 0)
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
        if s.yerler.isEmpty { Text("Böyle bir klasör yok.").foregroundColor(.secondary).frame(height: Self.satir) }
        VStack(spacing: 0) {
          ForEach(Array(s.yerler.enumerated()), id: \.element.id) { i, y in satir(i, y) }
        }
      }
      .frame(height: Self.satir * CGFloat(NereyeSecim.enCok) + 8, alignment: .center)
      Divider()
      HStack {
        Button("Vazgeç") { s.vazgec() }
        Spacer()
        if let b = s.boy { Text(NereyeGorunumu.yaz(b)).font(.caption).foregroundColor(.secondary) }
        Spacer()
        Button(s.neler.isEmpty ? "Git" : "Taşı") { s.onayla() }
          .disabled(!s.yerler.indices.contains(s.secili) || s.yerler[s.secili].sigar == false)
      }
      .frame(height: 44)
    }
    .padding(.horizontal, 18).padding(.bottom, 2)
    .frame(width: 420)
    .fixedSize()
  }

  static func yaz(_ n: Int64) -> String { ByteCountFormatter.string(fromByteCount: n, countStyle: .file) }

  private func satir(_ i: Int, _ y: NereyeSecim.Yer) -> some View {
    let renk: Color = y.sigar == false ? .red : y.sigar == nil ? .gray : .green
    return HStack(spacing: 11) {
      Image(systemName: "folder.fill").font(.system(size: 21)).foregroundColor(renk).frame(width: 28)
      VStack(alignment: .leading, spacing: 1) {
        Text(y.ad).lineLimit(1)
        Text(y.sigar == false ? "Yer yetmiyor, \(NereyeGorunumu.yaz(y.bos)) boş" : y.aciklama).font(.caption).foregroundColor(y.sigar == false ? .red : .secondary).lineLimit(1).truncationMode(.middle)
      }
      Spacer(minLength: 0)
      if i == s.secili { Image(systemName: "return").foregroundColor(.secondary) }
    }
    .padding(.horizontal, 10).frame(height: Self.satir)
    .background(RoundedRectangle(cornerRadius: 9).fill(renk.opacity(i == s.secili ? 0.2 : 0)))
    .contentShape(Rectangle())
    .onTapGesture { s.onayla(i) }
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
