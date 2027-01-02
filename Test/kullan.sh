#!/bin/bash
# Installs the finished app (all tests run before a version goes out) and uses Finder like a person, with real keys. $1: folder for the results
cd "$(dirname "$0")/.."; S="$1"; mkdir -p "$S"; E="Finder Usta"; ID=local.finderusta.app; U="/Applications/$E.app"
D="$HOME/Library/Application Support/$E/klasorler.json"; T="$HOME/Deneme"; H=0
iyi() { echo "İYİ: $1"; }; kotu() { echo "HATA: $1"; H=1; }
esit() { [ "$2" = "$3" ] && iyi "$1 ($2)" || kotu "$1: $2, olması gereken $3"; }
sure() { perl -e 'alarm shift; exec @ARGV' "$@"; }
se() { sure 15 osascript -e "tell application \"System Events\" to $1" 2>&1 | grep -v '^$'; }
fi_() { sure 15 osascript -e "tell application \"Finder\" to $1" 2>&1; }
resim() { screencapture -x "$S/$1.png"; }
cat > /tmp/no.swift <<'P'
import CoreGraphics
for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? [] where w["kCGWindowOwnerName"] as? String == "Finder Usta" && (w["kCGWindowBounds"] as? [String: Double])?["Height"] ?? 0 > 300 { print(w["kCGWindowNumber"]!, w["kCGWindowBounds"]!) }
P
xcrun swiftc /tmp/no.swift -o /tmp/no
pencere() { /tmp/no; screencapture -x -l "$(/tmp/no | head -1 | cut -d' ' -f1)" "$S/$1.png"; }
bicim() { fi_ 'get current view of front Finder window'; }
boy() { fi_ 'get icon size of icon view options of front Finder window'; }
yer() { fi_ 'get name of target of front Finder window'; }
gir() { fi_ "select folder \"$1\" of target of front Finder window" >/dev/null; sleep .3; se 'key code 125 using command down'; sleep "${2:-1.6}"; esit "$1 açıldı" "$(yer)" "$1"; }
cik() { se 'key code 126 using command down'; sleep 1.6; }
tus() { se "keystroke \"$1\" using command down"; sleep 1.3; }
tcc() { for db in "/Library/Application Support/com.apple.TCC/TCC.db" "$HOME/Library/Application Support/com.apple.TCC/TCC.db"; do
  sudo sqlite3 "$db" "INSERT OR REPLACE INTO access (service,client,client_type,auth_value,auth_reason,auth_version,csreq,indirect_object_identifier_type,indirect_object_identifier,flags,last_modified) VALUES ('$1','$ID',0,2,3,1,NULL,${2:-0},'${3:-UNUSED}',0,$(date +%s));" 2>&1 | sed 's/^/tcc: /'; done; }
klasorler() { mkdir -p "$1"/{Resimler,Yazilar,Ucuncu}; for k in Resimler Yazilar Ucuncu; do for i in 1 2 3 4; do echo x > "$1/$k/$k $i.txt"; done; done; }
# Restarts Finder and waits until it listens. On a slow Mac that takes a while.
finder_yeni() { killall Finder; sleep 1; finder_hazir; }
finder_hazir() { for i in $(seq 1 40); do [[ "$(sure 5 osascript -e 'tell application "Finder" to count windows' 2>&1)" =~ ^[0-9]+$ ]] && { sleep 3; return; }; sleep 1; done; kotu "Finder cevap vermiyor"; }
finder_ac() { fi_ 'close every window' >/dev/null; fi_ "activate" >/dev/null; fi_ "open (POSIX file \"$1\" as alias)" >/dev/null; sleep 1.5; fi_ 'set bounds of front Finder window to {60, 80, 900, 560}' >/dev/null; }
AD=$(git log -1 --format=%s); KENDI="$HOME/Kendi"
B='tell application "System Events" to tell process "Finder" to get value of every static text of every UI element of every row of outline 1 of scroll area 1 of splitter group 1 of splitter group 1 of'
boylar() { osascript -e "$B (first window whose name is \"$1\")" 2>&1 | tr ',' '\n' | grep -cE '[0-9] (MB|KB|bytes|Byte|Bytes|bayt)|Zero|Null|Sıfır'; }
TN=0; taze() { TN=$((TN+1)); local k="$HOME/taze$TN"; mkdir -p "$k/a"; dd if=/dev/urandom of="$k/a/x" bs=1m count=3 2>/dev/null; finder_ac "$k"; tus 2; sleep 4; esit "$1: hiç açılmamış klasörde boyut" "$(boylar "taze$TN")" 1; echo "  genel: $(defaults read com.apple.finder StandardViewSettings | grep calc | tr -d '\n') $(grep "boyut .*taze$TN" ~/Library/Logs/"$E.log")"; fi_ 'close every window' >/dev/null; }
sw_vers -productVersion; hdiutil attach -readonly -nobrowse -mountpoint /tmp/fu cikti/*.dmg >/dev/null; ls /tmp/fu; ditto "/tmp/fu/$E.app" "$U"; hdiutil detach /tmp/fu >/dev/null
klasorler "$HOME/Kiyas"; klasorler "$T"

kac() { fi_ 'get count of Finder windows'; }
gun() { grep "nereye" ~/Library/Logs/"$E.log" | tail -${1:-3} | cut -c1-600; }
npan() { sure 9 osascript -e "tell application \"System Events\" to tell process \"$E\" to count (windows whose title is \"Nereye\")" 2>&1; }
nac() { se 'key code 53 using command down'; sleep 1.2; }
nyaz() { se "keystroke \"$1\""; sleep 1.5; }

medya_dene() {
echo "== Medya"; M="$HOME/M"; mkdir -p "$M"; cp Test/video/h264.mkv "$M/film.mkv"; cp Test/video/xvid.avi Test/video/vp9.webm "$M/"; cp /System/Library/Sounds/Ping.aiff "$M/ses.aiff"; afconvert -f m4af -d aac "$M/ses.aiff" "$M/ses.m4a"; cp "$(find /System/Library -name '*.mov' -size -4000k 2>/dev/null | head -1)" "$M/apple.mov"; echo x > "$M/bozuk.mp4"
cat > /tmp/mh.swift <<'P'
import AppKit
let a = CommandLine.arguments
if a[1] == "haber" { DistributedNotificationCenter.default().postNotificationName(.init("local.finderusta.app.medya"), object: a[2], userInfo: nil, deliverImmediately: true); usleep(300000) } else {
  let p = CGPoint(x: Double(a[1])!, y: Double(a[2])!)
  for t in [CGEventType.mouseMoved, .rightMouseDown, .rightMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: t == .mouseMoved ? .left : .right)?.post(tap: .cghidEventTap); usleep(90000) } }
P
xcrun swiftc /tmp/mh.swift -o /tmp/mh; pen16() { se "count windows of process \"$E\""; }; yaz16() { se "get value of every static text of entire contents of window 1 of process \"$E\"" | cut -c1-900; }
finder_ac "$M"; for f in film.mkv xvid.avi vp9.webm ses.aiff ses.m4a apple.mov bozuk.mp4; do /tmp/mh haber "$M/$f"; sleep 1.5; resim "90-${f%.*}"; done; grep "medya:" ~/Library/Logs/"$E.log" | tail -7
esit "bilgiler okunur" "$(grep -c 'medya: Genel' ~/Library/Logs/"$E.log")" 6; esit "tek pencere" "$(pen16)" 1; se 'key code 53'; sleep .6; esit "esc kapatır" "$(pen16)" 0
fi_ "select (POSIX file \"$M/film.mkv\" as alias)" >/dev/null; sleep .5; read -r X Z < <(osascript -e 'tell application "System Events" to tell process "Finder" to get position of (first group of list 1 of list 1 of scroll area 1 of splitter group 1 of splitter group 1 of window 1 whose value of attribute "AXIdentifier" starts with "film")' | tr -d ','); /tmp/mh $((X+40)) $((Z+40)); sleep 2; resim 91-menu; se 'keystroke "Medya"'; sleep .4; se 'key code 36'; sleep 2; esit "sağ tıkla açılır" "$(pen16)" 1; resim 92-sag; se 'keystroke "w" using command down'; sleep .6; esit "⌘W kapatır" "$(pen16)" 0; fi_ 'close every window' >/dev/null; rm -rf "$M"
}

yenilik_dene() {
echo "== 1.6"; sec() { local l=; for f in "$@"; do l="$l,item \"$f\" of front Finder window"; done; fi_ "select {${l#,}}" >/dev/null; sleep .5; }
cat > /tmp/ara16.swift <<'P'
import AppKit
func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
func y(_ e: AXUIElement, _ k: String) -> String { al(e, k) as? String ?? "" }
func hepsi(_ e: AXUIElement, _ d: Int) -> [AXUIElement] { d < 0 ? [] : [e] + (al(e, kAXChildrenAttribute) as? [AXUIElement] ?? []).flatMap { hepsi($0, d - 1) } }
let a = CommandLine.arguments
if a[1] == "haber" { DistributedNotificationCenter.default().postNotificationName(.init("local.finderusta.app." + a[2]), object: a[3], userInfo: nil, deliverImmediately: true); usleep(300000); exit(0) }
if a[1] == "pano" {
  let p = NSPasteboard.general; p.clearContents()
  for x in a.dropFirst(2) { let i = x.firstIndex(of: "=")!, t = String(x[..<i]), v = String(x[x.index(after: i)...])
    if t == "dosya" { p.writeObjects([NSURL(fileURLWithPath: v)]) } else if v.hasPrefix("@") { p.setData(try! Data(contentsOf: URL(fileURLWithPath: String(v.dropFirst()))), forType: .init(t)) } else { p.setString(v, forType: .init(t)) } }
  exit(0)
}
let f = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder")[0].processIdentifier)
let w = (al(f, kAXWindowsAttribute) as? [AXUIElement] ?? []).first { y($0, kAXIdentifierAttribute) == "FinderWindow" }
let cubuk = w.map { hepsi($0, 1).filter { y($0, kAXRoleAttribute) == "AXToolbar" }.flatMap { hepsi($0, 3) } } ?? []
if a[1] == "dugmeler" { print(cubuk.map { y($0, kAXDescriptionAttribute) }.filter { ["Tüm dosyalar", "Sadece videolar", "En yeniler üstte", "Gizli dosyalar"].contains($0) }.joined(separator: ", ")) }
if a[1] == "bas" { guard let d = cubuk.first(where: { y($0, kAXDescriptionAttribute) == a[2] }) else { print("düğme yok: \(a[2])"); exit(1) }
  var k: AXValue?, b: AXValue?; k = (al(d, kAXPositionAttribute) as! AXValue); b = (al(d, kAXSizeAttribute) as! AXValue); var o = CGPoint.zero, s = CGSize.zero; AXValueGetValue(k!, .cgPoint, &o); AXValueGetValue(b!, .cgSize, &s)
  for t in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: o.x + s.width / 2, y: o.y + s.height / 2), mouseButton: .left)?.post(tap: .cghidEventTap); usleep(90000) } }
if a[1] == "sira" { for m in hepsi(al(f, kAXMenuBarAttribute) as! AXUIElement, 5) where (al(m, kAXMenuItemCmdModifiersAttribute) as? Int) == 6 && !y(m, kAXMenuItemMarkCharAttribute).isEmpty { print(y(m, kAXMenuItemCmdCharAttribute)) } }
P
xcrun swiftc /tmp/ara16.swift -o /tmp/y16; Y="$HOME/Y"; mkdir -p "$Y"; son() { grep -v "nereye\|görünüm" ~/Library/Logs/"$E.log" | tail -${1:-3} | cut -c12-400; }
defaults write NSGlobalDomain AppleShowAllExtensions -bool false; bas() { /tmp/y16 bas "$1"; sleep "${2:-2.5}"; }; cz() { se 'keystroke "z" using command down'; sleep 2.5; }
echo "-- düğmeler"; pluginkit -m | grep finderusta; finder_ac "$Y"; fi_ 'set bounds of front Finder window to {20, 80, 1010, 640}' >/dev/null; sleep 1; se 'keystroke "s" using {command down, option down}'; sleep 1.5
esit "dört düğme kendiliğinden çubukta" "$(/tmp/y16 dugmeler)" "Tüm dosyalar, Sadece videolar, En yeniler üstte, Gizli dosyalar"; resim 60-dugmeler
mkdir -p "$Y/D/bir/iki ş" "$Y/D/üç"; cp -R /System/Applications/Stickies.app "$Y/D/Prog.app"; for i in 1 2 3; do echo $i > "$Y/D/ust$i.txt"; echo $i > "$Y/D/bir/iki ş/alt$i.txt"; done; cp Test/video/h264.mkv "$Y/D/bir/"; cp Test/video/vp9.webm "$Y/D/üç/"; cp Test/video/xvid.avi "$Y/D/"; echo g > "$Y/D/.gizli.txt"; screencapture -x "$Y/D/üç/ekran.png"; sudo mdutil -i on / >/dev/null 2>&1
oge() { fi_ 'get name of every item of front Finder window' | tr ',' '\n' | sed 's/^ *//' | sort | tr '\n' ' '; }
finder_ac "$Y/D"; fi_ 'set bounds of front Finder window to {20, 80, 1010, 640}' >/dev/null; tus 1; O=$(fi_ 'get id of front Finder window'); bas "Tüm dosyalar" 3; resim 61-duz; for q in $(seq 1 15); do [ "$(oge | wc -w | tr -d ' ')" -ge 12 ] && break; sleep 2; done; oge; son 2
esit "tüm dosyalar tek listede" "$(oge)" "alt1.txt alt2.txt alt3.txt ekran.png h264.mkv Prog.app ust1.txt ust2.txt ust3.txt vp9.webm xvid.avi "; esit "listede" "$(bicim)" "list view"; esit "klasörün tam üstünde" "$(fi_ 'get bounds of front Finder window')" "20, 80, 1010, 640"; resim 62-duz
bas "Tüm dosyalar"; esit "bir daha: klasöre döner" "$(fi_ 'get id of front Finder window') $(bicim) $(kac)" "$O icon view 1"
bas "Sadece videolar" 4; esit "sadece videolar" "$(oge)" "h264.mkv vp9.webm xvid.avi "; resim 63-videolar; bas "Tüm dosyalar" 4; esit "videolardan tüm dosyalara" "$(oge | wc -w | tr -d ' ') $(kac)" "11 2"; bas "Tüm dosyalar"; esit "sonra klasör" "$(yer) $(kac)" "D 1"
echo "yeni" > "$Y/D/bir/sonradan.txt"; bas "Tüm dosyalar" 3; for q in $(seq 1 12); do oge | grep -q sonradan && break; sleep 2; done; oge | grep -q sonradan && iyi "yeni dosya da gelir" || kotu "yeni dosya listede yok"; se 'keystroke "w" using command down'; sleep 1; esit "⌘W ile kapatınca klasör durur" "$(yer) $(kac)" "D 1"
for v in 1 2; do tus $v; S0=$(/tmp/y16 sira); bas "En yeniler üstte"; esit "en yeniler: eklenme tarihi (görünüm $v)" "$(/tmp/y16 sira)" 4; resim 64-yeniler-$v; bas "En yeniler üstte"; esit "eski sıraya döner (görünüm $v)" "$(/tmp/y16 sira)" "${S0:-0}"; done; tus 1
esit "gizli dosya görünmüyor" "$(oge | grep -c .gizli)" 0; bas "Gizli dosyalar"; resim 65-gizli; esit "gizli dosyalar görünür" "$(oge | grep -c .gizli)" 1; bas "Gizli dosyalar"; esit "yine saklanır" "$(oge | grep -c .gizli)" 0

