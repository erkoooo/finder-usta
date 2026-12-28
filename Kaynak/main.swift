import AppKit
import SwiftUI

final class Uygulama: NSObject, NSApplicationDelegate, NSPopoverDelegate {
  private let durum = Durum()
  private let panel = NSPopover()
  private var simge: NSStatusItem?

  private var bildirim: NSPanel?

  private func durumGoster() {
    guard let ekran = simge?.button?.window?.screen ?? NSScreen.main else { return }
    bildirim?.orderOut(nil)
    let acik = durum.etkinSimdi
    let mesaj = durum.duraklatildi ? "Finder Usta duraklatıldı" :
      (acik ? "Finder Usta çalışıyor" : "Finder Usta devre dışı")
    let icerik = HStack(spacing: 9) {
      Circle().fill(acik ? Color.green : Color.gray).frame(width: 10, height: 10)
      Text(mesaj).font(.headline)
    }
    .padding(.horizontal, 18).padding(.vertical, 12)
    .background(.regularMaterial, in: Capsule())
    .fixedSize()
    let gorunum = NSHostingView(rootView: icerik)
    let boyut = gorunum.fittingSize
    let alan = ekran.visibleFrame
    let cerceve = NSRect(x: alan.midX - boyut.width / 2, y: alan.maxY - boyut.height - 16,
                          width: boyut.width, height: boyut.height)
    let pencere = NSPanel(contentRect: cerceve, styleMask: [.borderless, .nonactivatingPanel],
                          backing: .buffered, defer: false)
    pencere.isOpaque = false
    pencere.backgroundColor = .clear
    pencere.ignoresMouseEvents = true
    pencere.hidesOnDeactivate = false
    pencere.level = .floating
    pencere.contentView = gorunum
    bildirim = pencere
    pencere.orderFrontRegardless()
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self, weak pencere] in
      guard let self = self, let pencere = pencere, self.bildirim === pencere else { return }
      pencere.orderOut(nil)
      self.bildirim = nil
    }
  }

  func applicationDidFinishLaunching(_ n: Notification) {
    let oge = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    simge = oge
    if let b = oge.button {
      let baret = NSImage(named: "BaretTemplate")
      baret?.isTemplate = true
      baret?.accessibilityDescription = "Finder Usta"
      b.image = baret
      b.title = baret == nil ? "FU" : ""
      b.toolTip = "Finder Usta"
      b.target = self
      b.action = #selector(degistir)
    }
    panel.behavior = .transient
    panel.delegate = self
    durumGoster()
    // Finder otomasyon izninin yanıtını beklemeden kayıtlı seçimi uygula.
    durum.tekerlekAyarla()
    durum.acilis()
    durum.bak()
  }

  @objc private func degistir() {
    bildirim?.orderOut(nil)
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
    durumGoster()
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
