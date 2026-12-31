import AppKit
import ImageIO

/// ⌘V in a folder makes a file out of a copied picture or text. Copied files are left to Finder, as ever.
final class Yapistir {
  private static let metin = """
  on yer()
    with timeout of 3 seconds
      tell application id "com.apple.finder" to return POSIX path of (insertion location as alias)
    end timeout
  end yer

  on sec(y)
    with timeout of 5 seconds
      tell application id "com.apple.finder" to select ((POSIX file y) as alias)
    end timeout
  end sec
  """
  /// What a picture can be in the clipboard, the untouched kinds first
  private static let turler = ["public.jpeg", "public.heic", "com.compuserve.gif", "org.webmproject.webp", "public.avif", "public.png", "public.tiff"]
  private let betik = Betik(Yapistir.metin), kuyruk = DispatchQueue(label: "local.finderusta.yapistir", qos: .userInitiated)
  private lazy var tus = Kisayol("v", .maskCommand, benim: { Yapistir.varMi(.general) }) { [weak self] in self?.yap() }
  var calisiyor: Bool { tus.calisiyor }
  func basla() {
    tus.basla()
    // The first look at the clipboard and the first script take a while. Better now than at the first ⌘V.
    DispatchQueue.global(qos: .utility).async { _ = Yapistir.varMi(.general) }
    DispatchQueue.main.async { [weak self] in _ = self?.betik.cagir("yer", []) }
  }
  func dur() { tus.dur() }

  private static func resimMi(_ p: NSPasteboard) -> Bool {
    guard p.availableType(from: turler.map { .init($0) }) != nil else { return false }
    // Tables and texts bring a picture of themselves along. There the text counts.
    guard let s = p.string(forType: .string), !s.isEmpty else { return true }
    return PanoKurali.sadeceAdres(s)
  }
  /// Looks only at the kinds, not at what is in it: macOS may ask the person for that, and a key can't wait for the answer.
  private static func varMi(_ p: NSPasteboard) -> Bool {
    let t = Set((p.types ?? []).map { $0.rawValue })
    if !t.isDisjoint(with: ["public.file-url", "NSFilenamesPboardType", "com.apple.finder.node"]) { return false }
    return !t.isDisjoint(with: turler) || t.contains("public.utf8-plain-text")
  }

  private func yap() {
    let p = NSPasteboard.general
    iz("yapıştır: \(p.types?.count ?? 0) tür")
    guard Yapistir.varMi(p), let y = betik.cagir("yer", [])?.stringValue, access(y, W_OK) == 0 else { return NSSound.beep() }
    let klasor = URL(fileURLWithPath: y, isDirectory: true)
    guard Yapistir.resimMi(p) else {
      guard let s = p.string(forType: .string), s.contains(where: { !$0.isWhitespace }) else { return NSSound.beep() }
      kuyruk.async { self.yaz(Data(s.utf8), PanoKurali.ad(s) ?? "Metin", "txt", klasor) }
      return
    }
    // The clipboard is read now, before something else is copied.
    let ham = Yapistir.turler.lazy.compactMap { t in p.data(forType: .init(t)).map { (t, $0) } }.first
    let html = p.string(forType: .html), kaynak = p.string(forType: .init("org.chromium.source-url")), arsiv = p.data(forType: .init("com.apple.webarchive"))
    guard let ham = ham else { return NSSound.beep() }
    kuyruk.async {
      let en = Yapistir.boyut(ham.1)
      let bitir = { (d: Data?) in
        // The original, as long as it is a picture and not smaller than the one that was copied
        if let d = d, let b = Yapistir.boyut(d), b.w >= (en?.w ?? 0), b.h >= (en?.h ?? 0), let u = Yapistir.uzanti(d) { iz("yapıştır: aslı \(u) \(b)"); return self.yaz(d, "Resim", u, klasor) }
        if ham.0 != "public.tiff", let u = Yapistir.uzanti(ham.1) { iz("yapıştır: pano \(u)"); return self.yaz(ham.1, "Resim", u, klasor) }
        guard let g = NSBitmapImageRep(data: ham.1)?.representation(using: .png, properties: [:]) else { return DispatchQueue.main.async { NSSound.beep() } }
        iz("yapıştır: png")
        self.yaz(g, "Resim", "png", klasor)
      }
      if let a = arsiv, let d = Yapistir.arsivden(a) { return bitir(d) }
      guard let u = html.flatMap(PanoKurali.adres) else { return bitir(nil) }
      if u.scheme?.lowercased() == "data" { return bitir(try? Data(contentsOf: u)) }
      var i = URLRequest(url: u, timeoutInterval: 20)
      i.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
      i.setValue("image/avif,image/webp,image/*,*/*;q=0.8", forHTTPHeaderField: "Accept")
      if let k = kaynak, k.hasPrefix("http") { i.setValue(k, forHTTPHeaderField: "Referer") }
      URLSession.shared.dataTask(with: i) { d, c, h in
        if let h = h { iz("yapıştır: \(h.localizedDescription)") }
        self.kuyruk.async { bitir((c as? HTTPURLResponse)?.statusCode == 200 ? d : nil) }
      }.resume()
    }
  }

