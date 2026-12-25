import AppKit

/// Has Finder write the size of every folder in its lists. Finder counts itself, this only ticks its own box "Calculate all sizes".
final class Boyut {
  private var denenen = [String: Int](), giris = (yol: "", zaman: 0.0), mesgul = false
  private static var suruyor = false

  // MARK: One folder

  /// A folder with list settings of its own doesn't follow the general one. There the box is ticked in the view options, once.
  func bak(_ p: FinderBag.Pencere, _ finder: FinderBag, yine: @escaping (Double) -> Void) {
    let t = ProcessInfo.processInfo.systemUptime
    guard p.gorunum.bicim == "liste", !p.boyutlar else { return }
    if giris.yol != p.yol { giris = (p.yol, t) }
    // Not while the person is still on the way or holds something.
    guard t - giris.zaman > 0.3, NSEvent.pressedMouseButtons == 0, !mesgul, !Boyut.suruyor else { return yine(0.35) }
    guard denenen[p.yol, default: 0] < 2, finder.klasorVar(p.id) else { return }
    denenen[p.yol, default: 0] += 1
    mesgul = true
    DispatchQueue.global(qos: .userInitiated).async {
      let basti = Boyut.isaretle(birak: false)
      DispatchQueue.main.async {
        let tamam = finder.onPencere().map { $0.id != p.id || $0.yol != p.yol || $0.boyutlar } ?? true
        iz("boyut \(p.yol): \(basti) \(tamam)")
        self.mesgul = false
        // It was another box. Undo it and leave this folder alone.
        if !basti { yine(1.2) } else if !tamam { self.denenen[p.yol] = 9; gunluk("boyut: kutu bulunamadı"); DispatchQueue.global().async { _ = Boyut.isaretle(birak: true) } }
      }
    }
  }

  private static func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }

  /// Opens the view options, presses the box and closes them again. Takes about a quarter of a second.
  /// The box is found by its place, second from the end, because its name depends on the language.
  /// - Returns: whether a box was there to press
  private static func isaretle(birak: Bool) -> Bool {
    guard let pid = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first?.processIdentifier else { return false }
    let f = AXUIElementCreateApplication(pid)
    let panel = { (al(f, "AXWindows") as? [AXUIElement] ?? []).first { al($0, "AXSubrole") as? String == "AXSystemFloatingWindow" } }
    let tus = { for basili in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: 38, keyDown: basili); e?.flags = .maskCommand; e?.postToPid(pid) } }
    func hepsi(_ e: AXUIElement, _ d: Int = 0) -> [AXUIElement] { d > 6 ? [] : [e] + (al(e, "AXChildren") as? [AXUIElement] ?? []).flatMap { hepsi($0, d + 1) } }
    let acikti = panel() != nil
    var basti = false, ilk: Int?, sayi = 0
    if !acikti { tus() }
    for i in 0..<35 {
      if let p = panel() {
        if ilk == nil { ilk = i }
        let k = hepsi(p).filter { al($0, "AXRole") as? String == "AXCheckBox" }
        sayi = k.count
        // The list has many boxes, one per column. The other views have few.
        if k.count > 8 {
          let x = k[k.count - 2], dolu = (al(x, "AXValue") as? Int ?? 0) != 0
          if dolu == birak { AXUIElementPerformAction(x, kAXPressAction as CFString) }
          basti = true
          usleep(60_000)
          break
        }
      }
      usleep(20_000)
    }
    if !acikti, panel() != nil { tus() }
    iz("boyut paneli: önceden açık \(acikti), göründü \(ilk ?? -1), kutu \(sayi), bastı \(basti)")
    return basti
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
    f.terminate()
    DispatchQueue.global().async {
      // While it copies something, Finder doesn't end. Then this waits for the next time.
      for _ in 0..<50 where !f.isTerminated { usleep(100_000) }
      let bitti = f.isTerminated
      if bitti, var d = oku() {
        for b in var_(d) { var x = d[b] as! [String: Any]; x[k] = acik; d[b] = x }
        CFPreferencesSetAppValue(ad, d as CFDictionary, id)
        CFPreferencesAppSynchronize(id)
        UserDefaults.standard.set(acik, forKey: "boyutGenel")
      } else { gunluk("boyut: Finder kapanmadı") }
      let a = NSWorkspace.OpenConfiguration()
      a.activates = false
      if bitti { NSWorkspace.shared.openApplication(at: u, configuration: a) }
      DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
        suruyor = false
        guard bitti else { return }
        let geri = Set(finder.yollar())
        for y in yollar.reversed() where !geri.contains(y) { NSWorkspace.shared.open(URL(fileURLWithPath: y, isDirectory: true)) }
      }
    }
  }
}
