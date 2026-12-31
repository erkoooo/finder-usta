import Foundation

/// The small programs inside this app that Finder starts itself: for its menu, for the pictures and for the preview.
enum Ekler {
  static let menu = ["FinderUstaMenu"], video = ["FinderUstaResim", "FinderUstaFilm"], bosalt = ["FinderUstaBosalt"], klasor = ["FinderUstaKlasor"], zip = ["FinderUstaZip"]
  /// The buttons in Finder's toolbar, one program each, because each may have only one
  static let dugmeler = ["duz": "FinderUstaDuz", "filmler": "FinderUstaFilmler", "yeniler": "FinderUstaYeniler", "gizli": "FinderUstaGizli"]
  static func kimlik(_ ad: String) -> String { "local.finderusta.app." + ad.dropFirst("FinderUsta".count).lowercased() }

  static func ac(_ adlar: [String]) {
    sira.async { calistir(adlar.flatMap { [["-a", yol($0)], ["-e", "use", "-i", kimlik($0)]] }) }
  }
  private static func yol(_ ad: String) -> String { Bundle.main.bundleURL.appendingPathComponent("Contents/PlugIns/\(ad).appex").path }
  /// Finder puts a button into its toolbar only the first time. When it is switched on again, Finder has to forget that it has done so.
  /// If it was on already, nothing is touched: the person may have taken the button out by hand.
  static func dugmeAc(_ ad: String) {
    sira.async {
      let p = Process(), b = Pipe()
      (p.executableURL, p.arguments, p.standardOutput) = (URL(fileURLWithPath: "/usr/bin/pluginkit"), ["-m", "-i", kimlik(ad)], b)
      guard (try? p.run()) != nil else { return }
      let s = String(decoding: b.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
      p.waitUntilExit()
      if s.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("+") { return calistir([["-a", yol(ad)]]) }
      let k = "FXSyncExtensionToolbarItemsAutomaticallyAdded" as CFString, f = Izci.finderKimligi as CFString
      CFPreferencesAppSynchronize(f)
      if let l = CFPreferencesCopyAppValue(k, f) as? [String], l.contains(kimlik(ad)) {
        CFPreferencesSetAppValue(k, l.filter { $0 != kimlik(ad) } as CFArray, f)
        CFPreferencesAppSynchronize(f)
      }
      calistir([["-a", yol(ad)], ["-e", "use", "-i", kimlik(ad)]])
      // Finder lines them up as they come, so each one gets a moment.
      Thread.sleep(forTimeInterval: 1.2)
    }
  }
  static func kapat(_ adlar: [String]) { sira.async { calistir(adlar.map { ["-e", "ignore", "-i", kimlik($0)] }) } }

  /// macOS keeps the list of extensions. pluginkit is its own tool for it.
  private static let sira = DispatchQueue(label: "local.finderusta.ekler")
  /// Only on that queue
  private static func calistir(_ isler: [[String]]) {
    for a in isler {
      let p = Process()
      (p.executableURL, p.arguments) = (URL(fileURLWithPath: "/usr/bin/pluginkit"), a)
      (p.standardOutput, p.standardError) = (FileHandle.nullDevice, FileHandle.nullDevice)
      do {
        try p.run()
        p.waitUntilExit()
        if p.terminationStatus != 0 { gunluk("ek: \(a) \(p.terminationStatus)") }
      } catch { gunluk("ek: \(error.localizedDescription)") }
    }
  }
}
