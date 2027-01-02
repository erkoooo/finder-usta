import Cocoa
import FinderSync
import UniformTypeIdentifiers

/// "Medya bilgisi" for a film or a sound in Finder's menu. The app shows it.
@objc(FinderUstaMedya) final class FinderUstaMedya: FIFinderSync {
  private static let uzantilar: Set<String> = ["mkv", "webm", "flv", "avi", "wmv", "mp4", "m4v", "mov", "mpg", "mpeg", "vob", "ts", "mts", "m2ts", "3gp", "ogv", "divx", "asf", "mp3", "m4a", "m4b", "aac", "wav", "aif", "aiff", "flac", "ogg", "oga", "opus", "wma", "ac3", "eac3", "dts", "caf", "ape", "wv", "mka", "amr", "au"]

  override init() {
    super.init()
    FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
  }

  private var dosya: URL? {
    guard let l = FIFinderSyncController.default().selectedItemURLs(), l.count == 1, !l[0].hasDirectoryPath else { return nil }
    if FinderUstaMedya.uzantilar.contains(l[0].pathExtension.lowercased()) { return l[0] }
    return UTType(filenameExtension: l[0].pathExtension)?.conforms(to: .audiovisualContent) == true ? l[0] : nil
  }

  override func menu(for k: FIMenuKind) -> NSMenu {
    let m = NSMenu()
    guard k == .contextualMenuForItems, dosya != nil, !NSRunningApplication.runningApplications(withBundleIdentifier: "local.finderusta.app").isEmpty else { return m }
    m.addItem(withTitle: "Medya bilgisi", action: #selector(goster(_:)), keyEquivalent: "").image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
    return m
  }

  @objc func goster(_ s: Any?) {
    guard let y = dosya?.path else { return }
    DistributedNotificationCenter.default().postNotificationName(.init("local.finderusta.app.medya"), object: y, userInfo: nil, deliverImmediately: true)
  }
}
