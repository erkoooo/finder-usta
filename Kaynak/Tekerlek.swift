import AppKit
import IOKit

/// Sistem olaylarına müdahale etmeden yalnızca tekerlek hareketini dinler.
final class Tekerlek {
  var hata: ((String?) -> Void)?
  // NSEvent izleyicisi Mission Control açıkken hiç olay almıyor (macOS 26'da ölçüldü), bu yüzden aşağı çevirmek işe yaramıyordu. Musluk alıyor.
  private var musluk: CFMachPort?, kaynak: CFRunLoopSource?
  private let queue = DispatchQueue(label: "FinderUsta.Tekerlek", qos: .utility)
  private var generation = 0
  private var direction: Bool?
  private var last = -1.0
  private var pending = false
  private var nextEvent: NSEvent?
  private var opened = false
  private var lastLaunch = -1.0
  var calisiyor: Bool { musluk != nil }

  /// Bazı farelerin yazılımı yumuşak kaydırmayı izleme dörtgeni gibi bildirir. Bağlı izleme dörtgeni yoksa o da tekerlektir.
  private static var dortgenVar: Bool {
    var i: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMasterPortDefault, IOServiceMatching("AppleMultitouchDevice"), &i) == KERN_SUCCESS else { return false }
    defer { IOObjectRelease(i) }
    let ilk = IOIteratorNext(i)
    if ilk != 0 { IOObjectRelease(ilk) }
    return ilk != 0
  }
  private var dortgen = false

  func basla() {
    guard musluk == nil else { return }
    dortgen = Self.dortgenVar
    let geri: CGEventTapCallBack = { _, tur, olay, ben in
      if let ben = ben {
        let t = Unmanaged<Tekerlek>.fromOpaque(ben).takeUnretainedValue()
        if tur == .tapDisabledByTimeout, let m = t.musluk { CGEvent.tapEnable(tap: m, enable: true) }
        else if tur == .scrollWheel, let e = NSEvent(cgEvent: olay) { t.handle(e) }
      }
      return Unmanaged.passUnretained(olay)
    }
    // Yalnızca dinler, hiçbir olayı değiştirmez veya geciktirmez.
    guard let m = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: 1 << CGEventType.scrollWheel.rawValue, callback: geri, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
    musluk = m
    kaynak = CFMachPortCreateRunLoopSource(nil, m, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), kaynak, .commonModes)
  }

  func dur() {
    if let k = kaynak { CFRunLoopRemoveSource(CFRunLoopGetMain(), k, .commonModes) }
    if let m = musluk { CFMachPortInvalidate(m) }
    (musluk, kaynak) = (nil, nil)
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
      hareket: (dortgen && !event.phase.isEmpty) || !event.momentumPhase.isEmpty,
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
              hypot(point.x - pos.x, point.y - pos.y) < 12 else { return }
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
    AXUIElementSetMessagingTimeout(dock, 0.3)
    let items = Ekranda.cocuklar(dock)
    if items.contains(where: { Ekranda.yazi($0, kAXIdentifierAttribute) == "mc" }) { return true }
    if items.contains(where: { Ekranda.yazi($0, kAXRoleAttribute) == "AXList" }) { return false }
    return pencereden(pid) ? true : nil
  }

  /// Dock cevap vermiyorsa: Mission Control açıkken Dock'un 18. katmanda bir penceresi olur.
  private static func pencereden(_ pid: pid_t) -> Bool {
    (CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []).contains { $0[kCGWindowOwnerPID as String] as? Int32 == pid && $0[kCGWindowLayer as String] as? Int == 18 }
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