  private static func kaynak(_ d: Data) -> CGImageSource? { CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceGetStatus($0) == .statusComplete ? $0 : nil } }
  private static func boyut(_ d: Data) -> (w: Int, h: Int)? {
    guard let s = kaynak(d), let o = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any], var w = o[kCGImagePropertyPixelWidth] as? Int, var h = o[kCGImagePropertyPixelHeight] as? Int else { return nil }
    // Turned pictures lie on their side in the file.
    if let y = o[kCGImagePropertyOrientation] as? Int, y > 4 { swap(&w, &h) }
    return (w, h)
  }
  private static func uzanti(_ d: Data) -> String? { kaynak(d).flatMap { CGImageSourceGetType($0) as String? }.flatMap(PanoKurali.uzanti) }

  /// Safari brings the original along itself.
  private static func arsivden(_ d: Data) -> Data? {
    guard let k = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any] else { return nil }
    let hepsi = [k["WebMainResource"] as? [String: Any]].compactMap { $0 } + (k["WebSubresources"] as? [[String: Any]] ?? [])
    let r = hepsi.filter { ($0["WebResourceMIMEType"] as? String)?.hasPrefix("image/") == true }.compactMap { $0["WebResourceData"] as? Data }
    return r.count == 1 ? r[0] : nil
  }

  /// Never over another file: the name is taken only if it is free. The picture comes there whole or not at all.
  private func yaz(_ d: Data, _ ad: String, _ uzanti: String, _ klasor: URL) {
    let gecici = klasor.appendingPathComponent(".finderusta-\(UUID().uuidString)")
    do {
      try d.write(to: gecici)
      var n = 1
      while true {
        let u = klasor.appendingPathComponent((n == 1 ? ad : "\(ad) \(n)") + "." + uzanti)
        do { try Birlesme.adDegistir(Yol(gecici), Yol(u)) } catch let h as POSIXError where h.code == .EEXIST { n += 1; continue }
        iz("yapıştırıldı \(u.path)")
        return DispatchQueue.main.async { self.adVer(u.path, 0) }
      }
    } catch {
      try? FileManager.default.removeItem(at: gecici)
      gunluk("yapıştır: \(error.localizedDescription)")
      DispatchQueue.main.async { NSSound.beep() }
    }
  }

  /// Finder needs a moment until it knows the new file. Then it is selected, and its name can be written over.
  private func adVer(_ y: String, _ deneme: Int) {
    guard Ekranda.finderOnde, !Ekranda.yaziyor else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + (deneme == 0 ? 0.15 : 0.3)) { [self] in
      guard betik.cagir("sec", [.init(string: y)]) != nil else { if deneme < 6 { adVer(y, deneme + 1) }; return }
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
        if Ekranda.finderOnde, !Ekranda.yaziyor { Kisayol.bas(36, []) }
      }
    }
  }
}
