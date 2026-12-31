set +x; S="$1"; cd "$(dirname "$0")/.."; D=/tmp/dn; A="/Applications/Dn.app"; mkdir -p $D; ID=local.dn.app; M=$(uname -m)
sw_vers -productVersion
cat > $D/ana.swift <<'P'
import AppKit
let a = NSApplication.shared; a.setActivationPolicy(.accessory)
setvbuf(stdout, nil, _IONBF, 0)
for n in 1...3 { DistributedNotificationCenter.default().addObserver(forName: .init("dn.\(n)"), object: nil, queue: .main) { x in let l = "BASILDI \(n) \(x.object ?? "-")\n"; if let f = fopen("/tmp/dn.log", "a") { fputs(l, f); fclose(f) } } }
a.run()
P
cat > $D/dugme.swift <<'P'
import Cocoa
import FinderSync
@objc(Dugme) final class Dugme: FIFinderSync {
  let no = Bundle.main.bundleIdentifier!.last!
  override init() { super.init(); FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")] }
  override var toolbarItemName: String { "Dugme \(no)" }
  override var toolbarItemToolTip: String { "Ipucu \(no)" }
  override var toolbarItemImage: NSImage { NSImage(systemSymbolName: ["1": "square.stack.3d.up", "2": "film", "3": "eye"][no]!, accessibilityDescription: nil)! }
  override func menu(for k: FIMenuKind) -> NSMenu {
    if k == .toolbarItemMenu { DistributedNotificationCenter.default().postNotificationName(.init("dn.\(no)"), object: FIFinderSyncController.default().targetedURL()?.path, userInfo: nil, deliverImmediately: true) }
    return NSMenu()
  }
}
P
cat > $D/bak.swift <<'P'
import Cocoa
import Quartz
import AVFoundation
import QuickLookThumbnailing
@objc(Bak) final class Bak: NSViewController, QLPreviewingController {
  override func loadView() { view = NSView() }
  func preparePreviewOfFile(at u: URL, completionHandler h: @escaping (Error?) -> Void) {
    let fm = FileManager.default
    let l = (try? FileManager.default.contentsOfDirectory(atPath: u.path)) ?? ["okunamadı"], boy = (try? Data(contentsOf: u).count) ?? -1
    var v = [String]()
    for x in l.prefix(3) { let d = FileManager.default.contents(atPath: u.path + "/" + x); v.append("\(x)=\(d?.count ?? -1)") }
    let t = NSTextField(wrappingLabelWithString: "BIZIM \(u.lastPathComponent) \(v) boy \(boy)"); t.frame = NSRect(x: 20, y: 20, width: 460, height: 200); t.font = .systemFont(ofSize: 22)
    view.addSubview(t); var y = 0.0
    let hepsi = (fm.enumerator(at: u, includingPropertiesForKeys: nil)?.allObjects as? [URL]) ?? []
    let alt = NSTextField(wrappingLabelWithString: "alt \(hepsi.count) " + hepsi.map { $0.lastPathComponent }.joined(separator: ", ")); alt.frame = NSRect(x: 20, y: 200, width: 460, height: 90); view.addSubview(alt)
    var z = 0.0
    for x in hepsi where ["png", "mov"].contains(x.pathExtension) {
      let iv = NSImageView(frame: NSRect(x: 10 + z, y: 80, width: 70, height: 60)); z += 75; view.addSubview(iv)
      let g: CGImage?; var hata = ""
      if x.pathExtension == "png" { g = CGImageSourceCreateWithURL(x as CFURL, nil).flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 140] as CFDictionary) } } else { do { g = try AVAssetImageGenerator(asset: AVURLAsset(url: x)).copyCGImage(at: .zero, actualTime: nil) } catch { g = nil; hata = "\((error as NSError).code)" } }
      if let g = g { iv.image = NSImage(cgImage: g, size: .zero) } else { let f = NSTextField(labelWithString: "ben \(x.pathExtension) \(hata)"); f.frame = iv.frame; view.addSubview(f) }
    }
    for x in hepsi where ["png", "mov", "mkv"].contains(x.pathExtension) {
      let iv = NSImageView(frame: NSRect(x: 10 + y, y: 10, width: 70, height: 60)); y += 75; view.addSubview(iv)
      QLThumbnailGenerator.shared.generateBestRepresentation(for: .init(fileAt: x, size: CGSize(width: 70, height: 60), scale: 2, representationTypes: .thumbnail)) { r, e in DispatchQueue.main.async { if let r = r { iv.image = r.nsImage } else { let f = NSTextField(labelWithString: "\(x.pathExtension) \((e as NSError?)?.code ?? 0)"); f.frame = iv.frame; self.view.addSubview(f) } } }
    }
    view.wantsLayer = true; view.layer?.backgroundColor = NSColor.systemTeal.cgColor; preferredContentSize = CGSize(width: 500, height: 300); h(nil)
  }
}
P
bilgi() { cat > "$1/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CFBundleExecutable</key><string>$2</string><key>CFBundleIdentifier</key><string>$3</string><key>CFBundleName</key><string>$2</string><key>CFBundlePackageType</key><string>$4</string><key>CFBundleShortVersionString</key><string>1</string><key>CFBundleVersion</key><string>1</string><key>LSMinimumSystemVersion</key><string>12.0</string><key>LSUIElement</key><true/>$5</dict></plist>
P
}
cat > $D/e.ent <<'P'
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/><key>com.apple.security.files.user-selected.read-only</key><true/><key>com.apple.security.temporary-exception.mach-lookup.global-name</key><array><string>com.apple.quicklook.ThumbnailsAgent</string><string>com.apple.quicklook.thumbnailsagent</string><string>com.apple.quicklook</string></array></dict></plist>
P
mkdir -p $A/Contents/MacOS; xcrun swiftc $D/ana.swift -o $A/Contents/MacOS/Dn; bilgi $A Dn $ID APPL ""
xcrun swiftc -parse-as-library -application-extension -module-name Dugme $D/dugme.swift -Xlinker -e -Xlinker _NSExtensionMain -o $D/dugme 2>&1 | grep error
xcrun swiftc -parse-as-library -application-extension -module-name Bak $D/bak.swift -Xlinker -e -Xlinker _NSExtensionMain -o $D/bak 2>&1 | grep error
for n in 1 2 3; do P=$A/Contents/PlugIns/D$n.appex; mkdir -p $P/Contents/MacOS; cp $D/dugme $P/Contents/MacOS/D$n; bilgi $P D$n $ID.d$n 'XPC!' "<key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>com.apple.FinderSync</string><key>NSExtensionPrincipalClass</key><string>Dugme</string><key>NSExtensionAttributes</key><dict/></dict>"; codesign --force --sign - --entitlements $D/e.ent $P; done
P=$A/Contents/PlugIns/Bak.appex; mkdir -p $P/Contents/MacOS; cp $D/bak $P/Contents/MacOS/Bak; bilgi $P Bak $ID.bak 'XPC!' "<key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>com.apple.quicklook.preview</string><key>NSExtensionPrincipalClass</key><string>Bak</string><key>NSExtensionAttributes</key><dict><key>QLSupportedContentTypes</key><array><string>public.folder</string><string>public.zip-archive</string><string>com.pkware.zip-archive</string></array><key>QLSupportsSearchableItems</key><false/></dict></dict>"; codesign --force --sign - --entitlements $D/e.ent $P
codesign --force --sign - $A; open $A; sleep 2
for x in d1 d2 d3 bak; do pluginkit -a $A/Contents/PlugIns/$(echo $x | sed 's/^d/D/;s/^b/B/').appex; pluginkit -e use -i $ID.$x; done; sleep 2; pluginkit -m -v | grep local.dn
o() { perl -e 'alarm 25; exec @ARGV' osascript "$@" 2>&1; }; f() { o -e "tell application \"Finder\" to $1"; }; se() { o -e "tell application \"System Events\" to $1"; }
K=~/K; mkdir -p $K/ic/alt $K/bos; echo merhaba > $K/ic/a.txt; echo dd > $K/ic/alt/d.txt; cp Test/video/h264.mkv $K/ic/alt/v.mkv; cp /System/Library/Sounds/Ping.aiff $K/; (cd $K && zip -qr z.zip ic); touch $K/.gizli
for i in 1 2; do screencapture -x $D/v$i.png; cp $D/v$i.png $K/resim$i.png; done; cp "$(find /System/Library -name '*.mov' -size -4000k 2>/dev/null | head -1)" $K/ic/alt/film.mov
echo "== çubuk ayarı önce"; defaults read com.apple.finder "NSToolbar Configuration Browser"
cat > $D/ax.swift <<'P'
import AppKit
func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
let y = { (e: AXUIElement, k: String) in al(e, k) as? String ?? "" }
let f = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder")[0].processIdentifier)
let ne = CommandLine.arguments[1]
func gez(_ e: AXUIElement, _ n: Int, _ is_: (AXUIElement, Int) -> Bool) { if is_(e, n) { for c in al(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] { gez(c, n + 1, is_) } } }
if ne == "cubuk" { for w in al(f, kAXWindowsAttribute) as? [AXUIElement] ?? [] { gez(w, 0) { e, n in if y(e, kAXRoleAttribute) == "AXToolbar" { gez(e, 0) { e, n in print(String(repeating: " ", count: n), y(e, kAXRoleAttribute), y(e, kAXIdentifierAttribute), y(e, kAXDescriptionAttribute), y(e, kAXTitleAttribute), y(e, kAXHelpAttribute)); return n < 4 } }; return n < 3 } } }
if ne == "menu" { gez(al(f, kAXMenuBarAttribute) as! AXUIElement, 0) { e, n in if y(e, kAXRoleAttribute) == "AXMenuItem" || n == 1 { print(String(repeating: " ", count: n), y(e, kAXTitleAttribute), "|", y(e, kAXIdentifierAttribute), "|", al(e, kAXMenuItemCmdCharAttribute) ?? "" as CFString, al(e, kAXMenuItemCmdModifiersAttribute) ?? 0 as CFNumber, y(e, kAXMenuItemMarkCharAttribute)) }; return n < 6 } }
if ne == "bas" { var oldu = false; for w in al(f, kAXWindowsAttribute) as? [AXUIElement] ?? [] { gez(w, 0) { e, n in if !oldu, y(e, kAXDescriptionAttribute).contains(CommandLine.arguments[2]) || y(e, kAXTitleAttribute).contains(CommandLine.arguments[2]) || y(e, kAXHelpAttribute).contains(CommandLine.arguments[2]) { print("bas", y(e, kAXRoleAttribute), AXUIElementPerformAction(e, kAXPressAction as CFString).rawValue); oldu = true }; return !oldu && n < 8 } } }
P
xcrun swiftc $D/ax.swift -o /tmp/ax 2>&1 | grep error

