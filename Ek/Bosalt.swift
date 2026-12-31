import Cocoa
import FinderSync

/// "Klasörü boşalt" for a folder in Finder's menu. The app asks and does it.
@objc(FinderUstaBosalt) final class FinderUstaBosalt: FIFinderSync {
  override init() {
    super.init()
    FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
  }

  private var klasor: URL? {
    guard let l = FIFinderSyncController.default().selectedItemURLs(), l.count == 1, let d = try? l[0].resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .isVolumeKey]), d.isDirectory == true, d.isPackage != true, d.isVolume != true else { return nil }
    return l[0]
  }

  override func menu(for k: FIMenuKind) -> NSMenu {
    let m = NSMenu()
    guard k == .contextualMenuForItems, klasor != nil, !NSRunningApplication.runningApplications(withBundleIdentifier: "local.finderusta.app").isEmpty else { return m }
    m.addItem(withTitle: "Klasörü boşalt…", action: #selector(bosalt(_:)), keyEquivalent: "").image = NSImage(systemSymbolName: "tray.and.arrow.up", accessibilityDescription: nil)
    return m
  }

  @objc func bosalt(_ s: Any?) {
    guard let y = klasor?.path else { return }
    DistributedNotificationCenter.default().postNotificationName(.init("local.finderusta.app.bosalt"), object: y, userInfo: nil, deliverImmediately: true)
  }
}
