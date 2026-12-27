import AppKit

/// The folder with the helmet in the menu bar. A click opens the window.
final class Cubuk: NSObject {
  var tiklandi: (() -> Void)?
  private var oge: NSStatusItem?

  func goster(_ evet: Bool) {
    guard evet != (oge != nil) else { return }
    if let o = oge { NSStatusBar.system.removeStatusItem(o); oge = nil; return }
    let o = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength), r = NSImage(named: "Cubuk")
    r?.size = NSSize(width: 18.3, height: 18)
    // In its own colours, not as a black or white shape
    r?.isTemplate = false
    r?.accessibilityDescription = "Finder Usta"
    o.button?.image = r
    o.button?.toolTip = "Finder Usta"
    (o.button?.target, o.button?.action) = (self, #selector(tikla))
    oge = o
  }

  @objc private func tikla() { tiklandi?() }
}
