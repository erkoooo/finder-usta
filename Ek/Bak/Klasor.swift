import AVFoundation
import Cocoa
import Quartz
import UniformTypeIdentifiers
import os

private let kayit = Logger(subsystem: "local.finderusta", category: "klasor")

/// What the space bar shows for a folder: the pictures and films in it, small, and then the rest.
@objc(FinderUstaKlasor) final class FinderUstaKlasor: NSViewController, QLPreviewingController, NSCollectionViewDataSource {
  struct Oge { let u: URL, tur: Tur }
  enum Tur { case resim, film, klasor, baska }
  private let izgara = Izgara(), baslik = NSTextField(labelWithString: "")
  private var ogeler = [Oge](), kapandi = false
  static let kare = NSSize(width: 148, height: 132)

  override func loadView() {
    let d = NSCollectionViewFlowLayout()
    (d.itemSize, d.minimumInteritemSpacing, d.minimumLineSpacing, d.sectionInset) = (FinderUstaKlasor.kare, 8, 10, .init(top: 14, left: 14, bottom: 14, right: 14))
    (izgara.collectionViewLayout, izgara.dataSource, izgara.backgroundColors, izgara.isSelectable) = (d, self, [.clear], false)
    izgara.register(Hucre.self, forItemWithIdentifier: Hucre.kimlik)
    view = BakisGorunumu.kur(baslik, izgara)
  }

  func preparePreviewOfFile(at u: URL, completionHandler bitti: @escaping (Error?) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
      guard let ilk = FinderUstaKlasor.oku(u) else { return DispatchQueue.main.async { bitti(CocoaError(.fileReadNoPermission)) } }
      var l = ilk
      let r = { (t: Tur) in l.filter { $0.tur == t }.count }
      var parca = [(r(.resim), "resim"), (r(.film), "video"), (r(.klasor), "klasör"), (r(.baska), "başka dosya")].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }
      if parca.isEmpty { parca = ["Klasör boş"] }
      // Nothing to be seen in the folder itself: then what lies in the folders below comes first.
      if r(.resim) + r(.film) == 0, r(.klasor) > 0 {
        let alt = FinderUstaKlasor.altlardan(u)
        if !alt.isEmpty { parca.append("alt klasörlerde \(alt.count)\(alt.count == FinderUstaKlasor.enCok ? "+" : "") resim ve video"); l = alt + l }
      }
      kayit.notice("\(u.lastPathComponent, privacy: .public): \(parca.joined(separator: ", "), privacy: .public)")
      let yazi = parca.joined(separator: "  ·  ")
      DispatchQueue.main.async {
        self.ogeler = l
        self.baslik.stringValue = yazi
        self.izgara.reloadData()
        let satir = CGFloat(min(3, max(1, (l.count + 3) / 4)))
        self.preferredContentSize = CGSize(width: 664, height: max(220, satir * (FinderUstaKlasor.kare.height + 10) + 58))
        bitti(nil)
      }
      // How big all of it is, takes longer. The picture doesn't wait for it.
      var t = Int64(0), sayac = 0
      for case let x as URL in FileManager.default.enumerator(at: u, includingPropertiesForKeys: [.fileSizeKey]) ?? .init() {
        t += Int64((try? x.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        sayac += 1
        if sayac % 500 == 0, DispatchQueue.main.sync(execute: { self.kapandi }) { return }
      }
      if t > 0 { DispatchQueue.main.async { self.baslik.stringValue = yazi + "  ·  " + BakisGorunumu.boy(t) } }
    }
  }
  override func viewDidDisappear() { super.viewDidDisappear(); kapandi = true; Hucre.sira.cancelAllOperations() }

