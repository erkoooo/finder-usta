import Cocoa
import FinderSync

/// One button in Finder's toolbar. Which one, says the name of the program: Finder allows each program only one.
@objc(FinderUstaDugme) final class FinderUstaDugme: FIFinderSync {
  private static let turler: [String: (ad: String, ipucu: String, simge: String)] = [
    "duz": ("Tüm dosyalar", "Alt klasörlerdeki bütün dosyaları tek listede göster", "square.stack.3d.up"),
    "filmler": ("Sadece videolar", "Sadece videoları göster", "film"),
    "yeniler": ("En yeniler üstte", "En son eklenenleri üste al", "clock"),
    "gizli": ("Gizli dosyalar", "Gizli dosyaları göster veya sakla", "eye")]
  private let tur = Bundle.main.bundleIdentifier?.split(separator: ".").last.map(String.init) ?? ""
  private var calisiyor: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: "local.finderusta.app").isEmpty }

  override init() {
    super.init()
    FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
  }

  override var toolbarItemName: String { FinderUstaDugme.turler[tur]?.ad ?? "Finder Usta" }
  override var toolbarItemToolTip: String { FinderUstaDugme.turler[tur]?.ipucu ?? "Finder Usta" }
  override var toolbarItemImage: NSImage {
    let i = NSImage(systemSymbolName: FinderUstaDugme.turler[tur]?.simge ?? "wrench", accessibilityDescription: toolbarItemName) ?? NSImage()
    i.isTemplate = true
    return i
  }

  /// Finder asks for a menu when the button is pressed. There is none: the press itself is what counts.
  override func menu(for k: FIMenuKind) -> NSMenu {
    let m = NSMenu()
    guard k == .toolbarItemMenu else { return m }
    guard calisiyor else {
      m.addItem(withTitle: "Finder Usta açık değil", action: nil, keyEquivalent: "")
      return m
    }
    DistributedNotificationCenter.default().postNotificationName(.init("local.finderusta.app.dugme"), object: tur, userInfo: nil, deliverImmediately: true)
    return m
  }
}
