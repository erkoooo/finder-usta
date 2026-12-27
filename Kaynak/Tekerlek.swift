import AppKit

/// Passive wheel experiment. No event is replaced or delayed.
final class Tekerlek {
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
    let dy = event.scrollingDeltaY
    guard !event.hasPreciseScrollingDeltas, event.momentumPhase.isEmpty,
          event.modifierFlags.intersection([.shift,.option,.command,.control]).isEmpty,
          dy != 0, event.scrollingDeltaX == 0, let point = event.cgEvent?.location else {
      generation += 1
      nextEvent = nil
      return
    }
    let up = event.isDirectionInvertedFromDevice ? dy < 0 : dy > 0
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
      let visible = Self.overview()
      var act = false
      if up && visible == false {
        act = Self.desktop(point)
        if !act && UserDefaults.standard.bool(forKey: "missionProbe") {
          Self.probe(point)
        }
      } else if !up && own && visible == true {
        act = true
      }
      let allowed = act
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
        guard allowed, Izin.erisim, ProcessInfo.processInfo.systemUptime - now < delay + 0.25,
              let pos = CGEvent(source: nil)?.location,
              hypot(point.x - pos.x, point.y - pos.y) < 3 else { return }
        self.lastLaunch = ProcessInfo.processInfo.systemUptime
        let app = URL(fileURLWithPath: "/System/Applications/Mission Control.app")
        self.opened = up
        NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration()) { _, error in
          if let error = error { gunluk("Mission Control: " + error.localizedDescription) }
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
    let path = Ekranda.noktada(point)
    guard let hit = path.first, let root = path.last,
          Ekranda.yazi(root, kAXRoleAttribute) == kAXApplicationRole,
          [kAXScrollAreaRole, kAXListRole, kAXGroupRole].contains(Ekranda.yazi(hit, kAXRoleAttribute)),
          !path.contains(where: { [kAXWindowRole, "AXImage", "AXButton", "AXStaticText"].contains(Ekranda.yazi($0, kAXRoleAttribute)) }),
          let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String:Any]],
          let finder = FinderGozu.pid else { return false }
    for window in windows {
      guard let rect = window[kCGWindowBounds as String] as? NSDictionary,
            let frame = CGRect(dictionaryRepresentation: rect as CFDictionary) else { return false }
      guard frame.contains(point) else { continue }
      return (window[kCGWindowOwnerPID as String] as? Int32) == finder &&
        (window[kCGWindowLayer as String] as? Int32) == CGWindowLevelForKey(.desktopIconWindow)
    }
    return false
  }

  // Opt-in diagnostic only. No titles, values or coordinates are logged.
  private static func probe(_ point: CGPoint) {
    let system = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(system, 0.05)
    var hit: AXUIElement?
    guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit) == .success,
          let element = hit else { return }
    AXUIElementSetMessagingTimeout(element, 0.05)
    var targets = [element]
    var node = element
    for _ in 0..<6 {
      if let bar = Ekranda.al(node, kAXVerticalScrollBarAttribute), CFGetTypeID(bar) == AXUIElementGetTypeID() {
        targets.append(bar as! AXUIElement)
        break
      }
      guard let parent = Ekranda.al(node, kAXParentAttribute), CFGetTypeID(parent) == AXUIElementGetTypeID() else { break }
      node = parent as! AXUIElement
    }
    let values = targets.compactMap { t -> (AXUIElement, NSNumber)? in
      guard let n = Ekranda.al(t, kAXValueAttribute) as? NSNumber else { return nil }
      return (t,n)
    }
    guard !values.isEmpty else { return }
    Thread.sleep(forTimeInterval: 0.08)
    let changed = values.contains { t, n in
      guard let next = Ekranda.al(t, kAXValueAttribute) as? NSNumber else { return false }
      return next != n
    }
    NSLog("%@", changed ? "Mission Control: değişiklik var" : "Mission Control: belirsiz")
  }
}
