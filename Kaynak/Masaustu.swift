import AppKit

/// Keeps the desktop in the order of the snake. Looks only when something comes to the desktop or goes.
final class Masaustu {
  private static let metin = """
  on oku()
    with timeout of 5 seconds
      tell application id "com.apple.finder"
        set o to icon view options of window of desktop
        set a to arrangement of o
        set r to a is not in {arranged by name, arranged by modification date, arranged by creation date, arranged by size, arranged by kind, arranged by label}
        set {n, p, c} to {name, desktop position, class} of every item of desktop
        return {r, icon size of o, name of startup disk, n, p, c, name of every item of desktop is n}
      end tell
    end timeout
  end oku

  on tasi(l)
    with timeout of 10 seconds
      tell application id "com.apple.finder"
        repeat with e in l
          set {n, d, x, y} to contents of e
          try
            if d is 1 then
              set desktop position of disk n to {x, y}
            else
              set desktop position of item n of desktop to {x, y}
            end if
          end try
        end repeat
      end tell
    end timeout
  end tasi
  """
  private let betik = Betik(Masaustu.metin)
  private var fark = Fark(), akis: FSEventStreamRef?, uyarilar = [NSObjectProtocol](), bekleyen = [DispatchWorkItem](), sabir = 0, deneme = 0, baslamaSaati = 0.0
  private var saat: TimeInterval { ProcessInfo.processInfo.systemUptime }
  private(set) var calisiyor = false

