import Foundation

/// The small programs inside this app that Finder starts itself: for its menu, for the pictures and for the preview.
enum Ekler {
  static let menu = ["FinderUstaMenu"], video = ["FinderUstaResim", "FinderUstaFilm"]
  static func kimlik(_ ad: String) -> String { "local.finderusta.app." + ad.dropFirst("FinderUsta".count).lowercased() }

  static func ac(_ adlar: [String]) {
    calistir(adlar.flatMap { ad -> [[String]] in
      let yol = Bundle.main.bundleURL.appendingPathComponent("Contents/PlugIns/\(ad).appex").path
      return [["-a", yol], ["-e", "use", "-i", kimlik(ad)]]
    })
  }
  static func kapat(_ adlar: [String]) { calistir(adlar.map { ["-e", "ignore", "-i", kimlik($0)] }) }

  /// macOS keeps the list of extensions. pluginkit is its own tool for it.
  private static let sira = DispatchQueue(label: "local.finderusta.ekler")
  private static func calistir(_ isler: [[String]]) {
    sira.async {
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
}