sudo mdutil -i on / >/dev/null 2>&1; mkdir -p "$K/ic/çok derin/en dip"; echo x > "$K/ic/çok derin/en dip/belge ş.txt"; cp $K/resim1.png "$K/ic/çok derin/r.png"; cp $K/resim1.png $K/ic/alt/r.png
for i in 1 2 3; do mkdir -p $K/ic/f$i; cp $K/resim1.png $K/ic/f$i/x$i.png; done
pen() { f 'close every window'; f "open (POSIX file \"$1\" as alias)"; sleep 2; f activate; sleep 1; }
f activate; pen $K; f 'set bounds of front Finder window to {100, 120, 1300, 800}'; sleep 1

A_="FXSyncExtensionToolbarItemsAutomaticallyAdded"
echo "== hedef arama"; mdimport $K; sleep 14
ara() { cat > "$D/$1.savedSearch" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CompatibleVersion</key><integer>1</integer><key>RawQuery</key><string>$2</string><key>RawQueryDict</key><dict><key>FinderFilesOnly</key><$4/><key>RawQuery</key><string>$2</string><key>SearchScopes</key><array><string>$3</string></array><key>UserFilesOnly</key><$4/></dict><key>SearchCriteria</key><dict><key>FXScopeArrayOfPaths</key><array><string>$3</string></array><key>CurrentFolderPath</key><array><string>$3</string></array>$5</dict></dict></plist>
P
}
RQ() { echo "<key>FXCriteriaSlices</key><array><dict><key>criteria</key><array><string>com_apple_RawQueryAttribute</string><integer>104</integer></array><key>displayValues</key><array><string>Raw Query</string><string>$1</string></array><key>rowType</key><integer>0</integer><key>subrows</key><array/></dict></array><key>FXScope</key><integer>1396920174</integer>"; }
n=0; dene() { n=$((n+1)); q=$(echo "$1" | sed 's/&/\&amp;/g;s/"/\&quot;/g'); ara "duz$n" "$q" $K $2 "$3"; pen $K; f "set target of front Finder window to (POSIX file \"$D/duz$n.savedSearch\" as alias)" >/dev/null; f 'set current view of front Finder window to list view' >/dev/null; sleep 3; screencapture -x "$S/5-$n.png"; echo "$n mdfind $(mdfind -onlyin $K "$1" | wc -l) pencere $(/tmp/ax satir)  $1 $2"; }
sed -i '' 's|^if ne == "menu"|if ne == "satir" { var s = 0; if let w = (al(f, kAXWindowsAttribute) as? [AXUIElement])?.first { gez(w, 0) { e, n in if y(e, kAXRoleAttribute) == "AXRow", y(e, kAXSubroleAttribute) == "AXOutlineRow" { s += 1 }; return n < 9 } }; print(s) }\n&|' $D/ax.swift; xcrun swiftc $D/ax.swift -o /tmp/ax 2>&1 | grep error