  func basla() {
    dur()
    calisiyor = true
    fark.unut()
    let m = NSWorkspace.shared.notificationCenter
    for ad in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification] {
      uyarilar.append(m.addObserver(forName: ad, object: nil, queue: .main) { [weak self] _ in self?.sirala([0.4, 1.2, 3]) })
    }
    baslamaSaati = 0
    // Finder starts with an empty desktop and fills it. Nothing of that is new.
    uyarilar.append(m.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] n in
      guard (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier == Izci.finderKimligi else { return }
      guard let self = self else { return }
      self.fark.finderYeniden(self.saat)
      self.baslamaSaati = self.saat + 6
      self.sirala([6])
    })
    let yol = NSHomeDirectory() + "/Desktop"
    var c = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
    let geri: FSEventStreamCallback = { _, ben, n, olaylar, _, _ in
      guard let ben = ben, let o = unsafeBitCast(olaylar, to: NSArray.self) as? [[String: Any]] else { return }
      Unmanaged<Masaustu>.fromOpaque(ben).takeUnretainedValue().duy(o)
    }
    akis = FSEventStreamCreate(nil, geri, &c, [yol] as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.1, FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagUseExtendedData | kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagNoDefer))
    if let a = akis { FSEventStreamSetDispatchQueue(a, .main); if !FSEventStreamStart(a) { gunluk("masaüstü dinlenemiyor") } }
    sirala([0])
  }

  /// The disk reports what happened, with the number of the file. Only things lying directly on the desktop count, nothing inside folders.
  private func duy(_ olaylar: [[String: Any]]) {
    let masa = (NSHomeDirectory() as NSString).appendingPathComponent("Desktop")
    var ilgili = false
    for o in olaylar {
      guard let yol = o["path"] as? String else { continue }
      let ad = (yol as NSString).lastPathComponent
      if (yol as NSString).deletingLastPathComponent.hasSuffix(masa), ad != ".DS_Store" {
        ilgili = true
        // On the disk ":" stands for the "/" that Finder shows.
        if let no = (o["fileID"] as? NSNumber)?.uint64Value, no != 0 { fark.tani(ad.replacingOccurrences(of: ":", with: "/"), no) }
        iz("olay: \(ad) no \(o["fileID"] ?? "-")")
      }
    }
    if ilgili { sirala([0.1, 0.6, 1.8]) }
  }

  func dur() {
    calisiyor = false
    bekleyen.forEach { $0.cancel() }
    uyarilar.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
    (bekleyen, uyarilar) = ([], [])
    if let a = akis { FSEventStreamStop(a); FSEventStreamInvalidate(a); FSEventStreamRelease(a) }
    akis = nil
  }

  private func sirala(_ sureler: [Double]) {
    guard calisiyor else { return }
    bekleyen.forEach { $0.cancel() }
    bekleyen = sureler.map { s in
      let is_ = DispatchWorkItem { [weak self] in self?.simdi() }
      DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: is_)
      return is_
    }
  }

  /// Is a name being typed in Finder right now? Moving the icon would end that.
  private var adYaziliyor: Bool {
    guard Izin.erisim, let pid = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first?.processIdentifier else { return false }
    let u = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(u, 0.5)
    var e: CFTypeRef?, r: CFTypeRef?
    guard AXUIElementCopyAttributeValue(u, kAXFocusedUIElementAttribute as CFString, &e) == .success, let o = e, CFGetTypeID(o) == AXUIElementGetTypeID() else { return false }
    AXUIElementCopyAttributeValue(o as! AXUIElement, kAXRoleAttribute as CFString, &r)
    return [kAXTextFieldRole, kAXTextAreaRole].contains(r as? String ?? "")
  }

  /// Finder answers with a list of two numbers or with an old QuickDraw point, where the height comes first.
  private static func nokta(_ d: NSAppleEventDescriptor?) -> (x: Double, y: Double)? {
    guard let d = d else { return nil }
    if d.numberOfItems == 2, let x = d.atIndex(1), let y = d.atIndex(2) { return (Double(x.int32Value), Double(y.int32Value)) }
    let v = d.data
    guard v.count == 4 else { return nil }
    let s = v.withUnsafeBytes { ($0.loadUnaligned(fromByteOffset: 0, as: Int16.self), $0.loadUnaligned(fromByteOffset: 2, as: Int16.self)) }
    return (Double(s.1), Double(s.0))
  }

  private func simdi() {
    guard calisiyor, saat >= baslamaSaati else { return }
    iz("bak")
    if adYaziliyor, sabir < 60 { sabir += 1; sirala([0.5]); return }
    sabir = 0
    guard let d = betik.cagir("oku", []), d.numberOfItems == 7, let adlar = d.atIndex(4), let yerler = d.atIndex(5), let turler = d.atIndex(6) else { return }
    let ayar = UserDefaults(suiteName: Izci.finderKimligi)?.dictionary(forKey: "DesktopViewSettings")
    var liste = [Simge]()
    if adlar.numberOfItems > 0 {
      for i in 1...adlar.numberOfItems {
        guard let ad = adlar.atIndex(i)?.stringValue, let p = Masaustu.nokta(yerler.atIndex(i)) else { continue }
        liste.append(Simge(ad: ad, disk: turler.atIndex(i)?.typeCodeValue == 0x63646973, x: p.x, y: p.y))
      }
    }
    // For a moment after something came, Finder mixes up names and places, and the new icon has no place yet. Then nothing may be decided.
    if d.atIndex(7)?.booleanValue != true || liste.contains(where: { !$0.disk && $0.x == -1 && $0.y == -1 }) || fark.supheli(liste), deneme < 60 {
      deneme += 1
      iz("Finder daha hazır değil")
      // Mostly half a second is enough, but a busy Finder has taken four.
      sirala([deneme < 20 ? 0.12 : 0.5])
      return
    }
    deneme = 0
    let yeni = fark.bak(liste, zaman: saat)
    if fark.bekleyenVar { sirala([0.32, 0.8, 1.8]) }
    iz("masaüstü: \(liste.count) simge, \(adlar.numberOfItems) ad, yeni: \(yeni.map { $0.ad })")
    guard !yeni.isEmpty else { return }
    // When the person lets Finder sort the desktop or stack it, Finder decides.
    guard d.atIndex(1)?.booleanValue == true, ["None", ""].contains(ayar?["GroupBy"] as? String ?? "") else { iz("Finder sıralıyor: \(d.atIndex(1)?.description ?? "-") \(ayar?["GroupBy"] ?? "-")"); return }
    guard let e = NSScreen.screens.first else { return }
    let f = e.frame, v = e.visibleFrame
    let boy = Double(d.atIndex(2)?.int32Value ?? 64), aralik = ((ayar?["IconViewSettings"] as? [String: Any])?["gridSpacing"] as? NSNumber)?.doubleValue ?? 54
    let eski = liste.filter { s in !yeni.contains(s) }
    let y = Yilan(simgeler: eski, baslangic: d.atIndex(3)?.stringValue, alan: (v.minX, f.maxY - v.maxY, v.maxX, f.maxY - v.minY), boy: boy, aralik: aralik)
    let tasi = y.ekle(yeni, arasina: eski)
    guard !tasi.isEmpty else { iz("taşınacak yok: \(y) \(eski) \(yeni)"); return }
    let l = NSAppleEventDescriptor.list()
    for s in tasi {
      let b = NSAppleEventDescriptor.list()
      for (i, x) in [NSAppleEventDescriptor(string: s.ad), .init(int32: s.disk ? 1 : 0), .init(int32: Int32(s.x)), .init(int32: Int32(s.y))].enumerated() { b.insert(x, at: i + 1) }
      l.insert(b, at: l.numberOfItems + 1)
    }
    iz("yol \(y), taşınan: \(tasi)")
    _ = betik.cagir("tasi", [l])
    fark.tasindi(tasi)
  }
}
