import AppKit
import SwiftUI

final class Uygulama: NSObject, NSApplicationDelegate, NSPopoverDelegate {
  private let durum = Durum()
  private let panel = NSPopover()
  private var simge: NSStatusItem?

  func applicationDidFinishLaunching(_ n: Notification) {
    let oge = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    simge = oge
    if let b = oge.button {
      b.image = NSImage(systemSymbolName: "folder.fill", accessibilityDescription: "Finder Usta")
      b.toolTip = "Finder Usta"
      b.target = self
      b.action = #selector(degistir)
    }
    panel.behavior = .transient
    panel.delegate = self
    durum.acilis()
    durum.bak()
  }

  @objc private func degistir() {
    if panel.isShown { panel.performClose(nil) } else { goster() }
  }

  private func goster() {
    guard let b = simge?.button, !panel.isShown else { return }
    let yukseklik = b.window?.screen?.visibleFrame.height ?? 800
    let ic = NSHostingController(rootView: AnaPencere(d: durum, yukseklik: yukseklik))
    if #available(macOS 13.0, *) { ic.sizingOptions = [.preferredContentSize] }
    panel.contentViewController = ic
    panel.contentSize = ic.view.fittingSize
    NSApp.activate(ignoringOtherApps: true)
    panel.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
    durum.bak()
    durum.bekle(!durum.izinTamam)
  }

  func popoverDidClose(_ notification: Notification) {
    durum.bekle(false)
    durum.izci.defter.kaydet()
  }

  func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
    goster()
    return false
  }

  func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
  func applicationWillTerminate(_ n: Notification) {
    durum.izci.ayarla([])
    durum.izci.defter.kaydet()
  }
}

let uygulama = NSApplication.shared, temsilci = Uygulama()
uygulama.delegate = temsilci
uygulama.setActivationPolicy(.accessory)
uygulama.run()