Q='kMDItemContentTypeTree != "public.folder"'; q=$(echo "$Q" | sed 's/"/\&quot;/g'); say() { echo "$1: satır $(/tmp/ax satir | head -1) $(f 'get {id, name} of every Finder window') | $(f 'get count of items of front Finder window')"; screencapture -x "$S/$2.png"; }
hz() { ara "Düz K" "$q" $K true ""; pen $K; f 'set bounds of front Finder window to {100, 120, 1300, 800}'; f 'set current view of front Finder window to list view'; sleep 1; }
he() { f "set target of front Finder window to (POSIX file \"$D/Düz K.savedSearch\" as alias)" >/dev/null; sleep 2; }
hz; say klasör 1a; open "$D/Düz K.savedSearch"; sleep 4; say "open" 1
hz; he; sleep 8; say "uzun bekle" 2
hz; he; se 'keystroke "[" using command down'; sleep 1; se 'keystroke "]" using command down'; sleep 3; say "geri ileri" 3
hz; he; touch "$D/Düz K.savedSearch"; sleep 3; say touch 4
hz; he; ara "Düz K" "$q" $K true ""; sleep 3; say "yeniden yaz" 5
hz; f "set target of front Finder window to (file \"Düz K.savedSearch\" of (POSIX file \"$D\" as alias))"; sleep 3; say "file" 6
hz; f "set target of front Finder window to (POSIX file \"$D\" as alias)"; f "select (POSIX file \"$D/Düz K.savedSearch\" as alias)"; sleep 0.3; se 'keystroke "o" using command down'; sleep 3; say "seç cmdO" 7; se 'keystroke "[" using command down'; sleep 1; say "seç cmdO geri" 7b
hz; f "select (POSIX file \"$D/Düz K.savedSearch\" as alias)"; sleep 0.3; f 'get {id, name} of every Finder window'
mkdir -p ~/Library/"Saved Searches"; hz; cp "$D/Düz K.savedSearch" ~/Library/"Saved Searches/"; f "set target of front Finder window to (POSIX file \"$HOME/Library/Saved Searches/Düz K.savedSearch\" as alias)" >/dev/null; sleep 4; say "Saved Searches" 8
hz; he; f 'set current view of front Finder window to icon view'; sleep 2; f 'set current view of front Finder window to list view'; sleep 2; say "görünüm değiş" 9
hz; he; f 'update front Finder window'; f "update (POSIX file \"$D/Düz K.savedSearch\" as alias)"; sleep 2; say "update" 10
hz; ln -sf "$D/Düz K.savedSearch" "$K/ara"; open -a Finder "$D/Düz K.savedSearch"; sleep 3; say "open -a" 11; rm $K/ara
defaults read com.apple.finder FinderSpawnTab; defaults write com.apple.finder FinderSpawnTab -bool false
