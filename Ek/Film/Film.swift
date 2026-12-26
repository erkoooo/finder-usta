import AVFoundation
import Cocoa
import Quartz
import os

private let kayit = Logger(subsystem: "local.finderusta", category: "film")

/// What the space bar shows for films macOS can't open: the film itself, with a bar to stop it and to jump.
@objc(FinderUstaFilm) final class FinderUstaFilm: NSViewController, QLPreviewingController {
  private var o: Oynatici?, saat: Timer?, surukluyor = false
  private let sahne = Sahne()
  private lazy var dugme = NSButton(image: FinderUstaFilm.simge("pause.fill"), target: self, action: #selector(bas))
  private lazy var cizgi = Cizgi(value: 0, minValue: 0, maxValue: 1, target: self, action: #selector(kay))
  private let gecen = FinderUstaFilm.yazi(), toplam = FinderUstaFilm.yazi(), serit = NSVisualEffectView()

  private static func simge(_ s: String) -> NSImage { NSImage(systemSymbolName: s, accessibilityDescription: s == "play.fill" ? "Oynat" : "Durdur")?.withSymbolConfiguration(.init(pointSize: 15, weight: .medium)) ?? NSImage() }
  private static func yazi() -> NSTextField { let y = NSTextField(labelWithString: "0:00"); y.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium); y.textColor = .white; return y }

  override func loadView() {
    view = sahne
    sahne.tikla = { [weak self] in self?.bas() }
    (serit.material, serit.blendingMode, serit.state) = (.hudWindow, .withinWindow, .active)
    serit.appearance = NSAppearance(named: .vibrantDark)
    serit.wantsLayer = true
    serit.layer?.cornerRadius = 12
    serit.layer?.masksToBounds = true
    dugme.isBordered = false
    dugme.contentTintColor = .white
    cizgi.isContinuous = true
    cizgi.birakti = { [weak self] in
      self?.surukluyor = false
      kayit.notice("git \(self?.cizgi.doubleValue ?? -1)")
    }
    cizgi.controlSize = .small
    let y = NSStackView(views: [dugme, gecen, cizgi, toplam])
    y.spacing = 9
    y.edgeInsets = .init(top: 7, left: 13, bottom: 7, right: 13)
    serit.translatesAutoresizingMaskIntoConstraints = false
    y.translatesAutoresizingMaskIntoConstraints = false
    sahne.addSubview(serit)
    serit.addSubview(y)
    let genis = serit.widthAnchor.constraint(equalTo: sahne.widthAnchor, constant: -28)
    genis.priority = .defaultHigh
    NSLayoutConstraint.activate([
      genis, serit.widthAnchor.constraint(lessThanOrEqualToConstant: 560),
      serit.centerXAnchor.constraint(equalTo: sahne.centerXAnchor), serit.bottomAnchor.constraint(equalTo: sahne.bottomAnchor, constant: -12),
      dugme.widthAnchor.constraint(equalToConstant: 20),
      y.leadingAnchor.constraint(equalTo: serit.leadingAnchor), y.trailingAnchor.constraint(equalTo: serit.trailingAnchor),
      y.topAnchor.constraint(equalTo: serit.topAnchor), y.bottomAnchor.constraint(equalTo: serit.bottomAnchor)])
    sahne.serit = serit
  }

  func preparePreviewOfFile(at u: URL, completionHandler bitti: @escaping (Error?) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
      let t = Date(), acilan = Oynatici(u)
      DispatchQueue.main.async {
        guard let o = acilan else {
          kayit.notice("açılmadı: \(u.lastPathComponent, privacy: .public)")
          return bitti(CocoaError(.fileReadCorruptFile))
        }
        self.birak()
        self.o = o
        self.kur(o, u.lastPathComponent, t, bitti)
      }
    }
  }