echo "-- boşluk"; mkdir -p "$Y/Ön/alt klasör"; for i in 1 2 3; do sips -r $((i*90)) -s format jpeg "$Y/D/üç/ekran.png" --out "$Y/Ön/resim $i.jpg" >/dev/null; done; cp Test/video/{h264.mkv,vp9.webm,xvid.avi,eski.flv,av1.webm} "$Y/Ön/"; cp "$(find /System/Library -name '*.mov' -size -4000k 2>/dev/null | head -1)" "$Y/Ön/film.mov"; echo m > "$Y/Ön/not.txt"; for i in $(seq 1 30); do cp "$Y/Ön/resim 1.jpg" "$Y/Ön/z $i.jpg"; done; mkdir -p "$Y/Sadece alt/x"; cp "$Y/Ön/resim 1.jpg" "$Y/Sadece alt/x/"; mkdir -p "$Y/Boş"; (cd "$Y" && zip -qr "Arşiv.zip" D "Sadece alt" -x "*.app/*"); echo bozuk > "$Y/Bozuk.zip"
bosluk() { finder_ac "$Y"; tus 1; fi_ "select (POSIX file \"$Y/$1\" as alias)" >/dev/null; sleep .6; se 'keystroke " "'; sleep "${3:-4}"; resim "$2"; }
bosluk Ön 66-on 7; esit "Quick Look açık" "$(se 'count (windows of process "Finder" whose subrole is "Quick Look")')" 1; se 'keystroke " "'; sleep 1; esit "boşluk kapatır" "$(se 'count (windows of process "Finder" whose subrole is "Quick Look")')" 0
bosluk "Sadece alt" 67-alt; se 'key code 124'; sleep 2; resim 67-ok; se 'key code 53'; bosluk Boş 68-bos; se 'key code 53'; bosluk Arşiv.zip 69-zip; se 'key code 53'; bosluk Bozuk.zip 70-bozuk; se 'key code 53'; sleep 1
log show --last 3m --style compact --predicate 'subsystem == "local.finderusta" && category == "klasor"' | tail -6 | cut -c1-260