  static let enCok = 600
  private static let filmler: Set<String> = ["mkv", "webm", "flv", "avi", "wmv", "mpg", "mpeg", "vob", "mts", "m2ts", "3gp", "ogv", "divx", "asf"]
  private static func turu(_ u: URL) -> Tur {
    guard let d = try? u.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .contentTypeKey]) else { return .baska }
    if d.isDirectory == true { return d.isPackage == true ? .baska : .klasor }
    if filmler.contains(u.pathExtension.lowercased()) || d.contentType?.conforms(to: .movie) == true { return .film }
    return d.contentType?.conforms(to: .image) == true ? .resim : .baska
  }

  private static func oku(_ u: URL) -> [Oge]? {
    guard let l = try? FileManager.default.contentsOfDirectory(at: u, includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey, .contentTypeKey], options: [.skipsHiddenFiles]) else { return nil }
    let sira = { (t: Tur) -> Int in t == .resim || t == .film ? 0 : t == .klasor ? 1 : 2 }
    return l.map { Oge(u: $0, tur: turu($0)) }.sorted { sira($0.tur) != sira($1.tur) ? sira($0.tur) < sira($1.tur) : $0.u.lastPathComponent.localizedStandardCompare($1.u.lastPathComponent) == .orderedAscending }
  }
  private static func altlardan(_ u: URL) -> [Oge] {
    var r = [Oge](), bakilan = 0
    for case let x as URL in FileManager.default.enumerator(at: u, includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey, .contentTypeKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) ?? .init() {
      bakilan += 1
      if r.count == enCok || bakilan > 20_000 { break }
      let t = turu(x)
      if t == .resim || t == .film { r.append(Oge(u: x, tur: t)) }
    }
    return r
  }

  func collectionView(_ v: NSCollectionView, numberOfItemsInSection s: Int) -> Int { ogeler.count }
  func collectionView(_ v: NSCollectionView, itemForRepresentedObjectAt i: IndexPath) -> NSCollectionViewItem {
    let h = v.makeItem(withIdentifier: Hucre.kimlik, for: i)
    if let h = h as? Hucre { h.goster(ogeler[i.item]) }
    return h
  }
}

/// The keys belong to Quick Look: with the space bar it closes, with the arrows the next file comes.
private final class Izgara: NSCollectionView { override var acceptsFirstResponder: Bool { false } }

private final class Hucre: NSCollectionViewItem {
  static let kimlik = NSUserInterfaceItemIdentifier("hucre")
  /// Only what is on the screen is made, a few at a time.
  static let sira: OperationQueue = { let s = OperationQueue(); s.maxConcurrentOperationCount = 4; s.qualityOfService = .userInitiated; return s }()
  private static let eldeki: NSCache<NSURL, Bitmis> = { let c = NSCache<NSURL, Bitmis>(); c.countLimit = 800; return c }()
  final class Bitmis { let r: CGImage, sure: Double; init(_ r: CGImage, _ sure: Double) { (self.r, self.sure) = (r, sure) } }

  private let resim = NSImageView(), ad = NSTextField(labelWithString: ""), sure = NSTextField(labelWithString: ""), serit = NSView()
  private var is_: BlockOperation?, benim: URL?