  private func kur(_ o: Oynatici, _ ad: String, _ t: Date, _ bitti: @escaping (Error?) -> Void) {
    let once = view.bounds.size, b = o.boyut, e = NSScreen.main?.visibleFrame.size ?? CGSize(width: 1400, height: 800)
    let k = min(max(1, 520 / b.width), e.width * 0.8 / b.width, e.height * 0.8 / b.height)
    preferredContentSize = CGSize(width: (b.width * k).rounded(), height: (b.height * k).rounded())
    sahne.koy(o.katman, boyut: b, don: Int(o.bilgi.don))
    o.degisti = { [weak self, weak o] d in
      self?.dugme.image = FinderUstaFilm.simge(d == .oynuyor ? "pause.fill" : "play.fill")
      self?.sahne.oynuyor = d == .oynuyor
      kayit.notice("durum \(String(describing: d), privacy: .public) \(o?.simdi ?? -1)")
    }
    cizgi.maxValue = max(o.sure, 0.1)
    cizgi.isHidden = o.sure <= 0
    toplam.stringValue = o.sure > 0 ? FinderUstaFilm.sure(o.sure) : ""
    dugme.image = FinderUstaFilm.simge("play.fill")
    // Beside the files, in a column or in the gallery, it waits, as Finder's own films do. There it has its size already.
    let oyna = once.width == 0
    o.basla(oyna: oyna) { [weak self] in
      let kodek = withUnsafeBytes(of: o.bilgi.kodek) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
      let ms = Int(Date().timeIntervalSince(t) * 1000), pencere = self?.view.window.map { "\($0.className) \($0.frame.size)" } ?? "yok"
      kayit.notice("hazır \(ad, privacy: .public) \(kodek, privacy: .public) \(o.sure) sn, \(ms) ms, önce \(once.width)x\(once.height), pencere \(pencere, privacy: .public), oyna \(oyna)")
      bitti(nil)
    }
    saat = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.bak() }
  }

  private static func sure(_ s: Double) -> String {
    let n = Int(s.rounded(.down))
    return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60)
  }

  private func bak() {
    guard let o = o, !surukluyor else { return }
    cizgi.doubleValue = o.simdi
    gecen.stringValue = FinderUstaFilm.sure(o.simdi)
  }

  @objc private func bas() { o?.oyna(!sahne.oynuyor) }

  @objc private func kay() {
    let yer = cizgi.doubleValue
    surukluyor = cizgi.basili
    gecen.stringValue = FinderUstaFilm.sure(yer)
    o?.git(yer)
  }

  private func birak() {
    saat?.invalidate()
    guard let o = o else { return }
    kayit.notice("kapandı \(o.simdi)")
    o.kapat()
    self.o = nil
  }

  override func viewDidDisappear() { super.viewDidDisappear(); birak() }
  deinit { o?.kapat(); saat?.invalidate() }
}

/// A slider that says when it is let go. Its own action doesn't come for that.
private final class Cizgi: NSSlider {
  var birakti: (() -> Void)?
  private(set) var basili = false
  override func mouseDown(with e: NSEvent) {
    basili = true
    super.mouseDown(with: e)
    basili = false
    birakti?()
  }
}

/// The black stage with the film. A click stops it or lets it go on. The bar goes away while the film runs and the mouse rests.
private final class Sahne: NSView {
  var tikla: (() -> Void)?, serit: NSView?
  var oynuyor = false { didSet { uyan() } }
  private var film: CALayer?, boyut = CGSize.zero, don = 0, uyku: DispatchWorkItem?

  override init(frame: NSRect) { super.init(frame: frame); wantsLayer = true; layer?.backgroundColor = .black }
  required init?(coder: NSCoder) { nil }

  func koy(_ k: CALayer, boyut: CGSize, don: Int) {
    film?.removeFromSuperlayer()
    (film, self.boyut, self.don) = (k, boyut, don)
    layer?.insertSublayer(k, at: 0)
    needsLayout = true
  }

  override func layout() {
    super.layout()
    guard let k = film, boyut.width > 0, boyut.height > 0 else { return }
    let o = min(bounds.width / boyut.width, bounds.height / boyut.height), b = CGSize(width: boyut.width * o, height: boyut.height * o)
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    k.setAffineTransform(.identity)
    k.bounds = CGRect(origin: .zero, size: don % 180 == 0 ? b : CGSize(width: b.height, height: b.width))
    k.position = CGPoint(x: bounds.midX, y: bounds.midY)
    k.setAffineTransform(CGAffineTransform(rotationAngle: -CGFloat(don) * .pi / 180))
    CATransaction.commit()
  }

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    trackingAreas.forEach(removeTrackingArea)
    addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
  }

  private func uyan() {
    uyku?.cancel()
    serit?.animator().alphaValue = 1
    guard oynuyor else { return }
    let i = DispatchWorkItem { [weak self] in
      NSAnimationContext.runAnimationGroup { g in g.duration = 0.4; self?.serit?.animator().alphaValue = 0 }
    }
    uyku = i
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: i)
  }

  override func mouseMoved(with e: NSEvent) { uyan() }
  override func mouseEntered(with e: NSEvent) { uyan() }
  override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
  override func mouseDown(with e: NSEvent) { tikla?() }
}