echo "-- yapıştır"; W=/tmp/www; mkdir -p $W "$Y/P"; sips -Z 900 -s format jpeg "$Y/D/üç/ekran.png" --out $W/foto.jpg >/dev/null; sips -Z 200 -s format jpeg $W/foto.jpg --out $W/kucuk.jpg >/dev/null; sips -s format tiff $W/foto.jpg --out $W/foto.tiff >/dev/null; sips -Z 900 "$Y/D/üç/ekran.png" --out $W/foto.png >/dev/null
/tmp/pilp 2>/dev/null; python3 -m venv /tmp/pv && /tmp/pv/bin/pip -q install pillow 2>/dev/null; /tmp/pv/bin/python -c "from PIL import Image; Image.open('$W/foto.png').convert('RGB').save('$W/foto.webp',quality=80)"; (cd $W && python3 -m http.server 8123 >/dev/null 2>&1 & echo $! > /tmp/www.pid); sleep 2
finder_ac "$Y/P"; tus 1; yap() { finder_ac "$Y/P"; se 'keystroke "v" using command down'; sleep "${1:-3}"; }; HT() { echo "public.html=<meta charset='utf-8'><img src=\"http://localhost:8123/$1\" alt=\"x\"/>"; }
/tmp/y16 pano "$(HT foto.jpg)" "public.tiff=@$W/foto.tiff"; yap; ls "$Y/P"; grep "yapış\|kısayol\|yer:" ~/Library/Logs/"$E.log" | tail -5; cmp "$Y/P/Resim.jpg" $W/foto.jpg && iyi "JPG aslıyla bire bir" || kotu "JPG aynı değil"; resim 71-ad; se 'keystroke "Kedi"'; se 'key code 36'; sleep 1; esit "ad hemen yazılır" "$(ls "$Y/P")" "Kedi.jpg"; cmp -s "$Y/P/Kedi.jpg" $W/foto.jpg || kotu "adlandırınca bozuldu"
/tmp/y16 pano "$(HT foto.webp)" "public.tiff=@$W/foto.tiff"; yap; se 'key code 53'; cmp "$Y/P/Resim.webp" $W/foto.webp && iyi "WebP WebP kalır" || kotu "WebP"; /tmp/y16 pano "$(HT foto.png)" "public.tiff=@$W/foto.tiff"; yap; se 'key code 53'; cmp "$Y/P/Resim.png" $W/foto.png && iyi "PNG PNG kalır" || kotu "PNG"
/tmp/y16 pano "$(HT kucuk.jpg)" "public.tiff=@$W/foto.tiff"; yap; se 'key code 53'; esit "adres küçük resim verirse kopyalanan büyük resim" "$(sips -g pixelWidth "$Y/P/Resim 2.png" 2>/dev/null | tail -1 | tr -dc 0-9)" 900
/tmp/y16 pano "$(HT yok.jpg)" "public.tiff=@$W/foto.tiff"; yap; se 'key code 53'; [ -e "$Y/P/Resim 3.png" ] && iyi "adres yoksa PNG, numarayla" || kotu "yedek: $(ls "$Y/P" | tr '\n' ' ')"; /tmp/y16 pano "public.png=@$W/foto.png"; yap; se 'key code 53'; cmp "$Y/P/Resim 4.png" $W/foto.png && iyi "ekran resmi olduğu gibi" || kotu "ekran resmi"
/tmp/y16 pano "public.utf8-plain-text=Alışveriş listesi: süt, ekmek
yumurta" "public.tiff=@$W/foto.tiff"; yap; se 'key code 53'; esit "metin TXT olur" "$(cat "$Y/P/Alışveriş listesi: süt, ekmek.txt" "$Y/P/Alışveriş listesi süt, ekmek.txt" 2>/dev/null)" "Alışveriş listesi: süt, ekmek
yumurta"; ls "$Y/P"; ls -A "$Y/P" | grep finderusta- && kotu "geçici dosya kaldı"
A0=$(ls "$Y/P" | wc -l); finder_ac "$Y/D"; fi_ "select (POSIX file \"$Y/D/ust1.txt\" as alias)" >/dev/null; sleep .5; se 'keystroke "c" using command down'; sleep 1; osascript -e 'clipboard info' | cut -c1-300; yap; esit "kopyalanan dosya Finder'ındır" "$(ls "$Y/P" | wc -l | tr -d ' ') $(cat "$Y/P/ust1.txt")" "$((A0+1)) 1"
/tmp/y16 pano "public.utf8-plain-text=yeni ad"; finder_ac "$Y/P"; fi_ "select (POSIX file \"$Y/P/ust1.txt\" as alias)" >/dev/null; sleep .5; se 'key code 36'; sleep .8; se 'keystroke "v" using command down'; sleep .5; se 'key code 36'; sleep 1; [ -e "$Y/P/yeni ad.txt" ] && iyi "ad yazarken ⌘V metni yapıştırır" || kotu "ad yazarken: $(ls "$Y/P" | tr '\n' ' ')"
/tmp/y16 pano "public.png=@$W/foto.png"; fi_ 'close every window' >/dev/null; fi_ activate; sleep .5; se 'keystroke "v" using command down'; sleep 3.5; resim 72-masa; se 'keystroke "Masa resmi"'; se 'key code 36'; sleep 1; cmp ~/Desktop/"Masa resmi.png" $W/foto.png && iyi "masaüstüne de, ad yazılır" || kotu "masaüstü: $(ls ~/Desktop | tr '\n' ' ')"; rm -f ~/Desktop/*.png; kill "$(cat /tmp/www.pid)"

echo "-- kapanan pencere"; ct() { se 'keystroke "t" using {command down, shift down}'; sleep 1.8; }; fi_ 'close every window' >/dev/null; sleep 1
finder_ac "$Y/D"; fi_ 'set bounds of front Finder window to {140, 160, 940, 660}' >/dev/null; sleep 1; fi_ "open (POSIX file \"$Y/P\" as alias)" >/dev/null; sleep 1.5; fi_ "set target of front Finder window to (POSIX file \"$Y/Ön\" as alias)" >/dev/null; sleep 1.2; se 'keystroke "w" using command down'; sleep 1.2; se 'keystroke "w" using command down'; sleep 1.2; esit "ikisi kapalı" "$(kac)" 0
ct; esit "⇧⌘T son kapananı aynı yerde açar" "$(yer) $(kac) $(fi_ 'get bounds of front Finder window')" "D 1 140, 160, 940, 660"; ct; esit "bir daha: öncekini, son klasörüyle" "$(yer) $(kac)" "Ön 2"; esit "sekme çubuğu açılmaz" "$(se 'count (tab groups of window 1 of process "Finder")')" 0

echo "-- yeni klasör"; N="$Y/T"; mkdir -p "$N/Durağan"; for i in 1 2 3; do echo $i > "$N/t$i.txt"; done; finder_ac "$N"; tus 2; sec t1.txt t2.txt; nac; nyaz "Bodrum 2027"; sleep 1.5; resim 73-yeni; gun 1; se 'key code 36'; sleep 3; esit "⌘esc yeni klasör açar ve taşır" "$(ls "$N" | tr '\n' ' ')$(ls "$N/Bodrum 2027" | tr '\n' ' ')" "Bodrum 2027 Durağan t3.txt t1.txt t2.txt "; esit "ek pencere yok" "$(kac)" 1
cz; esit "⌘Z dosyaları geri getirir" "$(ls "$N" | grep -c '^t')" 3; sec t3.txt; nac; nyaz durag; sleep 1.5; resim 74-var; gun 1 | grep -q '"'"$N/Durağan"' yeşil", "'"$N/durag"'' && iyi "yandaki klasör üstte, yeni en altta" || kotu "sıra: $(gun 1)"; se 'key code 53'; sleep .5
fi_ 'set selection to {}' >/dev/null; se 'key code 53'; nac; nyaz "boyle bir sey yok"; gun 1 | grep -q '\[\]' && iyi "dosya seçili değilse yeni klasör yok" || kotu "seçimsiz: $(gun 1)"; se 'key code 53'; sleep .5
echo m > ~/Desktop/m1.txt; fi_ 'close every window' >/dev/null; sleep 2; fi_ 'select file "m1.txt" of desktop' >/dev/null; sleep .5; nac; nyaz "Masa yeni"; sleep 1; se 'key code 36'; sleep 3; esit "masaüstünde klasör masaüstünde açılır" "$(ls ~/Desktop/"Masa yeni")" m1.txt; rm -rf ~/Desktop/"Masa yeni"

echo "-- klasörü boşalt"; mkdir -p "$Y/B/K/x/y" "$Y/B/K/boş"; echo 1 > "$Y/B/K/a.txt"; echo 2 > "$Y/B/K/x/a.txt"; echo 3 > "$Y/B/K/x/y/şu.txt"; echo ust > "$Y/B/a.txt"; echo h > "$Y/B/K/.gizli"; cp -R "$Y/D/Prog.app" "$Y/B/K/"; oz16() { (cd "$Y/B" && find . -type f ! -name .DS_Store | sort | while read -r f; do echo "$f $(cat "$f")"; done); }; B0=$(oz16); echo "$B0"
soru() { se "tell process \"UserNotificationCenter\" to click button \"$1\" of window 1"; sleep "${2:-4}"; }
finder_ac "$Y/B"; tus 1; /tmp/y16 haber bosalt "$Y/B/K"; sleep 2; resim 75-soru; soru Vazgeç 1; esit "vazgeçince hiçbir şey değişmez" "$(oz16)" "$B0"
/tmp/y16 haber bosalt "$Y/B/K"; sleep 2; soru Çıkar 6; oz16; ls -A "$Y/B" | tr '\n' ' '; esit "hepsi dışarıda, klasör gitti" "$([ -e "$Y/B/K" ] && echo var) $(cat "$Y/B/a.txt") $(cat "$Y/B/a 2.txt") $(cat "$Y/B/a 3.txt") $(cat "$Y/B/şu.txt") $(cat "$Y/B/.gizli")" " ust 1 2 3 h"; diff -r "$Y/D/Prog.app" "$Y/B/Prog.app" >/dev/null && iyi "program bütün kaldı" || kotu "program"; resim 76-bosaldi; son 2
fi_ activate; cz; cz; oz16; esit "iki ⌘Z klasörü ve dosyaları geri getirir" "$(find "$Y/B/K" -type f ! -name .DS_Store ! -path '*.app/*' | wc -l | tr -d ' ') $(ls "$Y/B" | tr '\n' ' ')" "4 a.txt K "
finder_ac "$Y/B"; tus 1; se 'key code 53'; fi_ "select (POSIX file \"$Y/B/K\" as alias)" >/dev/null; sleep .5; read -r X Z < <(osascript -e 'tell application "System Events" to tell process "Finder" to get position of (first group of list 1 of list 1 of scroll area 1 of splitter group 1 of splitter group 1 of window 1 whose value of attribute "AXIdentifier" is "K")' | tr -d ','); cat > /tmp/sag.swift <<'P'
import AppKit
let a = CommandLine.arguments, p = CGPoint(x: Double(a[1])! + 40, y: Double(a[2])! + 40)
for t in [CGEventType.mouseMoved, .rightMouseDown, .rightMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: t == .mouseMoved ? .left : .right)?.post(tap: .cghidEventTap); usleep(90000) }
P
xcrun swiftc /tmp/sag.swift -o /tmp/sag; echo "yer $X $Z"; /tmp/sag "$X" "$Z"; sleep 2; resim 77-menu; se 'keystroke "Klasörü"'; sleep .4; se 'key code 36'; sleep 2; esit "sağ tık menüsünden soru gelir" "$(se 'count windows of process "UserNotificationCenter"')" 1; soru Vazgeç 1
/tmp/y16 haber bosalt "$HOME/Documents"; sleep 1.5; esit "Belgeler boşaltılamaz" "$(se 'count windows of process "UserNotificationCenter"' | grep -c '^[1-9]')" 0

echo "-- kapat, aç"; pkill -x "$E"; sleep 1; for k in filmler gizli; do defaults write $ID $k -bool false; done; open "$U"; sleep 6; se 'keystroke "w" using command down'; finder_ac "$Y"; fi_ 'set bounds of front Finder window to {20, 80, 1010, 640}' >/dev/null; sleep 1; esit "kapatılan düğme gider" "$(/tmp/y16 dugmeler)" "Tüm dosyalar, En yeniler üstte"; pkill -x "$E"; sleep 1; for k in filmler gizli; do defaults write $ID $k -bool true; done; open "$U"; sleep 8; finder_ac "$Y"; fi_ 'set bounds of front Finder window to {20, 80, 1010, 640}' >/dev/null; sleep 1; /tmp/y16 dugmeler; esit "açınca geri gelir" "$(/tmp/y16 dugmeler | tr ',' '\n' | wc -l | tr -d ' ')" 4; resim 78-geri
se "tell process \"$E\" to click menu bar item 1 of menu bar 1" >/dev/null; sleep 1.5; resim 79-liste; se 'key code 53'; sleep .5; son 12; ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "finder" && kotu "çökme raporu var"; fi_ 'close every window' >/dev/null; rm -rf "$Y" "$HOME/Library/Application Support/$E/Aramalar"; finder_ac "$HOME"; se 'keystroke "s" using {command down, option down}'; sleep 1; fi_ 'close every window' >/dev/null
}

nereye_dene() {
# Presses the stop button in Finder's progress window
cat > /tmp/durdur.swift <<'P'
import AppKit
func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
func icinde(_ e: AXUIElement, _ n: Int) -> [AXUIElement] { n < 0 ? [] : [e] + ((al(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []).flatMap { icinde($0, n - 1) } }
let f = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder")[0].processIdentifier)
for w in al(f, kAXWindowsAttribute) as? [AXUIElement] ?? [] where al(w, kAXIdentifierAttribute) as? String == "Progress" {
  for e in icinde(w, 5) where al(e, kAXRoleAttribute) as? String == kAXButtonRole && al(e, kAXSubroleAttribute) == nil { print(AXUIElementPerformAction(e, kAXPressAction as CFString) == .success ? "basıldı" : "basılamadı"); exit(0) }
  print("düğme yok:", icinde(w, 5).map { "\(al($0, kAXRoleAttribute) ?? "-" as CFString)/\(al($0, kAXSubroleAttribute) ?? "-" as CFString)/\(al($0, kAXDescriptionAttribute) ?? "-" as CFString)" })
}
P
xcrun swiftc /tmp/durdur.swift -o /tmp/durdur
# How many folder windows of Finder were ever to be seen at once
cat > /tmp/goz.swift <<'P'
import AppKit
let t = Date(); var cok = 0
while Date().timeIntervalSince(t) < Double(CommandLine.arguments[1])! {
  let l = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []).filter { $0["kCGWindowOwnerName"] as? String == "Finder" && $0["kCGWindowLayer"] as? Int == 0 && (CGRect(dictionaryRepresentation: $0["kCGWindowBounds"] as! NSDictionary)?.height ?? 0) > 180 }
  cok = max(cok, l.count); usleep(3000)
}
print(cok)
P
xcrun swiftc -O /tmp/goz.swift -o /tmp/goz
MB='menu bar item 1 of menu bar 1'; se "tell process \"$E\" to click $MB" >/dev/null; sleep 1.5; resim 2-liste; se 'key code 53'; sleep .5
echo "== Nereye? (⌘esc)"
N="$HOME/N"; mkdir -p "$N" "$HOME/Movies/Videos" "$HOME/Documents/AI Videos" "$HOME/Çalışma"; for i in 1 2 3 4 5 6 7 8 9; do echo $i > "$N/n$i.txt"; done; dd if=/dev/urandom of="$N/buyuk.bin" bs=1m count=900 2>/dev/null; dd if=/dev/urandom of="$N/dev.bin" bs=1m count=60 2>/dev/null; cp Test/video/h264.mkv Test/video/vp9.webm "$N/"
disk() { hdiutil create -size $2 -fs ${3:-APFS} -volname "$1" -type SPARSE "/tmp/$1" >/dev/null; hdiutil attach "/tmp/$1.sparseimage" >/dev/null; }
disk SSD 400g; disk Cubuk 2g; mkdir -p "/Volumes/Cubuk/Cubuk Vidalar"; mkdir -p "/Volumes/SSD/Uzak Videos" "/Volumes/Cubuk/Cubuk Videos"; sudo mdutil -i on / /Volumes/SSD /Volumes/Cubuk >/dev/null
for i in $(seq 1 40); do [ -n "$(mdfind -onlyin /Volumes/SSD 'kMDItemFSName == "Uzak Videos"')" ] && [ -n "$(mdfind 'kMDItemFSName == "AI Videos"')" ] && break; sleep 2; done; mdfind 'kMDItemContentType == "public.folder" && kMDItemFSName == "*videos*"cd' | head -8
sec() { local l=; for f in "$@"; do l="$l,item \"$f\" of front Finder window"; done; fi_ "select {${l#,}}" >/dev/null; sleep .5; }
mkdir -p "$N/etiketli"; fi_ "set label index of (POSIX file \"$N/etiketli\" as alias) to 2" >/dev/null; fi_ "set label index of (POSIX file \"$HOME/Documents/AI Videos\" as alias) to 2" >/dev/null; fi_ "set label index of (POSIX file \"$HOME/Movies/Videos\" as alias) to 5" >/dev/null
finder_ac "$N"; tus 2; O=$(fi_ 'get id of front Finder window')
sec h264.mkv vp9.webm n1.txt; nac; [ "$(npan)" = 1 ] || { echo "alan yok: $(npan)"; sudo sample $(pgrep -x "$E") 2 -file /dev/stdout 2>&1 | grep -A70 "main-thread" | cut -c1-200; }; esit "⌘esc alanı açar" "$(npan)" 1; [ "$(npan)" = 1 ] || { H=1; return; }; resim 41-bos; nyaz vid; for q in $(seq 1 20); do gun 1 | grep -q ": vid" && break; sleep .5; done; echo "ilk arama: $q yarım saniye"; resim 42-vid; gun 2; gun 1 | grep -q "Cubuk" && kotu "çubuk gösteriliyor" || iyi "küçük çubuk gösterilmez"
se 'key code 53'; sleep .5; esit "esc kapatır" "$(npan)" 0; esit "esc hiçbir şey taşımaz" "$(ls "$N" | wc -l | tr -d ' ')" 14
sec n1.txt n2.txt; nac; nyaz "AI vid"; /tmp/goz 4 > /tmp/goz1 & se 'key code 36'; sleep 4.5; esit "aynı diskte ek pencere görünmez" "$(cat /tmp/goz1)" 1; esit "aynı diskte taşır" "$(ls "$HOME/Documents/AI Videos" | tr '\n' ' ')" "n1.txt n2.txt "; ls "$N" | grep -qE 'n[12].txt' && kotu "eskisi kaldı" || iyi "eskisi gitti"
esit "ek pencere kalmaz" "$(kac 2>/dev/null || fi_ 'count Finder windows')" 1; esit "aynı pencere önde" "$(fi_ 'get id of front Finder window')" "$O"; esit "aynı klasör" "$(yer)" N
se 'keystroke "z" using command down'; sleep 2; esit "⌘Z geri getirir" "$(ls "$N" | grep -cE 'n[12].txt')" 2
sec buyuk.bin n3.txt; nac; nyaz uzak; /tmp/goz 6 > /tmp/goz1 & se 'key code 36'; sleep 1.6; resim 43-tasiniyor; sleep 5; esit "SSD'ye taşırken ek pencere görünmez" "$(cat /tmp/goz1)" 1; for i in $(seq 1 90); do [ -e "$N/buyuk.bin" ] || break; sleep 1; done; sleep 1; esit "SSD'ye taşır" "$(ls "/Volumes/SSD/Uzak Videos" | tr '\n' ' ')$(ls "$N" | grep -cE 'buyuk|n3')" "buyuk.bin n3.txt 0"
sec n4.txt; nac; sleep .5; gun 1; gun 1 | grep -q -- '-> \["/Volumes/SSD/Uzak Videos' && iyi "son kullanılan en üstte" || kotu "son kullanılan üstte değil"; se 'key code 36'; sleep 2.5; [ -e "/Volumes/SSD/Uzak Videos/n4.txt" ] && iyi "sadece Enter yeter" || kotu "Enter ile gitmedi"
echo "-- hızlı Enter"; mkdir -p "$HOME/Hizli Yer" "$HOME/Baska Yer"; sleep 8; for k in 1 2 3; do echo h > "$N/h$k.txt"; done; sleep 1; for k in 1 2 3; do sec h$k.txt; se 'key code 53 using command down'; sleep .7; osascript -e 'tell application "System Events"' -e 'keystroke "hizli yer"' -e 'key code 36' -e 'end tell'; for q in $(seq 1 20); do [ -e "$N/h$k.txt" ] || break; sleep .5; done; sleep .5; done; esit "yazıp hemen Enter doğru klasöre gider" "$(ls "$HOME/Hizli Yer" | tr '\n' ' ')" "h1.txt h2.txt h3.txt "
echo eski > "$HOME/Çalışma/n5.txt"; sec n5.txt; nac; nyaz calis; se 'key code 36'; sleep 2.5; resim 44-ayni-isim; esit "aynı isimde kendi yerinde bekler" "$(cat "$HOME/Çalışma/n5.txt") $(cat "$N/n5.txt")" "eski 5"; se 'key code 53'; sleep 1.5; esit "vazgeçince ikisi de durur" "$(cat "$HOME/Çalışma/n5.txt") $(cat "$N/n5.txt")" "eski 5"
fi_ 'close every window' >/dev/null; finder_ac "$N"; mkdir -p "$N/alt"; sleep 1; se 'key code 53'; fi_ 'set selection to {}' >/dev/null; nac; resim 45-git; nyaz "AI vid"; se 'key code 36'; sleep 2; esit "seçim yoksa klasöre gider" "$(yer)" "AI Videos"
echo m > "$HOME/Desktop/masa.txt"; sleep 3; fi_ 'close every window' >/dev/null; fi_ 'select file "masa.txt" of desktop' >/dev/null; sleep .5; W0=$(fi_ 'count Finder windows'); nac; nyaz uzak; se 'key code 36'; sleep 3; [ -e "/Volumes/SSD/Uzak Videos/masa.txt" ] && [ ! -e "$HOME/Desktop/masa.txt" ] && iyi "masaüstünden taşır" || kotu "masaüstünden taşımadı"; esit "masaüstünde pencere kalmaz" "$(fi_ 'count Finder windows')" "$W0"
echo "-- hiçbir şey kaybolmaz"; pgrep -x Finder >/dev/null; finder_ac "$N"; tus 2
mkdir -p "$N/Klasör/alt"; for i in 1 2 3; do dd if=/dev/urandom of="$N/Klasör/alt/d$i" bs=1m count=20 2>/dev/null; done; dd if=/dev/urandom of="$N/film.bin" bs=1m count=700 2>/dev/null; oz() { (cd "$1" && find "Klasör" film.bin -type f ! -name .DS_Store -exec md5 -r {} + | sort); }; oz "$N" > /tmp/oz1; sleep 1
sec "Klasör" film.bin; nac; nyaz uzak; se 'key code 36'; gun 2; for i in $(seq 1 90); do [ -e "$N/film.bin" ] || [ -e "$N/Klasör" ] || break; sleep 1; done; sleep 1; oz "/Volumes/SSD/Uzak Videos" > /tmp/oz2; cmp -s /tmp/oz1 /tmp/oz2 && [ "$(wc -l < /tmp/oz2 | tr -d ' ')" = 4 ] && iyi "taşınan her dosya bire bir aynı" || kotu "dosyalar aynı değil: $(wc -l < /tmp/oz2)"
dd if=/dev/urandom of="$N/yarim.bin" bs=1m count=4000 2>/dev/null; Y1=$(md5 -q "$N/yarim.bin"); sleep 1; sec yarim.bin; nac; nyaz uzak; se 'key code 36'
for i in $(seq 1 60); do R=$(/tmp/durdur 2>&1); [ "$R" = basıldı ] && break; sleep .2; done; echo "durdur: $R"; [ "$R" = basıldı ] && iyi "taşıma yarıda durduruldu" || kotu "durdurma denenemedi"; resim 49-durdur; sleep 4; resim 49-durduruldu; ls -la "/Volumes/SSD/Uzak Videos" | grep yarim; for q in $(seq 1 10); do gun 2 | grep -q "nereye: durduruldu" && break; sleep 1; done; gun 2 | grep -q "nereye: durduruldu" && iyi "elle durdurunca uyarı yok" || kotu "durdurma: $(gun 1)"
esit "yarıda durdurunca dosya yerinde ve sağlam" "$(md5 -q "$N/yarim.bin")" "$Y1"; ls -la "/Volumes/SSD/Uzak Videos" | grep yarim; rm -f "/Volumes/SSD/Uzak Videos/yarim.bin"; se 'key code 53'
sec yarim.bin; nac; nyaz uzak; se 'key code 36'; sleep 2.5; ls "/Volumes/SSD/Uzak Videos" | grep yarim; hdiutil detach -force /Volumes/SSD | tail -1; sleep 5; for q in $(seq 1 30); do grep -q "yarım kaldı" ~/Library/Logs/"$E.log" && break; sleep 2; done; resim 49-cekildi; gun 2; killall UserNotificationCenter; esit "SSD yarıda çekilirse dosya yerinde ve sağlam" "$(md5 -q "$N/yarim.bin")" "$Y1"; se 'key code 36'; sleep 1; rm -f "$N/yarim.bin"; hdiutil attach /tmp/SSD.sparseimage >/dev/null; sleep 2
echo "-- ⌘Z, exFAT, çok dosya"; finder_ac "$N"; tus 2; mkdir -p "/Volumes/SSD/Uzak Videos"; echo z > "$N/z.txt"; sleep 1; sec z.txt; nac; nyaz uzak; se 'key code 36'; sleep 4; esit "SSD'ye gitti" "$(ls "$N" | grep -c '^z.txt')$(ls "/Volumes/SSD/Uzak Videos" | grep -c '^z.txt')" 01; se 'keystroke "z" using command down'; sleep 4; [ -e "$N/z.txt" ] && iyi "⌘Z SSD'den geri getirir" || kotu "⌘Z SSD'den geri getirmedi"
disk FAT 300g ExFAT; mkdir -p "/Volumes/FAT/Fat Yer"; mkdir -p "$N/Çok/a/b"; for i in $(seq 1 400); do echo $i > "$N/Çok/a/b/d$i ş.txt"; done; ln -s a/b "$N/Çok/bağ"; (cd "$N" && find "Çok" -type f ! -name .DS_Store -exec md5 -r {} + | sort) > /tmp/oz1; sleep 1; sec "Çok"; nac; nyaz "fat yer"; se 'key code 36'; for i in $(seq 1 60); do [ -e "$N/Çok" ] || break; sleep 1; done; gun 2; (cd "/Volumes/FAT/Fat Yer" && find "Çok" -type f ! -name .DS_Store ! -name '._*' -exec md5 -r {} + | sort) > /tmp/oz2; diff /tmp/oz1 /tmp/oz2 | head -3 | xxd | head -12; for q in 1 2; do python3 -c "import unicodedata,sys;print(*sorted(unicodedata.normalize('NFC',l.strip()) for l in open(sys.argv[1],encoding='utf8')),sep=chr(10))" /tmp/oz$q > /tmp/on$q; done; cmp /tmp/on1 /tmp/on2 && [ "$(wc -l < /tmp/on2 | tr -d ' ')" = 400 ] && iyi "400 dosya exFAT'a bire bir" || kotu "exFAT: $(wc -l < /tmp/oz2)"; ls "$N" | grep -q Çok && { kotu "aslı kaldı"; find "$N/Çok"; } || iyi "aslı gitti"; hdiutil detach -force /Volumes/FAT >/dev/null
echo "-- dolu disk"; echo "SSD boş: $(df -m /Volumes/SSD | tail -1 | awk '{print $4}') MB, Mac boş: $(df -m / | tail -1 | awk '{print $4}') MB"
hdiutil detach /Volumes/Cubuk >/dev/null; disk Dolu 400g HFS+; mkdir "/Volumes/Dolu/Dolu Videos"; sudo mdutil -i on /Volumes/Dolu >/dev/null; df -h /Volumes/Dolu | tail -1
finder_ac "$N"; mkfile -n 600g "$N/dev30.bin"; sleep 1; sec dev30.bin; for i in $(seq 1 20); do [ -n "$(mdfind -onlyin /Volumes/Dolu 'kMDItemFSName == "Dolu Videos"')" ] && break; sleep 2; done; nac; nyaz videos; for q in $(seq 1 20); do gun 1 | grep -q ": videos" && break; sleep .5; done; resim 46-kirmizi; gun 1; gun 1 | grep -q 'Dolu Videos kırmızı' && iyi "dolu disk kırmızı" || kotu "dolu disk kırmızı değil"; gun 1 | grep -q 'AI Videos yeşil' && iyi "yer olan yeşil" || kotu "yeşil yok"
nyaz " dolu"; se 'key code 36'; sleep 1.5; esit "kırmızıya Enter taşımaz" "$(npan) $(ls "$N" | grep -c dev30)" "1 1"; resim 47-kirmizi; se 'key code 53'; rm -f "$N/dev30.bin"
sec n6.txt; se "tell process \"$E\" to click $MB" >/dev/null; sleep 1.5; resim 48-liste; se 'key code 53'; sleep .5; grep -vE 'nereye|görünüm|son klas' ~/Library/Logs/"$E.log" | tail -5; ls ~/Library/Logs/DiagnosticReports | grep -i finder
fi_ 'close every window' >/dev/null; for v in SSD Dolu; do hdiutil detach -force /Volumes/$v >/dev/null; done; rm -rf "$N"
}
if [[ $AD == *"[nereye]"* || $AD == *"[1.6]"* || $AD == *"[medya]"* ]]; then
  # No restart of Finder here: the Intel Macs don't get over it. That is why the folder sizes stay off.
  defaults write $ID ayrinti -bool true; defaults write $ID boyut -bool false
  tcc kTCCServiceAccessibility; tcc kTCCServiceAppleEvents 0 com.apple.finder; for k in RemovableVolumes DesktopFolder DocumentsFolder DownloadsFolder; do tcc kTCCServiceSystemPolicy$k; done; sudo pkill tccd; sleep 1; finder_hazir; open "$U"; sleep 6
  [[ $AD == *"[nereye]"* ]] && nereye_dene; [[ $AD == *"[1.6]"* ]] && yenilik_dene; [[ $AD == *"[medya]"* ]] && medya_dene; [ $H = 0 ] && echo "SONUÇ: hepsi iyi" || echo "SONUÇ: hata var"; exit
fi
defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true; defaults write $ID ayrinti -bool true; finder_yeni
echo "== Finder tek başına (karşılaştırma)"
finder_ac "$HOME/Kiyas"; tus 1; gir Resimler; tus 2; cik; tus 1; gir Resimler; echo "Finder kendi başına Resimler'i böyle açıyor: $(bicim)"; cik

for k in 1 2 3 4 5 _de _tr; do mkdir -p "$KENDI/k$k/dolu"; dd if=/dev/urandom of="$KENDI/k$k/dolu/x" bs=1m count=3 2>/dev/null; done; finder_ac "$KENDI"; fi_ 'set current view of front Finder window to list view' >/dev/null
for k in /k1 /k2 /k3 /k4 /k5 /k_de /k_tr ""; do fi_ "set target of front Finder window to (POSIX file \"$KENDI$k\" as alias)" >/dev/null; sleep .8; fi_ 'set text size of list view options of front Finder window to 12' >/dev/null; sleep .5; done; sleep 3; fi_ 'close every window'; F1=$(pgrep -x Finder)
echo "== İlk açılış, izinler yokken"
open "$U"; sleep 12; pgrep -x "$E" >/dev/null && iyi "çalışıyor" || kotu "çalışmıyor"; resim 1-izinsiz; pencere 1-pencere
tcc kTCCServiceAccessibility; tcc kTCCServiceAppleEvents 0 com.apple.finder; for k in RemovableVolumes DesktopFolder DocumentsFolder DownloadsFolder; do tcc kTCCServiceSystemPolicy$k; done; sudo pkill tccd; sleep 1
pkill -x "$E"; sleep 1; finder_hazir; fi_ "open (POSIX file \"$T/Yazilar\" as alias)" >/dev/null; sleep 1; open "$U"; sleep 8; finder_hazir; F2=$(pgrep -x Finder); [ -n "$(pgrep -x CoreServicesUIAgent)" ] && { resim 2-uyari; ps -axo etime,command | grep "[C]oreServicesUIAgent"; killall CoreServicesUIAgent; }; ps -axo pid,lstart,command | grep "MacOS/Finder$" | head -3;  [ -n "$F2" ] && [ "$F1" != "$F2" ] && iyi "Finder bir kere yeniden açıldı" || kotu "Finder: $F1 $F2"; esit "genel boyut ayarı" "$(defaults read com.apple.finder StandardViewSettings | grep -c 'calculateAllSizes = 1')" 2; esit "açık pencere geri geldi" "$(yer)" Yazilar; resim 2-izinli; pencere 2-pencere
[[ $AD == *"[once16]"* ]] && yenilik_dene
[[ $AD == *"[once]"* ]] && nereye_dene
[[ $AD == *"["* ]] || { medya_dene; yenilik_dene; nereye_dene; }

# How long Finder needs until a new file on the desktop has its place: with the videos, without them, and without the app
if [[ $AD == *"[hiz]"* ]]; then
  cat > /tmp/olc.py <<'P'
import subprocess, sys, time, os
sure = []
for i in range(8):
    ad = f"olc {sys.argv[1]} {i}." + ["txt", "png", "mp4", "jpg"][i % 4]
    open(os.path.expanduser("~/Desktop/" + ad), "w").write("x"); t = time.time()
    while time.time() - t < 20:
        r = subprocess.run(["osascript", "-e", f'tell application "Finder" to get desktop position of item "{ad}" of desktop'], capture_output=True, text=True).stdout.strip()
        if r and r != "-1, -1": break
        time.sleep(.1)
    sure.append(round(time.time() - t, 1)); time.sleep(3)
print("ÖLÇÜM", sys.argv[1], sure)
P
  for t in 1 2; do
    pgrep -x "$E" >/dev/null || { open "$U"; sleep 8; se "keystroke \"w\" using command down"; }
    for k in resim film; do pluginkit -e use -i $ID.$k; done; sleep 2; python3 /tmp/olc.py "video-acik-$t"; rm -f ~/Desktop/olc*; sleep 3
    for k in resim film; do pluginkit -e ignore -i $ID.$k; done; sleep 2; python3 /tmp/olc.py "video-kapali-$t"; rm -f ~/Desktop/olc*; sleep 3
    pkill -x "$E"; sleep 2; python3 /tmp/olc.py "uygulama-yok-$t"; rm -f ~/Desktop/olc*; sleep 3
  done; exit
fi
[[ $AD == *"[masa]"* || $AD == *"[uc]"* || $AD == *"[film]"* ]] || taze "ilk açılış"
if [[ $AD != *"[masa]"* && $AD != *"[yeni]"* && $AD != *"[ara]"* && $AD != *"[uc]"* && $AD != *"[film]"* ]]; then
echo "== Görünümü hatırlama"
finder_ac "$T"; tus 1
gir Resimler; tus 2; esit "Resimler liste yapıldı" "$(bicim)" "list view"; cik
tus 1; gir Yazilar; tus 1; fi_ 'set icon size of icon view options of front Finder window to 96' >/dev/null; sleep .8; se 'key code 53'; sleep 1.2; cik
echo "defter:"; sleep 1; cat "$D"
gir Resimler; esit "Resimler yine liste" "$(bicim)" "list view"; cik
gir Yazilar; esit "Yazilar yine simge" "$(bicim)" "icon view"; esit "Yazilar simge boyutu" "$(boy)" 96; cik
tus 2; gir Ucuncu; echo "Hiç seçilmeyen klasör: $(bicim)"; grep -q Ucuncu "$D" && kotu "Üçüncü kaydedilmiş" || iyi "Üçüncü kaydedilmedi"; cik
gir Resimler .9; esit "hızlı girişte de liste" "$(bicim)" "list view"; resim 3-liste; cik
for i in 1 2 3; do gir Yazilar; [ "$(bicim)" = "icon view" ] || kotu "tur $i Yazilar"; cik; gir Resimler; [ "$(bicim)" = "list view" ] || kotu "tur $i Resimler"; cik; done
fi_ "open (POSIX file \"$T/Yazilar\" as alias)" >/dev/null; sleep 2; esit "yeni pencerede de simge" "$(bicim)" "icon view"; resim 4-simge

taze "görünümden sonra"
echo "== Yeniden başlatınca"
pkill -x "$E"; sleep 1; open "$U"; sleep 3; se "keystroke \"w\" using command down"; finder_ac "$T"; tus 1; gir Resimler; esit "yeniden başlatınca liste" "$(bicim)" "list view"
sudo sfltool dumpbtm 2>/dev/null | grep -B4 -A6 'local.finderusta' | grep -E 'Name|Type|Disposition|Identifier' | head -8
fi_ 'open (POSIX file "/Applications" as alias)' >/dev/null; sleep 2; fi_ 'set current view of front Finder window to icon view' >/dev/null; fi_ "select (POSIX file \"$U\" as alias)" >/dev/null; sleep 5; resim 5-simge
fi
if [[ $AD != *"[masa]"* ]]; then
cat > /tmp/fare.swift <<'P'
import AppKit
let a = CommandLine.arguments, p = CGPoint(x: Double(a[1])!, y: Double(a[2])!), n = Int(a[3])!, q = a.count > 5 ? CGPoint(x: Double(a[4])!, y: Double(a[5])!) : p
func at(_ t: CGEventType, _ y: CGPoint, _ i: Int) { let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: y, mouseButton: .left)!; e.setIntegerValueField(.mouseEventClickState, value: Int64(i)); e.post(tap: .cghidEventTap); usleep(45000) }
at(.mouseMoved, p, 0)
for i in 1...n { at(.leftMouseDown, p, i); if i == n, q != p { for k in 1...5 { at(.leftMouseDragged, CGPoint(x: p.x + (q.x - p.x) * CGFloat(k) / 5, y: p.y + (q.y - p.y) * CGFloat(k) / 5), i) } }; at(.leftMouseUp, i == n ? q : p, i) }
P
xcrun swiftc /tmp/fare.swift -o /tmp/fare; fare() { /tmp/fare "$@"; sleep 1.4; }
alan() { fi_ 'get bounds of front Finder window'; }
kac() { fi_ 'get count of Finder windows'; }
git_() { fi_ "set target of front Finder window to (POSIX file \"$1\" as alias)" >/dev/null; sleep 1.2; }
kapat() { se 'keystroke "w" using {command down, option down}'; sleep 2.2; }
gorunum() { fi_ "set current view of front Finder window to $1" >/dev/null; sleep 1; }
taze "yeniden başlayınca"
if [[ $AD != *"[ara]"* && $AD != *"[uc]"* && $AD != *"[film]"* ]]; then
echo "== Pencereyi Finder kendisi hatırlar"
fi_ activate; fi_ 'close every window'; sleep 1; fi_ "open (POSIX file \"$T/Yazilar\" as alias)" >/dev/null; sleep 1.5; fi_ 'set bounds of front Finder window to {140, 120, 760, 540}' >/dev/null; sleep 1; fi_ 'close every window'; sleep 1.5
fi_ "open (POSIX file \"$T/Yazilar\" as alias)" >/dev/null; sleep 1.5; esit "klasör bırakıldığı yerde ve boyda açılır" "$(alan)" "140, 120, 760, 540"; fi_ 'close every window'; sleep 1.5; se 'keystroke "n" using command down'; sleep 1.5; esit "yeni pencere de" "$(yer) $(alan)" "Yazilar 140, 120, 760, 540"; fi_ 'close every window'
taze "pencerelerden sonra"
echo "== Son klasörden devam"
fi_ "open (POSIX file \"$T\" as alias)" >/dev/null; sleep 1.5; git_ "$T/Yazilar"; se 'keystroke "n" using command down'; sleep 1.5; esit "yeni pencere son klasörde" "$(yer)" Yazilar
git_ "$T/Resimler"; kapat; esit "hepsi kapandı" "$(kac)" 0; se 'keystroke "n" using command down'; sleep 1.5; esit "iki pencere birden kapandı: öndeki" "$(yer)" Resimler
se 'keystroke "n" using command down'; sleep 1.5; git_ "$T/Ucuncu"; se 'keystroke "w" using command down'; sleep 3; se 'keystroke "w" using command down'; sleep 2; se 'keystroke "n" using command down'; sleep 1.5; esit "teker teker kapandı: son kapanan" "$(yer)" Resimler
git_ "$T/Yazilar"; kapat; pkill -x "$E"; sleep 1; open "$U"; sleep 3; se 'keystroke "w" using command down'; fi_ activate; se 'keystroke "n" using command down'; sleep 1.5; esit "uygulama yeniden başlayınca da" "$(yer)" Yazilar
mkdir -p "$T/Silinecek"; git_ "$T/Silinecek"; kapat; rm -rf "$T/Silinecek"; se 'keystroke "n" using command down'; sleep 1.8; esit "son klasör silinmişse yine pencere açılır" "$(kac)" 1; echo "silinmiş klasörden sonra: $(yer)"; resim 16-silinmis
hdiutil create -size 20m -fs HFS+ -volname "GECICI" /tmp/g.dmg >/dev/null; hdiutil attach /tmp/g.dmg | tail -1; sleep 2; git_ /Volumes/GECICI; esit "diskte" "$(yer)" GECICI; kapat; hdiutil detach /Volumes/GECICI >/dev/null; sleep 2; se 'keystroke "n" using command down'; sleep 1.8; esit "disk çıkınca yine pencere açılır" "$(kac)" 1; echo "diskten sonra: $(yer)"; defaults read com.apple.finder NewWindowTarget 2>&1 | tail -1
git_ "$T"; pkill -x "$E"; sleep 1; defaults write $ID son -bool false; open "$U"; sleep 3; defaults read com.apple.finder NewWindowTarget >/dev/null 2>&1 && kotu "eski ayar geri gelmedi" || iyi "kapatınca Finder'ın kendi ayarı geri gelir"
pkill -x "$E"; sleep 1; defaults write $ID son -bool true; open "$U"; sleep 3; se 'keystroke "w" using command down'

fi
[[ $AD == *"[gor]"* ]] && { grep boyut ~/Library/Logs/"$E.log" | cut -c1-300; exit; }
if [[ $AD != *"[uc]"* && $AD != *"[film]"* ]]; then
echo "== Klasör boyutu"
osascript -e 'tell application "System Events" to tell process "Finder" to get {title, subrole, value of attribute "AXIdentifier"} of every window'; pgrep -lx "$E"; defaults read $ID | grep -E "kes|boyut|etkin"; tail -5 ~/Library/Logs/"$E.log"
fi_ activate; fi_ 'close every window'; mkdir -p "$HOME/Yepyeni"/{a,b}; dd if=/dev/urandom of="$HOME/Yepyeni/a/x" bs=1m count=3 2>/dev/null; finder_ac "$HOME/Yepyeni"; tus 2; sleep 4; esit "yeni klasörde iki boyut" "$(boylar Yepyeni)" 2; resim 17-boyut
finder_ac "$KENDI"; tus 2; sleep 4; esit "kendi ayarı olan klasörde de" "$(boylar Kendi)" 7; resim 18-boyut-kendi
osascript -e 'tell application "System Events" to tell process "Finder" to get {role, value} of every UI element of every UI element of row 2 of outline 1 of scroll area 1 of splitter group 1 of splitter group 1 of window 1'
for k in 1 2 3; do gir k$k 3.2; esit "k$k içinde boyut" "$(boylar k$k)" 1; esit "k$k liste" "$(bicim)" "list view"; cik; done; gir k3 3; esit "ikinci girişte hemen" "$(boylar k3)" 1; cik
gir k4 .8; se 'keystroke "a" using command down'; sleep 3; esit "bir şey seçiliyse seçim durur" "$(fi_ 'get count of (get selection)')" 1; cik; gir k4 5; esit "o klasör sonraki girişte" "$(boylar k4)" 1; cik; grep -c ' boyut /' ~/Library/Logs/"$E.log"
cat > /tmp/p.swift <<'P'
import AppKit
func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
func hepsi(_ e: AXUIElement, _ d: Int = 0) -> [AXUIElement] { d > 6 ? [] : [e] + (al(e, "AXChildren") as? [AXUIElement] ?? []).flatMap { hepsi($0, d + 1) } }
let f = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder")[0].processIdentifier)
print((al(f, "AXWindows") as? [AXUIElement] ?? []).filter { al($0, "AXSubrole") as? String == "AXSystemFloatingWindow" }.map { hepsi($0).filter { al($0, "AXRole") as? String == "AXCheckBox" }.count }.first ?? 0)
P
xcrun swiftc /tmp/p.swift -o /tmp/p
se 'keystroke "j" using command down'; sleep 1.5; esit "⌘J listede doğru sayfayı gösterir" "$(/tmp/p)" 17; resim 18-panel; se 'keystroke "j" using command down'; sleep .8; gir k3; se 'keystroke "j" using command down'; sleep 1.5; esit "bir klasör içeride de" "$(/tmp/p)" 17; se 'keystroke "j" using command down'; sleep .8
for d in de tr; do defaults write com.apple.finder AppleLanguages -array $d; finder_yeni; fi_ activate; finder_ac "$KENDI/k_$d"; tus 2; sleep 3; esit "Finder dili $d" "$(boylar k_$d)" 1; resim 19-dil-$d; done
defaults delete com.apple.finder AppleLanguages; finder_yeni; fi_ activate
fi

if [[ $AD != *"[ara]"* && $AD != *"[uc]"* && $AD != *"[film]"* ]]; then
echo "-- günlük"; tail -60 ~/Library/Logs/"$E.log" | grep -v "son klasör" | cut -c12-300; echo "== Çift tıkla, üst klasöre çık"
ust() { finder_ac "$T/Resimler"; gorunum "$1"; }
ust "icon view"; fare 850 520 1; esit "tek tık: kalır" "$(yer)" Resimler; fare 850 520 2; esit "simge görünümünde boş yere çift tık" "$(yer)" Deneme; resim 20-ust; fare 850 520 2; esit "bir daha: bir üst daha" "$(yer)" "$(basename "$HOME")"
ust "list view"; fare 600 500 2; esit "listede" "$(yer)" Deneme; ust "list view"; fare 600 147 2; esit "liste başlığında değil" "$(yer)" Resimler
ust "column view"; fare 850 520 2; [ "$(yer)" != Resimler ] && iyi "sütunlarda ($(yer))" || kotu "sütunlarda"
ust "icon view"; fare 850 520 2 700 430; esit "çerçeve çizince değil" "$(yer)" Resimler; fare 170 95 2; esit "başlıkta değil" "$(yer)" Resimler; fi_ 'set bounds of front Finder window to {60, 80, 900, 560}' >/dev/null
git_ "$T"; gorunum "icon view"; P=$(osascript -e 'tell application "Finder" to get position of item "Yazilar" of target of front Finder window'); echo "Yazilar: $P"; read -r X Y < <(osascript -e 'tell application "System Events" to tell process "Finder" to get position of (first group of list 1 of list 1 of scroll area 1 of splitter group 1 of splitter group 1 of window 1 whose value of attribute "AXIdentifier" is "Yazilar")' | tr -d ','); echo "ekranda: $X $Y"
[ -n "$Y" ] && { fare $((X+40)) $((Y+40)) 2; esit "klasöre çift tık yine içeri girer" "$(yer)" Yazilar; }
W=$(kac); fare 512 650 2; esit "masaüstünde hiçbir şey" "$(yer) $(kac)" "$(yer) $W"

fi
if [[ $AD != *"[uc]"* && $AD != *"[film]"* ]]; then
echo "== Kes ve taşı"
osascript -e 'tell application "System Events" to tell process "Finder" to get {title, subrole, value of attribute "AXIdentifier"} of every window'; fi_ 'get name of every window'
mkdir -p "$T"/{x1/kl,x2}; echo bir > "$T/x1/bir.txt"; echo iki > "$T/x1/iki.txt"; echo uc > "$T/x1/uc.txt"; echo ic > "$T/x1/kl/ic.txt"
sec() { git_ "$(dirname "$1")"; fi_ "select (POSIX file \"$1\" as alias)" >/dev/null; sleep .5; }
tus() { se "keystroke \"$1\" using command down"; sleep 2; }
liste() { (cd "$T" && find x1 x2 -name '[!.]*' | sort | tr '\n' ' '); }
finder_ac "$T/x1"; gorunum "icon view"; sec "$T/x1/bir.txt"; resim 21-sec; tus x; git_ "$T/x2"; tus v; sleep 1; resim 22-tasi;  esit "⌘X ⌘V taşır" "$(liste)" "x1 x1/iki.txt x1/kl x1/kl/ic.txt x1/uc.txt x2 x2/bir.txt "
tus v; esit "ikinci ⌘V bir şey yapmaz" "$(liste)" "x1 x1/iki.txt x1/kl x1/kl/ic.txt x1/uc.txt x2 x2/bir.txt "
if [[ $AD == *"[kes]"* ]]; then for i in $(seq 1 14); do echo $i > "$T/x1/s$i.txt"; sec "$T/x1/s$i.txt"; tus x; git_ "$T/x2"; tus v; [ -e "$T/x1/s$i.txt" ] && kotu "tur $i"; done; ps -axo etime,command | grep -i "usta\|mdimport\|osascript" | cut -c1-150; grep "kes:\|odak" ~/Library/Logs/"$E.log" | tail -60 | cut -c12-200; exit; fi
sec "$T/x1/iki.txt"; tus c; git_ "$T/x2"; tus v; esit "⌘C ⌘V yine kopyalar" "$(ls "$T/x1/iki.txt" "$T/x2/iki.txt" | wc -l | tr -d ' ')" 2
sec "$T/x1/uc.txt"; tus x; sec "$T/x1/iki.txt"; tus c; rm "$T/x2/iki.txt"; git_ "$T/x2"; tus v; esit "sonra başka şey kopyalanınca kopyalar" "$(ls "$T/x1/uc.txt" "$T/x1/iki.txt" "$T/x2/iki.txt" | wc -l | tr -d ' ')" 3
sec "$T/x1/kl"; tus x; git_ "$T/x2"; tus v; esit "klasör de taşınır" "$(ls "$T/x2/kl"; ls "$T/x1" | tr '\n' ' ')" "ic.txt
iki.txt uc.txt "
sec "$T/x1/uc.txt"; se 'key code 36'; sleep .6; tus x; se 'keystroke "a"'; tus v; se 'key code 36'; sleep 1; esit "ad yazarken ⌘X yazıyı keser" "$(ls "$T/x1" | tr '\n' ' ')" "auc.txt iki.txt "
sec "$T/x1/auc.txt"; tus x; fi_ 'set selection to {}' >/dev/null; sleep .4; tus v; esit "aynı klasörde ⌘V: dosya durur" "$(ls "$T/x1" | tr '\n' ' ')" "auc.txt iki.txt "
sec "$T/x1/auc.txt"; tus x; [ -f "$T/x1/auc.txt" ] && iyi "yapıştırana kadar dosya yerinde" || kotu "kesince kayboldu"; fi_ 'close every window'; se 'key code 53'
fi_ "select (POSIX file \"$T/x1/iki.txt\" as alias)" >/dev/null; sleep 1; tus x; fi_ 'close every window'; sleep .5; fare 512 400 1; tus v; sleep 1; esit "masaüstüne taşınır" "$(ls "$T/x1" | tr '\n' ' ')$(ls "$HOME/Desktop" | tr '\n' ' ')" "auc.txt iki.txt "; rm -f "$HOME/Desktop/iki.txt"; sleep 1
fi
if [[ $AD != *"[ara]"* && $AD != *"[film]"* ]]; then
sed 's/\.leftMouseDown/.rightMouseDown/; s/\.leftMouseUp/.rightMouseUp/; s/mouseButton: .left/mouseButton: .right/' /tmp/fare.swift > /tmp/sag.swift; xcrun swiftc /tmp/sag.swift -o /tmp/sag
sagtik() { /tmp/sag "$1" "$2" 1; sleep 2; }
menuden() { se 'keystroke "Yeni TXT"'; sleep .4; se 'key code 36'; sleep "${1:-1.6}"; }
echo "== Sağ tıkla yeni TXT"
pluginkit -m -i $ID.menu; [[ "$(pluginkit -m -i $ID.menu)" == +* ]] && iyi "menü eki açık" || kotu "menü eki kapalı"
mkdir -p "$T/t"; fi_ activate; finder_ac "$T/t"; tus 1; sagtik 700 450; resim 23-sagtik; menuden
ilk_txt=$(ls "$T/t" | head -1)
txt_ad=${ilk_txt%.txt}
esit "boş dosya oluştu" "$(stat -f %z "$T/t/$ilk_txt")" 0
esit "uzantı" "${ilk_txt##*.}" txt
esit "ad düzenleme başlamadı" "$(se 'tell process "Finder" to get role of (value of attribute "AXFocusedUIElement")' | grep -c '^AXTextField$')" 0
resim 24-yeni-txt
for i in 2 3; do sagtik 700 450; menuden; esit "numaralı TXT $i" "$(stat -f %z "$T/t/$txt_ad $i.txt")" 0; done
tus 2; sagtik 400 180; resim 23-dosyada; menuden 2; esit "dosyanın üstünde de" "$(ls "$T/t" | wc -l | tr -d ' ')" 4
fi_ 'close every window'; sleep 1
masa_txt="$HOME/Desktop/$ilk_txt"
if [ -n "$txt_ad" ] && [ ! -e "$masa_txt" ]; then
  sagtik 400 600; menuden 3
  esit "masaüstünde" "$(stat -f %z "$masa_txt")" 0
  resim 25-masada; esit "masaüstü için pencere açılmaz" "$(kac)" 0
  if [ -f "$masa_txt" ] && [ ! -s "$masa_txt" ]; then rm -f "$masa_txt"; fi
fi

echo "== Aynı isimli klasörleri birleştir"
hazir() { rm -rf "$T/b1" "$T/b2"; mkdir -p "$T"/{b1/Ayni/alt,b2/Ayni/alt,b2/hedef/Ayni}; echo 1 > "$T/b1/Ayni/bir.txt"; echo 2 > "$T/b2/Ayni/iki.txt"; echo a > "$T/b1/Ayni/alt/a.txt"; echo b > "$T/b2/Ayni/alt/b.txt"; }
ayni() { echo gelen > "$T/b1/Ayni/$1"; echo duran > "$T/b2/Ayni/$1"; }
ic() { (cd "$1" 2>/dev/null && find . -type f ! -name '.*' | LC_ALL=C sort | while read -r f; do echo -n "${f#./}=$(cat "$f") "; done); }
iki() { fi_ activate; fi_ 'close every window' >/dev/null; sleep .4; for x in b1 b2; do fi_ "open (POSIX file \"$T/$x\" as alias)" >/dev/null; sleep 1; [ $x = b1 ] && b="{20, 40, 510, 420}" || b="{514, 40, 1010, 420}"; fi_ "set bounds of front Finder window to $b" >/dev/null; fi_ 'set sidebar width of front Finder window to 0' >/dev/null; fi_ "set current view of front Finder window to icon view" >/dev/null; sleep .5; done; }
nere() { osascript -e "tell application \"System Events\" to tell process \"Finder\"" -e "repeat with g in (every group of list 1 of list 1 of scroll area 1 of splitter group 1 of splitter group 1 of (first window whose name is \"$2\"))" -e "if value of attribute \"AXIdentifier\" of g is \"$1\" then return position of g" -e "end repeat" -e "end tell" 2>&1 | tr -d ','; }
cat > /tmp/tasi.swift <<'P'
import AppKit
let a = CommandLine.arguments, p = CGPoint(x: Double(a[1])!, y: Double(a[2])!), q = CGPoint(x: Double(a[3])!, y: Double(a[4])!)
func at(_ t: CGEventType, _ y: CGPoint) { let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: y, mouseButton: .left)!; e.setIntegerValueField(.mouseEventClickState, value: 1); if a.count > 5 { e.flags = .maskAlternate }; e.post(tap: .cghidEventTap); usleep(40000) }
at(.mouseMoved, p); at(.leftMouseDown, p); usleep(300000)
for k in 1...20 { at(.leftMouseDragged, CGPoint(x: p.x + (q.x - p.x) * CGFloat(k) / 20, y: p.y + (q.y - p.y) * CGFloat(k) / 20)) }
usleep(400000); at(.leftMouseUp, q)
P
xcrun swiftc /tmp/tasi.swift -o /tmp/tasi
sur() { local X Y; read -r X Y < <(nere "$1" b1); [[ "$X" =~ ^[0-9]+$ ]] || { kotu "$1 ekranda bulunamadı: $X $Y"; return; }; /tmp/tasi $((X+45)) $((Y+40)) "${2:-800}" "${3:-380}" $4; sleep 2.5; }
soru() { osascript -e 'tell application "System Events" to tell process "Finder" to get value of static text 1 of scroll area 1 of (first window whose value of attribute "AXIdentifier" is "Progress")' 2>/dev/null; }
sorusuz() { [ -z "$(soru)" ] && iyi "$1: Finder'ın sorusu kalmadı" || { kotu "$1: soru duruyor: $(soru)"; resim "soru-$RANDOM"; fi_ 'activate'; osascript -e 'tell application "System Events" to tell process "Finder" to click button "Stop" of scroll area 1 of (first window whose value of attribute "AXIdentifier" is "Progress")' >/dev/null 2>&1; sleep 1; }; }
bizim() { osascript -e "tell application \"System Events\" to tell process \"$E\" to get {name of every button, value of every static text} of window 1" 2>&1 | cut -c1-400; }
bas() { osascript -e "tell application \"System Events\" to tell process \"$E\" to click button \"$1\" of window 1" >/dev/null 2>&1 || kotu "$1 düğmesi yok: $(bizim)"; sleep 1.5; }
hepsine() { osascript -e "tell application \"System Events\" to tell process \"$E\" to click checkbox 1 of window 1" >/dev/null 2>&1; sleep .3; }
secb() { fi_ "set target of front Finder window to (POSIX file \"$(dirname "$1")\" as alias)" >/dev/null; sleep 1; fi_ "select (POSIX file \"$1\" as alias)" >/dev/null; sleep .6; }
BR="alt/a.txt=a alt/b.txt=b bir.txt=1 iki.txt=2 "
hazir; iki; sur Ayni; sorusuz "taşı"; esit "içleri birleşti" "$(ic "$T/b2/Ayni")" "$BR"; [ -e "$T/b1/Ayni" ] && kotu "eski klasör duruyor" || iyi "eski klasör gitti"; resim 26-birlesti
hazir; ayni ayni.txt; iki; sur Ayni; resim 27-soru; bizim; bas "İkisini de tut"; esit "ikisini de tut" "$(ic "$T/b2/Ayni")" "alt/a.txt=a alt/b.txt=b ayni 2.txt=gelen ayni.txt=duran bir.txt=1 iki.txt=2 "; sorusuz "ikisi"
hazir; ayni ayni.txt; iki; sur Ayni; bas "Atla"; esit "atla" "$(ic "$T/b2/Ayni")| $(ic "$T/b1")" "alt/a.txt=a alt/b.txt=b ayni.txt=duran bir.txt=1 iki.txt=2 | Ayni/ayni.txt=gelen "
hazir; ayni ayni.txt; ayni "başka.txt"; ayni alt/c.txt; iki; sur Ayni; hepsine; bas "Değiştir"; esit "değiştir, hepsine" "$(ic "$T/b2/Ayni")" "alt/a.txt=a alt/b.txt=b alt/c.txt=gelen ayni.txt=gelen başka.txt=gelen bir.txt=1 iki.txt=2 "; ls ~/.Trash | grep -c 'ayni\|başka\|c.txt'
hazir; mkdir "$T"/b{1,2}/İkinci; echo i > "$T/b1/İkinci/i"; echo j > "$T/b2/İkinci/j"; echo tek > "$T/b1/tek.txt"; iki; fi_ 'set index of Finder window "b1" to 1' >/dev/null; sleep .5; tus a; sur Ayni; sleep 2; sorusuz "üç şey birden"; esit "iki klasör ve bir dosya" "$(ic "$T/b2") | $(ic "$T/b1")" "Ayni/alt/a.txt=a Ayni/alt/b.txt=b Ayni/bir.txt=1 Ayni/iki.txt=2 tek.txt=tek İkinci/i=i İkinci/j=j  | "
hazir; iki; sur Ayni 800 380 alt; sorusuz "⌥ ile kopyala"; esit "kopyalayınca birleşti" "$(ic "$T/b2/Ayni")| $(ic "$T/b1/Ayni")" "$BR| alt/a.txt=a bir.txt=1 "
hazir; ayni ayni.txt; touch -t 202001010101 "$T/b2/Ayni/ayni.txt"; iki; sur Ayni 800 380 alt; resim 28-kopya-soru; bas "Atla"; esit "kopyada atla: eskisi ezilmedi" "$(ic "$T/b2/Ayni")| $(ic "$T/b1/Ayni")" "alt/a.txt=a alt/b.txt=b ayni.txt=duran bir.txt=1 iki.txt=2 | alt/a.txt=a ayni.txt=gelen bir.txt=1 "; sorusuz "kopyada atla"
hazir; ayni ayni.txt; iki; sur Ayni 800 380 alt; bas "İkisini de tut"; esit "kopyada ikisi" "$(ic "$T/b2/Ayni")| $(ic "$T/b1/Ayni")" "alt/a.txt=a alt/b.txt=b ayni 2.txt=gelen ayni.txt=duran bir.txt=1 iki.txt=2 | alt/a.txt=a ayni.txt=gelen bir.txt=1 "
hazir; iki; read -r X Y < <(nere hedef b2); echo "hedef: $X $Y"; [[ "$X" =~ ^[0-9]+$ ]] || X=0 Y=0; sur Ayni $((X+45)) $((Y+40)); sorusuz "klasör simgesine bırak"; grep "bırakıldı\|birleş" ~/Library/Logs/"$E.log" | tail -3 | cut -c1-300; ic "$T/b2"; echo; resim 29-simgeye; esit "o klasörün içinde birleşti" "$(ic "$T/b2/hedef/Ayni")" "alt/a.txt=a bir.txt=1 "
esit "yandaki aynı isimli klasöre dokunulmadı" "$(ic "$T/b2/Ayni")" "alt/b.txt=b iki.txt=2 "
hazir; echo dolu > "$T/b2/hedef/Ayni/h"; iki; secb "$T/b1/Ayni" 2>/dev/null; iki; read -r X Y < <(nere hedef b2); sur Ayni $((X+45)) $((Y+40)); sorusuz "yine klasör simgesine"; esit "ikinci kere de doğru klasör" "$(ic "$T/b2/hedef/Ayni")| $(ic "$T/b2/Ayni")" "alt/a.txt=a bir.txt=1 h=dolu | alt/b.txt=b iki.txt=2 "
hazir; mkdir "$HOME/Desktop/Ayni"; echo m > "$HOME/Desktop/Ayni/m"; sleep 2; iki; sur Ayni 400 600; sorusuz "masaüstüne bırak"; esit "masaüstünde birleşti" "$(ic "$HOME/Desktop/Ayni")" "alt/a.txt=a bir.txt=1 m=m "; rm -rf "$HOME/Desktop/Ayni"
hed() { fi_ "set target of front Finder window to (POSIX file \"$1\" as alias)" >/dev/null; sleep 1.2; }
hazir; finder_ac "$T/b1"; secb "$T/b1/Ayni"; tus x; hed "$T/b2"; tus v; sleep 1.5; sorusuz "⌘X ⌘V"; esit "kes yapıştır birleşti" "$(ic "$T/b2/Ayni")| $(ic "$T/b1")" "$BR| "
hazir; mkdir -p "$T/b3/Ayni"; echo b3 > "$T/b3/Ayni/b3"; finder_ac "$T/b3"; secb "$T/b3/Ayni"; tus c; hed "$T/b2"; yeri() { osascript -e "tell application \"System Events\" to tell process \"Finder\" to get position of $1" 2>&1 | tr -d ','; }; read -r X Y < <(yeri 'menu bar item "Edit" of menu bar 1'); echo "menü: $X $Y"; /tmp/fare $((X+15)) $((Y+12)) 1; sleep .8; read -r X Y < <(yeri '(first menu item of menu 1 of menu bar item "Edit" of menu bar 1 whose name starts with "Paste")'); echo "yapıştır: $X $Y"; resim 30-menu; [[ "$X" =~ ^[0-9]+$ ]] && /tmp/fare $((X+20)) $((Y+8)) 1 || se "key code 53"; sleep 3; sorusuz "menüden yapıştır"; esit "menüden yapıştırınca da" "$(ic "$T/b2/Ayni")" "alt/b.txt=b b3=b3 iki.txt=2 "; rm -rf "$T/b3"
hdiutil create -size 60m -fs HFS+ -volname "OBUR" /tmp/o.dmg >/dev/null; hdiutil attach /tmp/o.dmg >/dev/null; sleep 1; obur() { rm -rf /Volumes/OBUR/Ayni; mkdir -p /Volumes/OBUR/Ayni; echo o > /Volumes/OBUR/Ayni/o; echo duran > /Volumes/OBUR/Ayni/ayni.txt; }
obur; hazir; secb "$T/b1/Ayni"; tus c; hed /Volumes/OBUR; tus v; sleep 2; sorusuz "başka diske kopyala"; esit "başka diskte birleşti" "$(ic /Volumes/OBUR/Ayni)| $(ic "$T/b1/Ayni")" "alt/a.txt=a ayni.txt=duran bir.txt=1 o=o | alt/a.txt=a bir.txt=1 "
obur; hazir; echo gelen > "$T/b1/Ayni/ayni.txt"; secb "$T/b1/Ayni"; tus x; hed /Volumes/OBUR; tus v; sleep 1.5; bas "Atla"; sleep 2; esit "başka diske taşı, atlanan kaybolmaz" "$(ic /Volumes/OBUR/Ayni)| $(ic "$T/b1")" "alt/a.txt=a ayni.txt=duran bir.txt=1 o=o | Ayni/ayni.txt=gelen "; hdiutil detach /Volumes/OBUR >/dev/null
hazir; for x in b1 b2; do mkdir -p "$T/$x/Dene.app/Contents/MacOS"; echo $x > "$T/$x/Dene.app/Contents/MacOS/Dene"; done; iki; sur Dene; [ -n "$(soru)" ] && iyi "uygulamalara karışmaz" || kotu "uygulama paketi: $(ic "$T/b2")"; osascript -e 'tell application "System Events" to tell process "Finder" to click button "Stop" of scroll area 1 of (first window whose value of attribute "AXIdentifier" is "Progress")' >/dev/null 2>&1; sleep 1
rm -rf "$T"/b?/Dene.app; echo gelen > "$T/b1/ayni.txt"; echo duran > "$T/b2/ayni.txt"; iki; sur ayni.txt; [ -n "$(soru)" ] && iyi "tek dosyada Finder kendisi sorar" || kotu "tek dosyada soru yok"; osascript -e 'tell application "System Events" to tell process "Finder" to click button "Stop" of scroll area 1 of (first window whose value of attribute "AXIdentifier" is "Progress")' >/dev/null 2>&1; sleep 1
defaults write com.apple.finder AppleLanguages -array de; finder_yeni; hazir; iki; sur Ayni; sorusuz "Almanca Finder"; esit "Almanca Finder'da da" "$(ic "$T/b2/Ayni")" "$BR"; defaults delete com.apple.finder AppleLanguages; finder_yeni

echo "== USB'yi temiz tut"
hdiutil create -size 200m -fs "MS-DOS" -volname "CUBUK" /tmp/f.dmg >/dev/null; pkill -x "$E"; sleep 1; hdiutil attach /tmp/f.dmg | tail -1; U1=/Volumes/CUBUK; mkdir -p $U1/film/ic; echo x > $U1/film/a.mp4; xattr -w com.apple.metadata:d 1 $U1/film/a.mp4; echo y > $U1/film/ic/b; xattr -w com.apple.metadata:d 1 $U1/film/ic/b; echo "bu bir not" > "$U1/._benim"; sleep 3; echo "önce: $(cd $U1; find . -name '._*' | tr '\n' ' ')"
open "$U"; sleep 5; se 'keystroke "w" using command down'; kalan() { (cd $U1 && find . \( -name '._*' -o -name .DS_Store \) | sort | tr '\n' ' '); }; esit "açılışta eskiler silindi, not kaldı" "$(kalan)" "./._benim "
dd if=/dev/urandom of="$T/buyuk.mkv" bs=1m count=120 2>/dev/null; xattr -w com.apple.metadata:d 1 "$T/buyuk.mkv"; echo k > "$T/kucuk.txt"; xattr -w com.apple.metadata:d 1 "$T/kucuk.txt"; fi_ activate; finder_ac $U1; tus 1; osascript -e "tell application \"Finder\" to duplicate {POSIX file \"$T/buyuk.mkv\" as alias, POSIX file \"$T/kucuk.txt\" as alias} to disk \"CUBUK\"" >/dev/null; ls -A $U1 | tr '\n' ' '; echo; sleep 5; ls -A $U1 | tr '\n' ' '; echo; esit "kopyalayınca iz kalmadı" "$(kalan)" "./._benim "; cmp "$T/buyuk.mkv" $U1/buyuk.mkv && iyi "büyük dosya sağlam" || kotu "büyük dosya bozuk"
fi_ 'eject disk "CUBUK"'; sleep 3; [ -d $U1 ] && kotu "çıkmadı" || iyi "disk çıktı"; pkill -x "$E"; sleep 1; hdiutil attach /tmp/f.dmg >/dev/null; sleep 1; esit "çıkarınca da temiz" "$(kalan)" "./._benim "; ls -A $U1 | tr '\n' ' '; echo; open "$U"; sleep 4; se 'keystroke "w" using command down'
hdiutil create -size 20m -fs HFS+ -volname "MACDISK" /tmp/m.dmg >/dev/null; hdiutil attach /tmp/m.dmg >/dev/null; printf '\0\0\0\1Bud1xxxx' > /Volumes/MACDISK/.DS_Store; sleep 4; [ -f /Volumes/MACDISK/.DS_Store ] && iyi "Mac biçimindeki diske dokunmaz" || kotu "Mac diskinden sildi"
fi_ 'close every window'; hdiutil detach /Volumes/MACDISK >/dev/null; hdiutil detach $U1 >/dev/null; sleep 2; pkill -x "$E"; sleep 1; defaults write $ID txt -bool false; open "$U"; sleep 4; [[ "$(pluginkit -m -i $ID.menu)" == +* ]] && kotu "ek kapanmadı" || iyi "kapatınca menüden gider"; pkill -x "$E"; sleep 1; defaults write $ID txt -bool true; open "$U"; sleep 4; se 'keystroke "w" using command down'
fi
if [[ $AD != *"[ara]"* && $AD != *"[uc]"* ]]; then
echo "== Video önizlemesi"
for k in resim film; do [[ "$(pluginkit -m -i $ID.$k)" == +* ]] && iyi "$k eki açık" || kotu "$k eki: $(pluginkit -m -i $ID.$k)"; done
mkdir -p "$T/v"; cp "$PWD"/Test/video/* "$T/v/"; sleep 1; for f in "$T"/v/*; do echo "$(basename "$f") $(swift - "$f" <<<'import Foundation; print((try? URL(fileURLWithPath: CommandLine.arguments[1]).resourceValues(forKeys: [.contentTypeKey]).contentType?.identifier) ?? "?")' 2>&1 | tail -1)"; done
kayitlar() { log show --last "${1:-2m}" --style compact --predicate 'subsystem == "local.finderusta"' 2>/dev/null | grep -v '^Timestamp' | sed -E 's/^[^ ]+ ([^ ]+) .*\] /\1 /' | tail -"${2:-40}"; }
cat > /tmp/kr.swift <<'P'
import QuickLookThumbnailing
import AppKit
// What the system gives as a picture for each file
let g = DispatchGroup(), nereye = CommandLine.arguments[1]
for y in CommandLine.arguments.dropFirst(2) {
  g.enter(); let u = URL(fileURLWithPath: y)
  QLThumbnailGenerator.shared.generateBestRepresentation(for: .init(fileAt: u, size: .init(width: 256, height: 256), scale: 1, representationTypes: .thumbnail)) { r, h in
    if let r = r { try? NSBitmapImageRep(cgImage: r.cgImage).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: nereye + "/kr-" + u.lastPathComponent + ".png")); print("var", u.lastPathComponent, r.cgImage.width, r.cgImage.height) } else { print("yok", u.lastPathComponent, h?.localizedDescription ?? "") }
    g.leave()
  }
}
g.notify(queue: .main) { exit(0) }; DispatchQueue.main.asyncAfter(deadline: .now() + 60) { print("zaman doldu"); exit(1) }; RunLoop.main.run()
P
xcrun swiftc /tmp/kr.swift -o /tmp/kr; /tmp/kr "$S" "$T"/v/* | sort | tee /tmp/kr.txt
for f in h264.mkv hevc10.mkv siyah.mkv vp9.webm av1.webm eski.flv film.wmv; do grep -q "^var $f" /tmp/kr.txt && iyi "küçük resim: $f" || kotu "küçük resim yok: $f"; done; grep -q "^yok bozuk" /tmp/kr.txt && iyi "bozuk dosyada resim yok" || kotu "bozuk dosya"; kayitlar 2m
fi_ activate; finder_ac "$T/v"; tus 1; sleep 3; resim 31-video-simge
bosluk() { fi_ "select (POSIX file \"$T/v/$1\" as alias)" >/dev/null; sleep .7; se 'key code 49'; sleep "${2:-3}"; }
bosluk xvid.avi 3; resim 32-xvid.avi; se "key code 53"; sleep 1; echo "avi: $(kayitlar 8s)"
for f in h264.mkv hevc10.mkv vp9.webm av1.webm eski.flv film.wmv; do bosluk $f 3; resim "32-$f"; sleep .5; se 'key code 53'; sleep 1; K=$(kayitlar 12s); echo "$K"; grep -q "hazır $f" <<<"$K" && iyi "önizleme: $f" || kotu "önizleme yok: $f"; grep -q "durum oynuyor" <<<"$K" && iyi "oynuyor: $f" || kotu "oynamıyor: $f"; grep -q "kapandı" <<<"$K" && iyi "kapanınca durur: $f" || kotu "kapanmadı: $f"; done
Z=$(date '+%H:%M:%S'); bu() { log show --start "$(date '+%Y-%m-%d') $Z" --style compact --predicate 'subsystem == "local.finderusta" AND category == "film"' 2>/dev/null | sed -E 's/.*:film\] //'; }
bosluk siyah.mkv 2; resim 33-once; /tmp/fare 512 380 1; sleep 1; resim 34-durdu; /tmp/fare 512 380 1; sleep 1; for y in 500 502 504 506 508 510; do /tmp/fare 540 $y 1; sleep .4; done; resim 34-kaydi; sleep 9; resim 35-son; bu; [ "$(bu | grep -c 'durum duruyor')" -ge 1 ] && iyi "tıklayınca durur" || kotu "tıklayınca durmadı"; bu | grep -q '^git' && iyi "çubukla ileri gider" || kotu "çubuk çalışmadı"; bu | grep -q 'durum bitti' && iyi "sonunda durur" || kotu "sonu gelmedi"
se 'key code 53'; sleep 1; Z=$(date '+%H:%M:%S'); bosluk eski.flv 2; se 'key code 124'; sleep 2.5; resim 36-ok; bu; [ "$(bu | grep -c '^hazır')" -ge 2 ] && iyi "ok tuşuyla sonrakine geçer" || kotu "ok tuşu"; se 'key code 53'; sleep 1
bosluk bozuk.mkv 2; resim 36-bozuk; se 'key code 53'; sleep 1
tus 4; sleep .5; fi_ "select (POSIX file \"$T/v/siyah.mkv\" as alias)" >/dev/null; sleep 3; resim 37-galeri; tus 3; sleep 1; fi_ "select (POSIX file \"$T/v/siyah.mkv\" as alias)" >/dev/null; sleep 3; resim 38-sutun; kayitlar 14s; tus 1
ps -Ao %cpu,rss,comm | grep 'FinderUsta[RF]'; ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i finderusta && { kotu "ek çöktü"; for f in ~/Library/Logs/DiagnosticReports/FinderUsta*.ips; do python3 - "$f" <<'Y'
import json,sys
d=json.loads(open(sys.argv[1]).read().split('\n',1)[1])
print(sys.argv[1][-22:],d.get('exception'),d.get('termination',{}).get('indicator'),json.dumps(d.get('asi',{}))[:300])
r=d.get('usedImages',[])
for t in d['threads']:
  if t.get('triggered'):
    print('  '+' < '.join(f"{r[k['imageIndex']].get('name','?')}:{k.get('symbol','?')[:70]}{(' '+str(k.get('sourceLine'))) if k.get('sourceLine') else ''}" for k in t['frames'][:14]))
if 'lastExceptionBacktrace' in d: print('  istisna: '+' < '.join(k.get('symbol','?')[:80] for k in d['lastExceptionBacktrace'][:10]))
Y
done | awk '!g[$0]++' | head -30; }
fi
fi
[[ $AD == *"[yeni]"* || $AD == *"[ara]"* || $AD == *"[uc]"* || $AD == *"[film]"* ]] && { echo "== Uygulamanın günlüğü"; cut -c12-400 ~/Library/Logs/"$E.log" | tail -80; ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "finder usta" && kotu "çökme raporu var"; [ $H = 0 ] && echo "SONUÇ: hepsi iyi" || echo "SONUÇ: hata var"; exit; }
cat > /tmp/yer.sh <<'P'
#!/bin/bash
# The desktop as a table: column from the right, row from the top
osascript -e 'tell application "Finder" to set {n, p} to {name, desktop position} of every item of desktop' -e 'set o to ""' -e 'repeat with i from 1 to count n' -e 'set o to o & item i of n & "|" & item 1 of item i of p & "|" & item 2 of item i of p & linefeed' -e 'end repeat' -e 'return o' | awk -F'|' 'NF==3{printf "%s=%.0f,%.0f%s\n",$1,(X-$2)/DX,($3-Y)/DY, (((X-$2)/DX-int((X-$2)/DX+.5))^2>.09||(($3-Y)/DY-int(($3-Y)/DY+.5))^2>.09)?" (serbest)":""}' X=958 Y=71 DX=124 DY=112 | sort
P
nerede() { bash /tmp/yer.sh | grep "^$1=" | cut -d= -f2; }
echo "== Yılan"
M="$HOME/Desktop"; fi_ 'close every window' >/dev/null
koy() { fi_ "set desktop position of $1 to {$((958-$2*124)), $((71+$3*112))}" >/dev/null; }
# A desktop like his: folders, films and pictures, some places empty, some things beside the way. Nothing sorted, no stacks.
defaults read com.apple.finder DesktopViewSettings | grep -E 'arrangeBy|GroupBy'
hdiutil create -size 20m -fs HFS+ -volname "2TB SSD" /tmp/a.dmg >/dev/null; hdiutil attach /tmp/a.dmg | tail -1; sleep 3
pkill -x "$E"; sleep 1
# Finder sometimes takes seconds until a new file has a place (measured without the app too). Only then the app can act.
oturdu() { sleep 3; for i in $(seq 1 12); do osascript -e 'tell application "Finder" to get desktop position of every item of desktop whose class is not disk' 2>/dev/null | grep -q -- '-1, -1' || break; sleep 1; done; [ "$i" = 1 ] || sleep 2; }
mkdir -p "$M"/{documents,handbrake,msn,stuffs}; for f in test1.mp4 test2.mp4 kerzen.mp4 schrift.webp "menü gut.jpeg" film.mkv "Bild.png" serbest.txt; do echo x > "$M/$f"; done; sleep 2
koy 'disk "2TB SSD"' 0 1; koy 'item "test2.mp4" of desktop' 0 2; koy 'item "menü gut.jpeg" of desktop' 0 3; koy 'item "schrift.webp" of desktop' 0 4; koy 'item "test1.mp4" of desktop' 1 3; koy 'item "handbrake" of desktop' 1 0; koy 'item "documents" of desktop' 2 0; koy 'item "msn" of desktop' 2 2; koy 'item "stuffs" of desktop' 3 1; koy 'item "kerzen.mp4" of desktop' 4 3; koy 'item "film.mkv" of desktop' 5 1; koy 'item "Bild.png" of desktop' 1 1
fi_ 'set desktop position of item "serbest.txt" of desktop to {395, 455}' >/dev/null
open "$U"; sleep 4; se "keystroke \"w\" using command down"; sleep 1; echo "önce:"; bash /tmp/yer.sh; resim 6-masa-once
echo x > "$M/indirilen.mp4"; oturdu; echo "bir dosya geldi:"; bash /tmp/yer.sh; resim 7-masa-bir
esit "yeni dosya disklerin altında" "$(nerede indirilen.mp4)" 0,2; esit "test2 aşağı" "$(nerede test2.mp4)" 0,3; esit "menü aşağı" "$(nerede "menü gut.jpeg")" 0,4; esit "schrift sola, boşluğa" "$(nerede schrift.webp)" 1,4
esit "test1 yerinde" "$(nerede test1.mp4)" 1,3; esit "Bild yerinde" "$(nerede Bild.png)" 1,1; esit "serbest yerinde" "$(nerede serbest.txt)" "$(bash /tmp/yer.sh | grep ^serbest | cut -d= -f2)"
mv "$T/Ucuncu" "$M/"; oturdu; echo "klasör geldi:"; bash /tmp/yer.sh
esit "gelen klasör başta" "$(nerede Ucuncu)" 0,2; esit "indirilen aşağı" "$(nerede indirilen.mp4)" 0,3; esit "schrift yukarı değil, sırada" "$(nerede schrift.webp)" 1,3; esit "test1 bir yukarı" "$(nerede test1.mp4)" 1,2; esit "Bild yerinde" "$(nerede Bild.png)" 1,1
echo x > "$M/uzun.mp4.crdownload"; sleep 2.5; K=$(nerede Ucuncu); esit "yarım inerken kaymaz" "$K" 0,2; mv "$M/uzun.mp4.crdownload" "$M/uzun.mp4"; oturdu; esit "inince başta" "$(nerede uzun.mp4)" 0,2
mv "$M/uzun.mp4" "$M/yeni ad.mp4"; sleep 3; esit "ad değişince yerinde" "$(nerede "yeni ad.mp4")" 0,2
hdiutil create -size 20m -fs HFS+ -volname "USB STICK" /tmp/b.dmg >/dev/null; hdiutil attach /tmp/b.dmg | tail -1; sleep 5; echo "USB takıldı:"; bash /tmp/yer.sh; resim 8-masa-usb
esit "USB üçüncü sırada" "$(nerede "USB STICK")" 0,2; esit "dosya onun altında" "$(nerede "yeni ad.mp4")" 0,3
koy 'item "kerzen.mp4" of desktop' 0 4; koy 'item "Ucuncu" of desktop' 6 2; sleep 2; esit "elle taşınan kalır" "$(nerede Ucuncu)" 6,2
hdiutil detach "/Volumes/USB STICK" >/dev/null; sleep 4; for i in 1 2 3; do echo x > "$M/çoklu $i.txt"; done; oturdu; echo "üç dosya birden:"; bash /tmp/yer.sh; esit "USB'nin yeri boş, dosyalar ondan sonra" "$(nerede "çoklu 1.txt") $(nerede "çoklu 2.txt") $(nerede "çoklu 3.txt")" "0,2 0,3 0,4"; bash /tmp/yer.sh | cut -d= -f2 | grep -v serbest | sort | uniq -d | grep . && kotu "üst üste binen var" || iyi "üst üste binen yok"; resim 9-masa-son
[ "$(ls "$M" | wc -l | tr -d ' ')" = 18 ] && iyi "hiçbir dosya kaybolmadı" || kotu "dosya sayısı $(ls "$M" | wc -l)"
defaults read com.apple.finder DesktopViewSettings | grep -E 'arrangeBy|GroupBy'
echo "== Yılan: değiştirmek kaydırmaz"
tablo() { osascript -e 'tell application "Finder" to set {n, p} to {name, desktop position} of every item of desktop' -e 'set o to ""' -e 'repeat with i from 1 to count n' -e 'set o to o & item i of n & "|" & item 1 of item i of p & "|" & item 2 of item i of p & linefeed' -e 'end repeat' -e 'return o' | grep . | sort; }
# $1 what is tried, $2 old name, $3 new name. All icons have to stay where they are.
ayniMi() { sleep 3.2; tablo | sed "s/^$3|/$2|/" | sort > /tmp/t2.txt; if cmp -s /tmp/t1.txt /tmp/t2.txt; then iyi "$1: hiçbir şey kaymadı"; else kotu "$1: kaydı"; diff /tmp/t1.txt /tmp/t2.txt; fi; tablo > /tmp/t1.txt; }
# Every file is first moved by hand. That is how the mistake of 1.1.1 came about.
koy 'item "film.mkv" of desktop' 6 3; koy 'item "kerzen.mp4" of desktop' 5 0; koy 'item "stuffs" of desktop' 6 0; sleep 1; tablo > /tmp/t1.txt
mv "$M/film.mkv" "$M/film 2.mkv"; ayniMi "elle taşınan dosyanın adı değişti" film.mkv "film 2.mkv"
fi_ 'set name of item "kerzen.mp4" of desktop to "mum.mp4"' >/dev/null; ayniMi "Finder'da ad değişti" kerzen.mp4 mum.mp4
fi_ 'set name of item "stuffs" of desktop to "seyler"' >/dev/null; ayniMi "klasörün adı değişti" stuffs seyler
koy 'item "mum.mp4" of desktop' 5 2; sleep 1; tablo > /tmp/t1.txt; mv "$M/mum.mp4" "$M/mum.mov"; ayniMi "uzantı değişti" mum.mp4 mum.mov
echo yeni >> "$M/test1.mp4"; ayniMi "içi değişti" x x
echo a > "$M/test1.mp4.sb-1234-abc"; sleep .7; mv "$M/test1.mp4.sb-1234-abc" "$M/test1.mp4"; ayniMi "program üstüne kaydetti" x x
mv "$M/test1.mp4" /tmp/t1.bak; sleep 1; echo b > "$M/test1.mp4"; ayniMi "silip yeniden kaydetti" x x
echo c > "$M/ara dosya"; sleep .15; mv "$M/ara dosya" /tmp/ara; ayniMi "bir anlık yardımcı dosya" x x
echo d > "$M/seyler/icerde.txt"; mkdir "$M/seyler/alt"; ayniMi "klasörün içine dosya kondu" x x
fi_ 'set label index of item "schrift.webp" of desktop to 2' >/dev/null; ayniMi "etiket kondu" x x
fi_ 'set comment of item "schrift.webp" of desktop to "not"' >/dev/null; ayniMi "yorum yazıldı" x x
finder_yeni; ayniMi "Finder yeniden başladı" x x
ILK=$(tablo | wc -l); echo e > "$M/gercekten yeni.txt"; oturdu; esit "gerçekten yeni olan yine başta" "$(nerede "gercekten yeni.txt")" 0,2
echo "== Yılan, büyük simgeler, en dar aralık, simge bilgisi açık"
pkill -x "$E"; sleep 1; mkdir -p ~/Eski; mv "$M"/* ~/Eski/; P=~/Library/Preferences/com.apple.finder.plist
ayar() { /usr/libexec/PlistBuddy -c "Set :DesktopViewSettings:IconViewSettings:$1 $3" $P 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :DesktopViewSettings:IconViewSettings:$1 $2 $3" $P; }
killall cfprefsd; ayar iconSize real 104; ayar gridSpacing real 1; ayar showItemInfo bool true; ayar textSize real 13; killall cfprefsd; finder_yeni
for i in 01 02 03 04 05 06 07 08 09 10 11 12; do echo x > "$M/d$i.txt"; sleep .4; done; sleep 2
hepsi() { osascript -e 'tell application "Finder" to set {n, p} to {name, desktop position} of every item of desktop' -e 'set o to ""' -e 'repeat with i from 1 to count n' -e 'set o to o & item i of n & "|" & item 1 of item i of p & "|" & item 2 of item i of p & linefeed' -e 'end repeat' -e 'return o' | grep .; }
hepsi | tee /tmp/b1.txt; D1=$(ls -d /Volumes/2TB* >/dev/null && echo "2TB SSD"); open "$U"; sleep 4; se "keystroke \"w\" using command down"
hepsi > /tmp/b1.txt; resim 10-buyuk-once; echo x > "$M/Gemini.png"; oturdu; echo "Gemini geldi:"; hepsi | tee /tmp/b2.txt; resim 11-buyuk-sonra
b() { grep "^$2|" "$1" | cut -d'|' -f"$3"; }
esit "HD yerinde" "$(b /tmp/b2.txt "Macintosh HD" 2,3)" "$(b /tmp/b1.txt "Macintosh HD" 2,3)"; esit "Gemini, d01'in eski yerinde" "$(b /tmp/b2.txt Gemini.png 2,3)" "$(b /tmp/b1.txt d01.txt 2,3)"; esit "d01, d02'nin eski yerinde" "$(b /tmp/b2.txt d01.txt 2,3)" "$(b /tmp/b1.txt d02.txt 2,3)"
[ "$(b /tmp/b2.txt Gemini.png 3)" -gt "$(b /tmp/b2.txt "2TB SSD" 3)" ] && iyi "Gemini diskin altında" || kotu "Gemini diskin altında değil"
awk -F'|' '{for(i in x) if(($2-x[i])^2<900 && ($3-y[i])^2<900) print "üst üste: " n[i] " ve " $1; x[NR]=$2; y[NR]=$3; n[NR]=$1}' /tmp/b2.txt | grep . && kotu "üst üste binen var" || iyi "üst üste binen yok"
hepsi > /tmp/b3.txt; hdiutil create -size 20m -fs HFS+ -volname "Solid-state drive" /tmp/c.dmg >/dev/null; hdiutil attach /tmp/c.dmg | tail -1; sleep 5; hepsi > /tmp/b4.txt
esit "ikinci harici disk, dosyalardan önce" "$(b /tmp/b4.txt "Solid-state drive" 2,3)" "$(b /tmp/b3.txt Gemini.png 2,3)"
hdiutil create -size 20m -fs HFS+ -volname "UCUNCU" /tmp/d.dmg >/dev/null; hdiutil attach /tmp/d.dmg | tail -1; sleep 5; hepsi > /tmp/b5.txt; resim 12-buyuk-ucuncu-disk
esit "üçüncü harici disk hemen onun altında" "$(b /tmp/b5.txt UCUNCU 2,3)" "$(b /tmp/b4.txt Gemini.png 2,3)"; esit "öbür diskler yerinde" "$(b /tmp/b5.txt "Solid-state drive" 2,3) $(b /tmp/b5.txt "2TB SSD" 2,3)" "$(b /tmp/b4.txt "Solid-state drive" 2,3) $(b /tmp/b4.txt "2TB SSD" 2,3)"
awk -F'|' '{for(i in x) if(($2-x[i])^2<900 && ($3-y[i])^2<900) print "üst üste: " n[i] " ve " $1; x[NR]=$2; y[NR]=$3; n[NR]=$1}' /tmp/b5.txt | grep . && kotu "disklerden sonra üst üste binen var" || iyi "disklerden sonra üst üste binen yok"
echo "== Yük"; ps -o %cpu=,rss=,time= -p "$(pgrep -x "$E")"; sleep 12; ps -o %cpu=,rss=,time= -p "$(pgrep -x "$E")"
echo "== Uygulamanın günlüğü"; cut -c12-1500 ~/Library/Logs/"$E.log" | grep -v ' bak$' | tail -45
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "finder usta" && kotu "çökme raporu var"
[ $H = 0 ] && echo "SONUÇ: hepsi iyi" || echo "SONUÇ: hata var"
