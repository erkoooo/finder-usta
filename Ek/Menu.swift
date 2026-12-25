import Cocoa
import FinderSync

/// The entry in Finder's menu. It only tells the app where to make the file.
@objc(FinderUstaMenu) final class FinderUstaMenu: FIFinderSync {
  override init() {
    super.init()
    FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
  }

  override func menu(for k: FIMenuKind) -> NSMenu {
    let m = NSMenu()
    guard k == .contextualMenuForContainer || k == .contextualMenuForItems, !NSRunningApplication.runningApplications(withBundleIdentifier: "local.finderusta.app").isEmpty else { return m }
    m.addItem(withTitle: "Yeni TXT dosyası", action: #selector(yeni(_:)), keyEquivalent: "").image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil)
    return m
  }

  @objc func yeni(_ s: Any?) {
    guard let y = FIFinderSyncController.default().targetedURL()?.path else { return }
    DistributedNotificationCenter.default().postNotificationName(.init("local.finderusta.app.yenitxt"), object: y, userInfo: nil, deliverImmediately: true)
  }
}
