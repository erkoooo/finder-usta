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
@objc(Bak) final class Bak: NSViewController, QLPreviewingController {
  override func loadView() { view = NSView() }
  func preparePreviewOfFile(at u: URL, completionHandler h: @escaping (Error?) -> Void) {
    let l = (try? FileManager.default.contentsOfDirectory(atPath: u.path)) ?? ["okunamadı"], boy = (try? Data(contentsOf: u).count) ?? -1
    var v = [String]()
    for x in l.prefix(3) { let d = FileManager.default.contents(atPath: u.path + "/" + x); v.append("\(x)=\(d?.count ?? -1)") }
    let t = NSTextField(wrappingLabelWithString: "BIZIM \(u.lastPathComponent) \(v) boy \(boy)"); t.frame = NSRect(x: 20, y: 20, width: 460, height: 200); t.font = .systemFont(ofSize: 22)
    view.addSubview(t); view.wantsLayer = true; view.layer?.backgroundColor = NSColor.systemTeal.cgColor; preferredContentSize = CGSize(width: 500, height: 300); h(nil)
  }
}
P
bilgi() { cat > "$1/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CFBundleExecutable</key><string>$2</string><key>CFBundleIdentifier</key><string>$3</string><key>CFBundleName</key><string>$2</string><key>CFBundlePackageType</key><string>$4</string><key>CFBundleShortVersionString</key><string>1</string><key>CFBundleVersion</key><string>1</string><key>LSMinimumSystemVersion</key><string>12.0</string><key>LSUIElement</key><true/>$5</dict></plist>
P
}
cat > $D/e.ent <<'P'
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/><key>com.apple.security.files.user-selected.read-only</key><true/></dict></plist>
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
f activate; f "open (POSIX file \"$K\" as alias)"; sleep 3; screencapture -x "$S/1-ilk.png"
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
echo "== çubuk"; /tmp/ax cubuk; echo "== menü"; /tmp/ax menu | grep -v "^ *|  |" | cut -c1-120
echo "== çubuk ayarı sonra"; defaults read com.apple.finder "NSToolbar Configuration Browser"
echo "== boşluk: klasör"; f "select item \"ic\" of front Finder window"; sleep 1; se 'keystroke " "'; sleep 3; screencapture -x "$S/2-klasor.png"; se 'key code 53'; sleep 1
echo "== boşluk: zip"; f "select item \"z.zip\" of front Finder window"; sleep 1; se 'keystroke " "'; sleep 3; screencapture -x "$S/3-zip.png"; se 'key code 53'; sleep 1
echo "== düğmeyi çubuğa koy"; killall Finder; sleep 1
P=~/Library/Preferences/com.apple.finder.plist; T='NSToolbar Configuration Browser'
python3 - <<'P'
import subprocess,plistlib
d=plistlib.loads(subprocess.run(['defaults','export','com.apple.finder','-'],capture_output=True).stdout); t=d.get('NSToolbar Configuration Browser',{}); print({k:v for k,v in t.items()})
i=t.get('TB Item Identifiers') or t.get('TB Default Item Identifiers') or ['com.apple.finder.BACK','com.apple.finder.SWCH','NSToolbarSpaceItem','com.apple.finder.ARNG','com.apple.finder.SHAR','com.apple.finder.LABL','com.apple.finder.ACTN','NSToolbarSpaceItem','com.apple.finder.SRCH']
i=[x for x in i if 'local.dn' not in x]; n=len(i)-1; i[n:n]=['local.dn.app.d1','local.dn.app.d2','local.dn.app.d3']; t['TB Item Identifiers']=i; t.setdefault('TB Display Mode',2); d['NSToolbar Configuration Browser']=t
subprocess.run(['defaults','import','com.apple.finder','-'],input=plistlib.dumps(d))
P
sleep 4; f activate; f "open (POSIX file \"$K\" as alias)"; sleep 5; f 'set bounds of front Finder window to {60, 80, 1000, 600}'; sleep 1; screencapture -x "$S/4-cubuk.png"; /tmp/ax cubuk
echo "== bas"; /tmp/ax bas "Dugme 1"; sleep 1; /tmp/ax bas "Ipucu 2"; sleep 1; screencapture -x "$S/5-bas.png"; cat /tmp/dn.log
echo "== kayıtlı arama"; sudo mdutil -i on / >/dev/null; sleep 25; mdfind -onlyin $K 'kMDItemFSName == "*"' | head -20
ara() { cat > "$D/$1.savedSearch" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CompatibleVersion</key><integer>1</integer><key>RawQuery</key><string>$2</string><key>RawQueryDict</key><dict><key>FinderFilesOnly</key><$4/><key>RawQuery</key><string>$2</string><key>SearchScopes</key><array><string>$3</string></array><key>UserFilesOnly</key><false/></dict><key>SearchCriteria</key><dict><key>FXScopeArrayOfPaths</key><array><string>$3</string></array><key>CurrentFolderPath</key><array><string>$3</string></array><key>RawQuery</key><string>$2</string></dict></dict></plist>
P
}
ara duz 'kMDItemContentTypeTree != "public.folder"' $K true; ara filmler 'kMDItemContentTypeTree == "public.movie"' $K true
f "set target of front Finder window to (POSIX file \"$D/duz.savedSearch\" as alias)"; sleep 3; screencapture -x "$S/6-hedef.png"; f 'get name of every Finder window'
f 'close every window'; f "open (POSIX file \"$K\" as alias)"; sleep 1; open "$D/duz.savedSearch"; sleep 4; screencapture -x "$S/7-duz.png"; f 'get name of every Finder window'; se 'key code 33 using command down'; sleep 2; screencapture -x "$S/8-geri.png"; f 'get name of every Finder window'
f 'close every window'; open "$D/filmler.savedSearch"; sleep 4; screencapture -x "$S/9-filmler.png"
echo "== gizli"; f 'close every window'; f "open (POSIX file \"$K\" as alias)"; sleep 1; se 'keystroke "." using {command down, shift down}'; sleep 1.5; screencapture -x "$S/a-gizli.png"; f 'get name of every item of front Finder window'; defaults read com.apple.finder AppleShowAllFiles