  override func loadView() {
    view = NSView()
    resim.imageScaling = .scaleProportionallyUpOrDown
    resim.wantsLayer = true
    (ad.font, ad.alignment, ad.lineBreakMode, ad.maximumNumberOfLines) = (.systemFont(ofSize: 11), .center, .byTruncatingMiddle, 1)
    (sure.font, sure.textColor) = (.monospacedDigitSystemFont(ofSize: 10, weight: .semibold), .white)
    serit.wantsLayer = true
    serit.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.65).cgColor
    serit.layer?.cornerRadius = 4
    for x in [resim, ad, serit] { x.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(x) }
    sure.translatesAutoresizingMaskIntoConstraints = false
    serit.addSubview(sure)
    resim.setContentHuggingPriority(.init(1), for: .horizontal)
    resim.setContentCompressionResistancePriority(.init(1), for: .horizontal)
    resim.setContentCompressionResistancePriority(.init(1), for: .vertical)
    NSLayoutConstraint.activate([
      resim.topAnchor.constraint(equalTo: view.topAnchor), resim.leadingAnchor.constraint(equalTo: view.leadingAnchor), resim.trailingAnchor.constraint(equalTo: view.trailingAnchor), resim.heightAnchor.constraint(equalToConstant: 110),
      ad.topAnchor.constraint(equalTo: resim.bottomAnchor, constant: 5), ad.leadingAnchor.constraint(equalTo: view.leadingAnchor), ad.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      serit.trailingAnchor.constraint(equalTo: resim.trailingAnchor, constant: -5), serit.bottomAnchor.constraint(equalTo: resim.bottomAnchor, constant: -5),
      sure.leadingAnchor.constraint(equalTo: serit.leadingAnchor, constant: 4), sure.trailingAnchor.constraint(equalTo: serit.trailingAnchor, constant: -4), sure.topAnchor.constraint(equalTo: serit.topAnchor, constant: 1), sure.bottomAnchor.constraint(equalTo: serit.bottomAnchor, constant: -1)])
  }

  override func prepareForReuse() { super.prepareForReuse(); is_?.cancel(); resim.image = nil }

  func goster(_ o: FinderUstaKlasor.Oge) {
    (benim, ad.stringValue, view.toolTip, serit.isHidden) = (o.u, o.u.lastPathComponent, o.u.lastPathComponent, true)
    if let b = Hucre.eldeki.object(forKey: o.u as NSURL) { return koy(b) }
    let s = NSWorkspace.shared.icon(forFile: o.u.path)
    s.size = NSSize(width: 72, height: 72)
    (resim.image, resim.imageScaling) = (s, .scaleProportionallyDown)
    guard o.tur == .resim || o.tur == .film else { return }
    let b = BlockOperation()
    b.addExecutionBlock { [weak self, weak b] in
      guard b?.isCancelled == false, let r = o.tur == .film ? Hucre.film(o.u) : Hucre.resmi(o.u) else { return }
      Hucre.eldeki.setObject(r, forKey: o.u as NSURL)
      DispatchQueue.main.async { if self?.benim == o.u { self?.koy(r) } }
    }
    is_ = b
    Hucre.sira.addOperation(b)
  }

  private func koy(_ b: Bitmis) {
    (resim.image, resim.imageScaling) = (NSImage(cgImage: b.r, size: NSSize(width: b.r.width / 2, height: b.r.height / 2)), .scaleProportionallyUpOrDown)
    serit.isHidden = b.sure <= 0
    let n = Int(b.sure.rounded())
    sure.stringValue = n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60)
  }

  private static func resmi(_ u: URL) -> Bitmis? {
    guard let s = CGImageSourceCreateWithURL(u as CFURL, nil) else { return nil }
    let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 320, kCGImageSourceShouldCacheImmediately: true]
    return CGImageSourceCreateThumbnailAtIndex(s, 0, o as CFDictionary).map { Bitmis($0, 0) }
  }

  private static func film(_ u: URL) -> Bitmis? {
    let a = AVURLAsset(url: u), t = a.duration.seconds, g = AVAssetImageGenerator(asset: a)
    (g.appliesPreferredTrackTransform, g.maximumSize) = (true, CGSize(width: 320, height: 320))
    // Not the very first picture: it is often black.
    if t.isFinite, t > 0, let r = try? g.copyCGImage(at: CMTime(seconds: min(t * 0.1, 10), preferredTimescale: 600), actualTime: nil) { return Bitmis(r, t) }
    // What macOS can't open, the engine of this app can.
    var en: Int32 = 0, boy: Int32 = 0, b = FilmBilgi()
    guard let p = film_resim(u.path, 320, &en, &boy), en > 0, boy > 0 else { return nil }
    let veri = Data(bytesNoCopy: p, count: Int(en) * Int(boy) * 4, deallocator: .free), bicim = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
    guard let s = CGDataProvider(data: veri as CFData), let renk = CGColorSpace(name: CGColorSpace.sRGB), let r = CGImage(width: Int(en), height: Int(boy), bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Int(en) * 4, space: renk, bitmapInfo: bicim, provider: s, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
    if let f = film_ac(u.path, 0, 0, &b) { film_kapat(f) }
    return Bitmis(r, b.sure)
  }
}
