import AppKit
import SwiftUI

final class Uygulama: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private let durum = Durum()
  private var pencere: NSWindow?

  func applicationDidFinishLaunching(_ n: Notification) {
    let menu = NSMenu(), uyg = NSMenuItem(), alt = NSMenu()
    // Closing is all a person can do by mistake. The main switch ends the app.
    alt.addItem(withTitle: "Pencereyi Kapat", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    alt.addItem(withTitle: "Pencereyi Kapat", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "q")
    uyg.submenu = alt
    menu.addItem(uyg)
    NSApp.mainMenu = menu
    let kendiliginden = acilistaMi()
    durum.cubuk.tiklandi = { [weak self] in self?.goster() }
    durum.acilis()
    durum.bak { [weak self] in
      guard let self = self else { return }
      if !(kendiliginden && self.durum.etkin && self.durum.izinTamam) { self.goster() }
    }
  }

  /// Started by macOS at login and not by a person?
  private func acilistaMi() -> Bool {
    let kod = { (s: String) -> UInt32 in s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
    if NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(forKeyword: kod("prdt"))?.enumCodeValue == kod("lgit") { return true }
    guard let f = NSRunningApplication.runningApplications(withBundleIdentifier: Izci.finderKimligi).first?.launchDate else { return false }
    // Not when this app itself has just started Finder anew
    return Date().timeIntervalSince(f) < 25 && abs(UserDefaults.standard.double(forKey: "finderAcildi") - f.timeIntervalSince1970) > 10
  }

  /// Opened again from the Applications folder
  func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { goster(); return false }
  func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
  func applicationWillTerminate(_ n: Notification) { durum.izci.ayarla([]); durum.izci.defter.kaydet() }

  private func goster() {
    if pencere == nil {
      let p = NSWindow(contentRect: .init(x: 0, y: 0, width: 540, height: 700), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
      p.title = "Finder Usta"
      p.titleVisibility = .hidden
      p.titlebarAppearsTransparent = true
      p.isMovableByWindowBackground = true
      p.isOpaque = false
      p.backgroundColor = .clear
      p.appearance = NSAppearance(named: .aqua)
      p.isReleasedWhenClosed = false
      p.delegate = self
      let ic = NSHostingController(rootView: AnaPencere(d: durum))
      ic.sizingOptions = [.preferredContentSize]
      p.contentViewController = ic
      p.setContentSize(ic.view.fittingSize)
      ortala(p)
      pencere = p
    }
    durum.bak()
    durum.bekle(true)
    NSApp.activate(ignoringOtherApps: true)
    pencere?.makeKeyAndOrderFront(nil)
  }

  /// In the middle, and never with the title above the screen.
  private func ortala(_ p: NSWindow) {
    guard let e = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame else { p.center(); return }
    let b = p.frame.size, alt = e.midY - b.height / 2 + max(0, e.height - b.height) * 0.08
    p.setFrameOrigin(.init(x: e.midX - b.width / 2, y: min(alt, e.maxY - b.height)))
  }

  func windowWillClose(_ n: Notification) {
    durum.bekle(false)
    durum.izci.defter.kaydet()
    if !durum.etkin { DispatchQueue.main.async { NSApp.terminate(nil) } }
  }
}

let uygulama = NSApplication.shared, temsilci = Uygulama()
uygulama.delegate = temsilci
uygulama.setActivationPolicy(.accessory)
uygulama.run()
