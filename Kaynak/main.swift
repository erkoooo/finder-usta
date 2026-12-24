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
    return Date().timeIntervalSince(f) < 25
  }

  /// Opened again from the Applications folder
  func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { goster(); return false }
  func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
  func applicationWillTerminate(_ n: Notification) { durum.izci.defter.kaydet() }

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
      p.center()
      pencere = p
    }
    durum.bak()
    durum.bekle(true)
    NSApp.activate(ignoringOtherApps: true)
    pencere?.makeKeyAndOrderFront(nil)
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
