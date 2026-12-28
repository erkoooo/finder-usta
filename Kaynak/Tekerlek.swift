import AppKit

/// Sistem olaylarına müdahale etmeden yalnızca tekerlek hareketini dinler.
final class Tekerlek {
  var hata: ((String?) -> Void)?
  private var monitor: Any?
  private let queue = DispatchQueue(label: "FinderUsta.Tekerlek", qos: .utility)
  private var generation = 0
  private var direction: Bool?
  private var last = -1.0
  private var pending = false
  private var nextEvent: NSEvent?
  private var opened = false
  private var lastLaunch = -1.0
  var calisiyor: Bool { monitor != nil }

  func basla() {
    guard monitor == nil else { return }
    monitor = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
      self?.handle(event)
    }
  }

  func dur() {
    if let m = monitor { NSEvent.removeMonitor(m) }
    monitor = nil
    generation += 1
    direction = nil
    pending = false
    nextEvent = nil
    opened = false
  }

  private func handle(_ event: NSEvent) {
    guard calisiyor else { return }
    // Hassas tekerlekler de piksel bildirir. İzleme dörtgeni hareketlerini ve ataleti atla.
    guard let up = TekerlekKurali.yon(x: event.scrollingDeltaX, y: event.scrollingDeltaY,
      ters: event.isDirectionInvertedFromDevice,
      hareket: !event.phase.isEmpty || !event.momentumPhase.isEmpty,
      tus: !event.modifierFlags.intersection([.shift,.option,.command,.control]).isEmpty),
      let point = event.cgEvent?.location else {
      if event.scrollingDeltaY != 0 || event.scrollingDeltaX != 0 {
        generation += 1
        nextEvent = nil
        direction = nil
      }
      return
    }
    let now = ProcessInfo.processInfo.systemUptime
    let newGesture = direction != up || now - last > 0.35
    last = now
    direction = up
    guard newGesture else { return }
    generation += 1
    let token = generation
    if pending { nextEvent = event; return }
    guard up || opened else { return }
    pending = true
    let own = opened
    let delay = max(0, lastLaunch + 0.45 - now)
    queue.asyncAfter(deadline: .now() + delay) { [weak self] in
      let desktop = up && Self.desktop(point)
      // Uygulama pencerelerinde Dock sorgusu bile yapma.
      let visible = (!up || desktop) ? Self.overview() : nil
      let allowed = TekerlekKurali.tetikle(yukari: up, bizim: own, gorunur: visible, masaustu: desktop)
      DispatchQueue.main.async {
        guard let self = self else { return }
        self.pending = false
        if let next = self.nextEvent {
          self.nextEvent = nil
          self.direction = nil
          self.handle(next)
          return
        }
        guard self.generation == token, self.calisiyor else { return }
        if visible == false { self.opened = false }
        guard allowed, Izin.erisim, ProcessInfo.processInfo.systemUptime - now < delay + 0.6,
              let pos = CGEvent(source: nil)?.location,
              hypot(point.x - pos.x, point.y - pos.y) < 3 else { return }
        self.lastLaunch = ProcessInfo.processInfo.systemUptime
        let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.exposelauncher")
          ?? URL(fileURLWithPath: "/System/Applications/Mission Control.app")
        self.opened = up
        NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration()) { _, error in
          DispatchQueue.main.async {
            guard self.calisiyor, self.generation == token else { return }
            if let error = error {
              self.opened = false
              self.hata?("Mission Control başlatılamadı. " + error.localizedDescription)
            } else { self.hata?(nil) }
          }
        }
      }
    }
  }

  // Dock AX identifiers are version dependent. Never send a blind second toggle.
  private static func overview() -> Bool? {
    guard let pid = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier else { return nil }
    let dock = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(dock, 0.06)
    let items = Ekranda.cocuklar(dock)
    if items.contains(where: { Ekranda.yazi($0, kAXIdentifierAttribute) == "mc" }) { return true }
    return items.contains(where: { Ekranda.yazi($0, kAXRoleAttribute) == "AXList" }) ? false : nil
  }

  private static func desktop(_ point: CGPoint) -> Bool {
    // noktada yalnızca Finder'a ait en içteki öğeyi ve üst öğelerini verir.
    let path = Ekranda.noktada(point)
    guard let hit = path.first else { return false }
    let roles = path.map { Ekranda.yazi($0, kAXRoleAttribute) }
    let icon = Ekranda.al(hit, kAXURLAttribute) != nil || path.contains {
      ["AXIcon", "AXDesktopIcon"].contains(Ekranda.yazi($0, kAXSubroleAttribute))
    }
    var window = path.contains { Ekranda.yazi($0, kAXIdentifierAttribute) == "FinderWindow" }
    if roles.contains(kAXWindowRole) || roles.last != kAXApplicationRole {
      // Bazı sistemler masaüstünü de AXWindow olarak bildirir.
      // Bu durumda yalnızca masaüstü katmanındaki Finder yüzeyini kabul et.
      guard let finder = FinderGozu.pid,
            let rows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String:Any]]
      else { return false }
      var found = false
      for row in rows {
        guard let rect = row[kCGWindowBounds as String] as? NSDictionary,
              let frame = CGRect(dictionaryRepresentation: rect as CFDictionary),
              frame.contains(point), row[kCGWindowOwnerPID as String] as? Int32 == finder else { continue }
        guard let layer = row[kCGWindowLayer as String] as? Int32 else { return false }
        window = window || layer >= CGWindowLevelForKey(.normalWindow)
        found = true
        break
      }
      guard found else { return false }
    }
    return TekerlekKurali.bos(roller: roles, simge: icon, pencere: window)
  }
}
