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
echo "== bas"; for n in 1 2 3; do /tmp/ax bas "Dugme $n"; sleep 1.5; done; cat /tmp/dn.log; screencapture -x "$S/1-bas.png"; se 'get {role, description} of every UI element of window 1 of process "Finder"' | cut -c1-300
echo "== gerçek tık"; cat > $D/tik.swift <<'P'
import AppKit
let a = CommandLine.arguments, p = CGPoint(x: Double(a[1])!, y: Double(a[2])!)
for t in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap); usleep(120000) }
P
xcrun swiftc $D/tik.swift -o /tmp/tik; Y=$(se 'get position of (first menu button of toolbar 1 of window 1 of process "Finder" whose description is "Dugme 2")'); echo "yer $Y"; X=${Y%,*}; X=$((${X// }+15)); Y=${Y#*, }; /tmp/tik $X $((Y+15)); sleep 1; screencapture -x "$S/2-tik.png"; cat /tmp/dn.log
echo "== kapat / aç"; pluginkit -e ignore -i $ID.d2; sleep 3; /tmp/ax cubuk | grep -c Dugme; screencapture -x "$S/3-kapali.png"; pluginkit -e use -i $ID.d2; sleep 4; /tmp/ax cubuk | grep Dugme; screencapture -x "$S/4-acik.png"
echo "== hedef arama"; mdimport $K; sleep 12; Q0='kMDItemContentTypeTree != "public.folder"'
for q in "$Q0" 'kMDItemFSName == "*"' 'kMDItemContentTypeTree != "public.folder"cd &amp;&amp; kMDItemFSName == "*"' 'kMDItemContentType != "public.folder"' 'kMDItemFSSize &gt;= 0' '(kMDItemContentTypeTree == "public.item") &amp;&amp; (kMDItemContentType != "public.folder")'; do q2=$(echo "$q" | sed 's/&amp;/\&/g;s/&gt;/>/g'); echo "$q2 : $(mdfind -onlyin $K "$q2" | wc -l)"; done; find $K -type f | wc -l
ara() { cat > "$D/$1.savedSearch" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>CompatibleVersion</key><integer>1</integer><key>RawQuery</key><string>$2</string><key>RawQueryDict</key><dict><key>FinderFilesOnly</key><$4/><key>RawQuery</key><string>$2</string><key>SearchScopes</key><array><string>$3</string></array><key>UserFilesOnly</key><false/></dict><key>SearchCriteria</key><dict><key>FXScopeArrayOfPaths</key><array><string>$3</string></array><key>CurrentFolderPath</key><array><string>$3</string></array><key>RawQuery</key><string>$2</string></dict></dict></plist>
P
}

n=0; for q in 'kMDItemContentType != "public.folder"' '(kMDItemContentTypeTree != "public.folder"cd)' 'true' 'kMDItemFSName == "*"'; do n=$((n+1)); ara "duz$n" "$(echo "$q" | sed 's/"/\&quot;/g')" $K true; SetFile -a E "$D/duz$n.savedSearch"; done
for n in 1 2 3 4; do pen $K; W=$(f 'get id of front Finder window'); f "set target of front Finder window to (POSIX file \"$D/duz$n.savedSearch\" as alias)"; sleep 4; echo "önce $W sonra $(f 'get {id, name} of every Finder window')"; f 'get POSIX path of (target of front Finder window as alias)'; screencapture -x "$S/5-hedef$n.png"; done
f 'set current view of front Finder window to list view'; sleep 2; screencapture -x "$S/6-liste.png"; se 'keystroke "[" using command down'; sleep 2; f 'get {id, name} of every Finder window'; screencapture -x "$S/7-geri.png"
echo "== sıra"; pen $K; sirala() { /tmp/ax menu | awk '/^    Sort By/{a=1;next} /^    [^ ]/{a=0} a' | grep "✓"; }
for v in icon list; do f "set current view of front Finder window to $v view"; sleep 1.5; echo "$v önce: $(sirala)"; /tmp/ax menu | awk '/^    Sort By/{a=1;next} /^    [^ ]/{a=0} a'; se 'keystroke "4" using {command down, option down, control down}'; sleep 1.5; echo "sonra: $(sirala)"; screencapture -x "$S/8-$v.png"; se 'keystroke "4" using {command down, option down, control down}'; sleep 1; screencapture -x "$S/8-$v-2.png"; se 'keystroke "1" using {command down, option down, control down}'; sleep 1; echo "geri: $(sirala)"; done
echo "== klasör yap, taşı, geri al"; H=~/H; mkdir -p $H; echo 1 > $H/a.txt; echo 2 > $H/b.txt; pen $H
f "make new folder at (POSIX file \"$H\" as alias) with properties {name:\"Yeni ş\"}"; f "move {POSIX file \"$H/a.txt\" as alias, POSIX file \"$H/b.txt\" as alias} to (POSIX file \"$H/Yeni ş\" as alias)"; sleep 1; find $H; for i in 1 2; do se 'keystroke "z" using command down'; sleep 2; echo "z$i"; find $H; done
echo "== boşalt, geri al"; mkdir -p $H/B/x/y $H/B/z; echo 1 > $H/B/1.txt; echo 2 > $H/B/x/2.txt; echo 3 > $H/B/x/y/3.txt; echo 4 > $H/B/z/4.txt; pen $H
f "move {POSIX file \"$H/B/1.txt\" as alias, POSIX file \"$H/B/x/2.txt\" as alias, POSIX file \"$H/B/x/y/3.txt\" as alias, POSIX file \"$H/B/z/4.txt\" as alias} to (POSIX file \"$H\" as alias)"; f "delete (POSIX file \"$H/B\" as alias)"; sleep 1; find $H; for i in 1 2; do se 'keystroke "z" using command down'; sleep 2.5; echo "z$i"; find $H; done; screencapture -x "$S/9-geri.png"
echo "== ad ver"; for y in $H ~/Desktop; do pen $y; [ $y = ~/Desktop ] && f 'close every window'; touch "$y/Yeni.txt"; f "select (POSIX file \"$y/Yeni.txt\" as alias)"; sleep 0.5; se 'key code 36'; sleep 1; se 'keystroke "deneme"'; se 'key code 36'; sleep 1; ls $y; done
echo "== boşluk: küçük resimler"; pen $K; f 'select item "ic" of front Finder window'; sleep 1; se 'keystroke " "'; sleep 6; screencapture -x "$S/a-klasor.png"; se 'key code 53'
