import AppKit

/// Has Finder write the size of every folder in its lists. Finder counts itself, this only switches its own "Calculate all sizes" on.
final class Boyut {
  private var tamam = Set<String>(), giris = (id: 0, yol: "", zaman: 0.0), adim = (yol: "", no: 0, son: -1), sonrakiGiris = -1.0
  private static var suruyor = false
  /// Folders with list settings of their own where this app switched the sizes on
  private static var acilan: [String] {
    get { UserDefaults.standard.stringArray(forKey: "boyutAcilan") ?? [] }
    set { UserDefaults.standard.set(newValue, forKey: "boyutAcilan") }
  }

  // MARK: One folder

  /// Most folders follow the general setting. If a list shows no sizes a moment later, the folder has settings of its own.
  /// - Returns: when to look again, in seconds
  func bak(_ p: FinderBag.Pencere, _ finder: FinderBag, acik: Bool) -> Double? {
    let t = ProcessInfo.processInfo.systemUptime
    if giris.id != p.id || giris.yol != p.yol { giris = (p.id, p.yol, t) }
    guard p.gorunum.bicim == "liste", !Boyut.suruyor else { return nil }
    if !acik {
      // Switched off again: put back what this app has changed.
      if Boyut.acilan.contains(p.yol) { Boyut.acilan.removeAll { $0 == p.yol }; _ = finder.boyutlar(p.id, false); DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { _ = finder.boyutlar(p.id, false, yenile: true) } }
      return nil
    }
    guard !tamam.contains(p.yol) else { return nil }
    if giris.zaman == sonrakiGiris { return nil }
    if t - giris.zaman < 1 { return 1.1 - (t - giris.zaman) }
    if NSEvent.pressedMouseButtons != 0 { return 1 }
    if Boyut.gorunuyor() == false {
      // Finder needs a moment to keep the setting. Entered anew too soon, the folder has lost it again. So this goes step by step: switch on, enter anew, look whether it is still on.
      if adim.yol != p.yol { adim = (p.yol, 0, -1) }
      adim.no += 1
      let r = finder.boyutlar(p.id, true, yenile: adim.son == 3 || (adim.son == 0 && adim.no == 2)) ?? -1
      adim.son = r
      iz("boyut \(p.yol): \(r)")
      if r == 3, !Boyut.acilan.contains(p.yol) { Boyut.acilan.append(p.yol) }
      if adim.no == 1, r == 0 { return 1.2 }
      if adim.no < 6, r == 3 { return 0.6 }
      // Something is selected: then not now, but the next time the folder is entered.
      if r == 1 { (sonrakiGiris, adim) = (giris.zaman, ("", 0, -1)); return nil }
      if adim.no < 5, r == 2 { return 1.2 }
    }
    tamam.insert(p.yol)
    return nil
  }

  private static func ara(_ e: AXUIElement, _ id: String, _ d: Int = 0) -> AXUIElement? {
    if Ekranda.yazi(e, kAXIdentifierAttribute) == id { return e }
    guard d < 5 else { return nil }
    for c in Ekranda.cocuklar(e) { if let x = ara(c, id, d + 1) { return x } }
    return nil
  }

