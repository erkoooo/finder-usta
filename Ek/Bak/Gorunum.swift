import Cocoa

/// The frame both previews share: a small line on top, and below it what can be scrolled.
enum BakisGorunumu {
  static func boy(_ n: Int64) -> String { ByteCountFormatter.string(fromByteCount: n, countStyle: .file) }

  static func kur(_ baslik: NSTextField, _ ic: NSView) -> NSView {
    let v = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 420)), k = NSScrollView(), c = NSBox()
    (k.documentView, k.hasVerticalScroller, k.drawsBackground, k.autohidesScrollers, k.borderType) = (ic, true, false, true, .noBorder)
    (baslik.font, baslik.textColor, baslik.alignment, baslik.lineBreakMode) = (.systemFont(ofSize: 12, weight: .medium), .secondaryLabelColor, .center, .byTruncatingMiddle)
    c.boxType = .separator
    for x in [baslik, c, k] { x.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(x) }
    baslik.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    NSLayoutConstraint.activate([
      baslik.topAnchor.constraint(equalTo: v.topAnchor, constant: 8), baslik.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 14), baslik.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -14),
      c.topAnchor.constraint(equalTo: baslik.bottomAnchor, constant: 8), c.leadingAnchor.constraint(equalTo: v.leadingAnchor), c.trailingAnchor.constraint(equalTo: v.trailingAnchor), c.heightAnchor.constraint(equalToConstant: 1),
      k.topAnchor.constraint(equalTo: c.bottomAnchor), k.leadingAnchor.constraint(equalTo: v.leadingAnchor), k.trailingAnchor.constraint(equalTo: v.trailingAnchor), k.bottomAnchor.constraint(equalTo: v.bottomAnchor)])
    return v
  }
}