  /// Do the folders in the front list have a size? Nothing if there are no folders or it can't be seen.
  /// Asking Finder by script would spoil its view options (⌘J), so this only looks at what is on the screen.
  private static func gorunuyor() -> Bool? {
    guard let pid = FinderGozu.pid else { return nil }
    let f = AXUIElementCreateApplication(pid), al = Ekranda.al
    AXUIElementSetMessagingTimeout(f, 0.5)
    // Not simply the window in focus: while Finder copies, that can be its progress window.
    guard let w = (al(f, kAXWindowsAttribute) as? [AXUIElement])?.first(where: { Ekranda.yazi($0, kAXIdentifierAttribute) == "FinderWindow" }), let l = ara(w, "ListView") else { return nil }
    let satirlar = (al(l, kAXVisibleRowsAttribute) ?? al(l, kAXRowsAttribute)) as? [AXUIElement] ?? []
    var bos = false
    for r in satirlar.prefix(40) {
      let yazilar = Ekranda.cocuklar(r).flatMap { Ekranda.cocuklar($0) }
      // Only folders can be unfolded.
      guard yazilar.contains(where: { al($0, kAXRoleAttribute) as? String == "AXDisclosureTriangle" }) else { continue }
      let d = yazilar.compactMap { al($0, kAXValueAttribute) as? String }
      if d.contains(where: { $0.range(of: #"^\S+ ([KMGT]?B|bytes?|Bytes?|bayt|Bayt)$"#, options: .regularExpression) != nil }) { return true }
      if d.contains("--") { bos = true }
    }
    return bos ? false : nil
  }

  // MARK: All folders

  /// The general setting for lists. Finder reads it only when it starts, so it starts anew, and only when the switch was really turned.
  static func genel(_ acik: Bool, finder: FinderBag) {
    let id = "com.apple.finder" as CFString, ad = "StandardViewSettings" as CFString, k = "calculateAllSizes"
    guard !suruyor, UserDefaults.standard.bool(forKey: "boyutGenel") != acik else { return }
    CFPreferencesAppSynchronize(id)
    let oku = { CFPreferencesCopyAppValue(ad, id) as? [String: Any] }
    let var_ = { (d: [String: Any]) in ["ListViewSettings", "ExtendedListViewSettingsV2"].filter { d[$0] is [String: Any] } }
    guard let simdi = oku(), !var_(simdi).isEmpty else { UserDefaults.standard.set(acik, forKey: "boyutGenel"); return }
    if var_(simdi).allSatisfy({ ((simdi[$0] as? [String: Any])?[k] as? Bool ?? false) == acik }) { UserDefaults.standard.set(acik, forKey: "boyutGenel"); return }
    guard let f = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first, let u = f.bundleURL else { return }
    suruyor = true
    let yollar = finder.yollar()
    DispatchQueue.global().async {
      var eski = f, bitti = false
      for _ in 0..<3 where !bitti {
        eski.terminate()
        // While it copies something, Finder doesn't end. Then this waits for the next time.
        for _ in 0..<250 where !eski.isTerminated { usleep(20_000) }
        guard eski.isTerminated, var d = oku() else { break }
        for b in var_(d) { var x = d[b] as! [String: Any]; x[k] = acik; d[b] = x }
        CFPreferencesSetAppValue(ad, d as CFDictionary, id)
        CFPreferencesAppSynchronize(id)
        let yazildi = Date()
        bitti = true
        // macOS sometimes starts Finder by itself, before this was written. Then once more.
        usleep(200_000)
        if let y = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first, y.processIdentifier != eski.processIdentifier, (y.launchDate ?? .distantPast) < yazildi { (eski, bitti) = (y, false); usleep(1_500_000) }
      }
      if bitti { UserDefaults.standard.set(acik, forKey: "boyutGenel") } else { gunluk("boyut: Finder kapanmadı") }
      let a = NSWorkspace.OpenConfiguration()
      a.activates = false
      UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "finderAcildi")
      // Opened too soon, macOS still takes the old one for running and says "Finder is not open anymore".
      let calisan = { !NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).isEmpty }
      for _ in 0..<15 where !calisan() { usleep(100_000) }
      if !calisan() { NSWorkspace.shared.openApplication(at: u, configuration: a) }
      DispatchQueue.main.async { geriAc(yollar, finder, 12) }
    }
  }

  /// Opens the windows again that were there before, as soon as Finder listens.
  private static func geriAc(_ yollar: [String], _ finder: FinderBag, _ kalan: Int) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
      guard finder.hazir() else { if kalan > 0 { geriAc(yollar, finder, kalan - 1) } else { suruyor = false }; return }
      suruyor = false
      let geri = Set(finder.yollar())
      for y in yollar.reversed() where !geri.contains(y) { NSWorkspace.shared.open(URL(fileURLWithPath: y, isDirectory: true)) }
    }
  }
}
