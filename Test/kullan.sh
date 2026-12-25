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
finder_ac() { fi_ 'close every window' >/dev/null; fi_ "activate" >/dev/null; fi_ "open (POSIX file \"$1\" as alias)" >/dev/null; sleep 1.5; fi_ 'set bounds of front Finder window to {60, 80, 900, 560}' >/dev/null; }
AD=$(git log -1 --format=%s); KENDI="$HOME/Kendi"
B='tell application "System Events" to tell process "Finder" to get value of every static text of every UI element of every row of outline 1 of scroll area 1 of splitter group 1 of splitter group 1 of'
boylar() { osascript -e "$B (first window whose name is \"$1\")" 2>&1 | tr ',' '\n' | grep -cE '[0-9] (MB|KB|bytes|Byte|Bytes|bayt)|Zero|Null|Sıfır'; }
TN=0; taze() { TN=$((TN+1)); local k="$HOME/taze$TN"; mkdir -p "$k/a"; dd if=/dev/urandom of="$k/a/x" bs=1m count=3 2>/dev/null; finder_ac "$k"; tus 2; sleep 2.5; esit "$1: hiç açılmamış klasörde boyut" "$(boylar "taze$TN")" 1; echo "  genel: $(defaults read com.apple.finder StandardViewSettings | grep calc | tr -d '\n') $(grep "boyut .*taze$TN" ~/Library/Logs/"$E.log")"; fi_ 'close every window' >/dev/null; }
sw_vers -productVersion; hdiutil attach -readonly -nobrowse -mountpoint /tmp/fu cikti/*.dmg >/dev/null; ls /tmp/fu; ditto "/tmp/fu/$E.app" "$U"; hdiutil detach /tmp/fu >/dev/null
klasorler "$HOME/Kiyas"; klasorler "$T"

defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true; defaults write $ID ayrinti -bool true; killall Finder; sleep 4
echo "== Finder tek başına (karşılaştırma)"
finder_ac "$HOME/Kiyas"; tus 1; gir Resimler; tus 2; cik; tus 1; gir Resimler; echo "Finder kendi başına Resimler'i böyle açıyor: $(bicim)"; cik

for k in 1 2 3 4 5 _de _tr; do mkdir -p "$KENDI/k$k/dolu"; dd if=/dev/urandom of="$KENDI/k$k/dolu/x" bs=1m count=3 2>/dev/null; done; finder_ac "$KENDI"; fi_ 'set current view of front Finder window to list view' >/dev/null
for k in /k1 /k2 /k3 /k4 /k5 /k_de /k_tr ""; do fi_ "set target of front Finder window to (POSIX file \"$KENDI$k\" as alias)" >/dev/null; sleep .8; fi_ 'set text size of list view options of front Finder window to 12' >/dev/null; sleep .5; done; sleep 3; fi_ 'close every window'; F1=$(pgrep -x Finder)
echo "== İlk açılış, izinler yokken"
open "$U"; sleep 9; pgrep -x "$E" >/dev/null && iyi "çalışıyor" || kotu "çalışmıyor"; resim 1-izinsiz; pencere 1-pencere
tcc kTCCServiceAccessibility; tcc kTCCServiceAppleEvents 0 com.apple.finder; sudo pkill tccd; sleep 1
pkill -x "$E"; sleep 1; fi_ "open (POSIX file \"$T/Yazilar\" as alias)" >/dev/null; sleep 1; open "$U"; sleep 10; F2=$(pgrep -x Finder); [ -n "$F2" ] && [ "$F1" != "$F2" ] && iyi "Finder bir kere yeniden açıldı" || kotu "Finder: $F1 $F2"; esit "genel boyut ayarı" "$(defaults read com.apple.finder StandardViewSettings | grep -c 'calculateAllSizes = 1')" 2; esit "açık pencere geri geldi" "$(yer)" Yazilar; resim 2-izinli; pencere 2-pencere
se "tell process \"$E\" to get entire contents of window 1" | tr ',' '\n' | grep -c button
se "keystroke \"w\" using command down"; sleep 1; pgrep -x "$E" >/dev/null && iyi "pencere kapanınca çalışmaya devam ediyor" || kotu "pencere kapanınca kapandı"

[[ $AD == *"[masa]"* ]] || taze "ilk açılış"
if [[ $AD != *"[masa]"* && $AD != *"[yeni]"* && $AD != *"[ara]"* ]]; then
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
if [[ $AD != *"[ara]"* ]]; then
echo "== Yeni pencere ortada"
G=$(osascript -l JavaScript -e 'ObjC.import("AppKit"); var s=$.NSScreen.screens.objectAtIndex(0), f=s.frame, v=s.visibleFrame; var w=Math.round(f.size.width*.6), h=Math.round(f.size.height*.6), x=Math.round(v.origin.x+v.size.width/2-w/2), y=Math.round(f.size.height-v.origin.y-v.size.height/2-h/2); [x,y,x+w,y+h].join(", ")'); echo "beklenen: $G"
fi_ activate; fi_ 'close every window'; sleep 1; fi_ "open (POSIX file \"$T\" as alias)" >/dev/null; sleep 1.5; esit "açılan klasör ortada" "$(alan)" "$G"; resim 13-orta
se 'keystroke "n" using command down'; sleep 1.5; X=$(alan); esit "ikincisi aynı boyda" "$(echo $X | awk -F', ' '{print $3-$1, $4-$2}')" "$(echo $G | awk -F', ' '{print $3-$1, $4-$2}')"; [ "$X" != "$G" ] && iyi "ve üst üste değil ($X)" || kotu "üst üste"
fi_ 'set bounds of front Finder window to {60, 80, 900, 560}' >/dev/null; sleep 1; se 'keystroke "t" using command down'; sleep 1.6; esit "sekme açınca pencere boyu değişmez" "$(alan)" "60, 80, 900, 560"; resim 14-sekme
gir_() { fi_ "set target of front Finder window to (POSIX file \"$1\" as alias)" >/dev/null; sleep 1; }; gir_ "$T/Resimler"; esit "klasör değişince de" "$(alan)" "60, 80, 900, 560"
fi_ "open information window of (POSIX file \"$T/Yazilar\" as alias)" >/dev/null; sleep 1.2; resim 15-bilgi; esit "bilgi penceresi açılınca da" "$(alan)" "60, 80, 900, 560"; fi_ 'close every window'; sleep 1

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
echo "== Klasör boyutu"
fi_ activate; fi_ 'close every window'; mkdir -p "$HOME/Yepyeni"/{a,b}; dd if=/dev/urandom of="$HOME/Yepyeni/a/x" bs=1m count=3 2>/dev/null; finder_ac "$HOME/Yepyeni"; tus 2; sleep 2; esit "yeni klasörde iki boyut" "$(boylar Yepyeni)" 2; resim 17-boyut
finder_ac "$KENDI"; tus 2; sleep 3; esit "kendi ayarı olan klasörde de" "$(boylar Kendi)" 7; resim 18-boyut-kendi
osascript -e 'tell application "System Events" to tell process "Finder" to get {role, value} of every UI element of every UI element of row 2 of outline 1 of scroll area 1 of splitter group 1 of splitter group 1 of window 1'
for k in 1 2 3; do gir k$k 3.2; esit "k$k içinde boyut" "$(boylar k$k)" 1; esit "k$k liste" "$(bicim)" "list view"; cik; done; gir k3 .8; esit "ikinci girişte hemen" "$(boylar k3)" 1; cik
gir k4 .8; se 'keystroke "a" using command down'; sleep 3; esit "bir şey seçiliyse seçim durur" "$(fi_ 'get count of (get selection)')" 1; cik; gir k4; esit "o klasör sonraki girişte" "$(boylar k4)" 1; cik; grep -c ' boyut /' ~/Library/Logs/"$E.log"
cat > /tmp/p.swift <<'P'
import AppKit
func al(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, k as CFString, &v); return v }
func hepsi(_ e: AXUIElement, _ d: Int = 0) -> [AXUIElement] { d > 6 ? [] : [e] + (al(e, "AXChildren") as? [AXUIElement] ?? []).flatMap { hepsi($0, d + 1) } }
let f = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder")[0].processIdentifier)
print((al(f, "AXWindows") as? [AXUIElement] ?? []).filter { al($0, "AXSubrole") as? String == "AXSystemFloatingWindow" }.map { hepsi($0).filter { al($0, "AXRole") as? String == "AXCheckBox" }.count }.first ?? 0)
P
xcrun swiftc /tmp/p.swift -o /tmp/p
se 'keystroke "j" using command down'; sleep 1.5; esit "⌘J listede doğru sayfayı gösterir" "$(/tmp/p)" 17; resim 18-panel; se 'keystroke "j" using command down'; sleep .8; gir k3; se 'keystroke "j" using command down'; sleep 1.5; esit "bir klasör içeride de" "$(/tmp/p)" 17; se 'keystroke "j" using command down'; sleep .8
for d in de tr; do defaults write com.apple.finder AppleLanguages -array $d; killall Finder; sleep 8; fi_ activate; finder_ac "$KENDI/k_$d"; tus 2; sleep 3; esit "Finder dili $d" "$(boylar k_$d)" 1; resim 19-dil-$d; done
defaults delete com.apple.finder AppleLanguages; killall Finder; sleep 8; fi_ activate

if [[ $AD != *"[ara]"* ]]; then
echo "== Çift tıkla, üst klasöre çık"
ust() { finder_ac "$T/Resimler"; gorunum "$1"; }
ust "icon view"; fare 850 520 1; esit "tek tık: kalır" "$(yer)" Resimler; fare 850 520 2; esit "simge görünümünde boş yere çift tık" "$(yer)" Deneme; resim 20-ust; fare 850 520 2; esit "bir daha: bir üst daha" "$(yer)" "$(basename "$HOME")"
ust "list view"; fare 600 500 2; esit "listede" "$(yer)" Deneme; ust "list view"; fare 600 147 2; esit "liste başlığında değil" "$(yer)" Resimler
ust "column view"; fare 850 520 2; [ "$(yer)" != Resimler ] && iyi "sütunlarda ($(yer))" || kotu "sütunlarda"
ust "icon view"; fare 850 520 2 700 430; esit "çerçeve çizince değil" "$(yer)" Resimler; fare 170 95 2; esit "başlıkta değil" "$(yer)" Resimler; fi_ 'set bounds of front Finder window to {60, 80, 900, 560}' >/dev/null
git_ "$T"; gorunum "icon view"; P=$(osascript -e 'tell application "Finder" to get position of item "Yazilar" of target of front Finder window'); echo "Yazilar: $P"; read -r X Y < <(osascript -e 'tell application "System Events" to tell process "Finder" to get position of (first group of list 1 of list 1 of scroll area 1 of splitter group 1 of splitter group 1 of window 1 whose value of attribute "AXIdentifier" is "Yazilar")' | tr -d ','); echo "ekranda: $X $Y"
[ -n "$Y" ] && { fare $((X+40)) $((Y+40)) 2; esit "klasöre çift tık yine içeri girer" "$(yer)" Yazilar; }
W=$(kac); fare 512 650 2; esit "masaüstünde hiçbir şey" "$(yer) $(kac)" "$(yer) $W"

fi
echo "== Kes ve taşı"
mkdir -p "$T"/{x1/kl,x2}; echo bir > "$T/x1/bir.txt"; echo iki > "$T/x1/iki.txt"; echo uc > "$T/x1/uc.txt"; echo ic > "$T/x1/kl/ic.txt"
sec() { git_ "$(dirname "$1")"; fi_ "select (POSIX file \"$1\" as alias)" >/dev/null; sleep .5; }
tus() { se "keystroke \"$1\" using command down"; sleep 2; }
liste() { (cd "$T" && find x1 x2 -name '[!.]*' | sort | tr '\n' ' '); }
finder_ac "$T/x1"; gorunum "icon view"; sec "$T/x1/bir.txt"; resim 21-sec; tus x; git_ "$T/x2"; tus v; sleep 1; resim 22-tasi;  esit "⌘X ⌘V taşır" "$(liste)" "x1 x1/iki.txt x1/kl x1/kl/ic.txt x1/uc.txt x2 x2/bir.txt "
tus v; esit "ikinci ⌘V bir şey yapmaz" "$(liste)" "x1 x1/iki.txt x1/kl x1/kl/ic.txt x1/uc.txt x2 x2/bir.txt "
sec "$T/x1/iki.txt"; tus c; git_ "$T/x2"; tus v; esit "⌘C ⌘V yine kopyalar" "$(ls "$T/x1/iki.txt" "$T/x2/iki.txt" | wc -l | tr -d ' ')" 2
sec "$T/x1/uc.txt"; tus x; sec "$T/x1/iki.txt"; tus c; rm "$T/x2/iki.txt"; git_ "$T/x2"; tus v; esit "sonra başka şey kopyalanınca kopyalar" "$(ls "$T/x1/uc.txt" "$T/x1/iki.txt" "$T/x2/iki.txt" | wc -l | tr -d ' ')" 3
sec "$T/x1/kl"; tus x; git_ "$T/x2"; tus v; esit "klasör de taşınır" "$(ls "$T/x2/kl"; ls "$T/x1" | tr '\n' ' ')" "ic.txt
iki.txt uc.txt "
sec "$T/x1/uc.txt"; se 'key code 36'; sleep .6; tus x; se 'keystroke "a"'; tus v; se 'key code 36'; sleep 1; esit "ad yazarken ⌘X yazıyı keser" "$(ls "$T/x1" | tr '\n' ' ')" "auc.txt iki.txt "
sec "$T/x1/auc.txt"; tus x; fi_ 'set selection to {}' >/dev/null; sleep .4; tus v; esit "aynı klasörde ⌘V: dosya durur" "$(ls "$T/x1" | tr '\n' ' ')" "auc.txt iki.txt "
sec "$T/x1/auc.txt"; tus x; [ -f "$T/x1/auc.txt" ] && iyi "yapıştırana kadar dosya yerinde" || kotu "kesince kayboldu"; fi_ 'close every window'; se 'key code 53'
fi_ "select (POSIX file \"$T/x1/iki.txt\" as alias)" >/dev/null; sleep 1; tus x; fi_ 'close every window'; sleep .5; fare 512 400 1; tus v; sleep 1; esit "masaüstüne taşınır" "$(ls "$T/x1" | tr '\n' ' ')$(ls "$HOME/Desktop" | tr '\n' ' ')" "auc.txt iki.txt "; rm -f "$HOME/Desktop/iki.txt"; sleep 1
fi
[[ $AD == *"[yeni]"* || $AD == *"[ara]"* ]] && { echo "== Uygulamanın günlüğü"; cut -c12-400 ~/Library/Logs/"$E.log" | tail -80; ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "finder usta" && kotu "çökme raporu var"; [ $H = 0 ] && echo "SONUÇ: hepsi iyi" || echo "SONUÇ: hata var"; exit; }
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
mkdir -p "$M"/{documents,handbrake,msn,stuffs}; for f in test1.mp4 test2.mp4 kerzen.mp4 schrift.webp "menü gut.jpeg" film.mkv "Bild.png" serbest.txt; do echo x > "$M/$f"; done; sleep 2
koy 'disk "2TB SSD"' 0 1; koy 'item "test2.mp4" of desktop' 0 2; koy 'item "menü gut.jpeg" of desktop' 0 3; koy 'item "schrift.webp" of desktop' 0 4; koy 'item "test1.mp4" of desktop' 1 3; koy 'item "handbrake" of desktop' 1 0; koy 'item "documents" of desktop' 2 0; koy 'item "msn" of desktop' 2 2; koy 'item "stuffs" of desktop' 3 1; koy 'item "kerzen.mp4" of desktop' 4 3; koy 'item "film.mkv" of desktop' 5 1; koy 'item "Bild.png" of desktop' 1 1
fi_ 'set desktop position of item "serbest.txt" of desktop to {395, 455}' >/dev/null
open "$U"; sleep 4; se "keystroke \"w\" using command down"; sleep 1; echo "önce:"; bash /tmp/yer.sh; resim 6-masa-once
echo x > "$M/indirilen.mp4"; sleep 3; echo "bir dosya geldi:"; bash /tmp/yer.sh; resim 7-masa-bir
esit "yeni dosya disklerin altında" "$(nerede indirilen.mp4)" 0,2; esit "test2 aşağı" "$(nerede test2.mp4)" 0,3; esit "menü aşağı" "$(nerede "menü gut.jpeg")" 0,4; esit "schrift sola, boşluğa" "$(nerede schrift.webp)" 1,4
esit "test1 yerinde" "$(nerede test1.mp4)" 1,3; esit "Bild yerinde" "$(nerede Bild.png)" 1,1; esit "serbest yerinde" "$(nerede serbest.txt)" "$(bash /tmp/yer.sh | grep ^serbest | cut -d= -f2)"
mv "$T/Ucuncu" "$M/"; sleep 3; echo "klasör geldi:"; bash /tmp/yer.sh
esit "gelen klasör başta" "$(nerede Ucuncu)" 0,2; esit "indirilen aşağı" "$(nerede indirilen.mp4)" 0,3; esit "schrift yukarı değil, sırada" "$(nerede schrift.webp)" 1,3; esit "test1 bir yukarı" "$(nerede test1.mp4)" 1,2; esit "Bild yerinde" "$(nerede Bild.png)" 1,1
echo x > "$M/uzun.mp4.crdownload"; sleep 2.5; K=$(nerede Ucuncu); esit "yarım inerken kaymaz" "$K" 0,2; mv "$M/uzun.mp4.crdownload" "$M/uzun.mp4"; sleep 3; esit "inince başta" "$(nerede uzun.mp4)" 0,2
mv "$M/uzun.mp4" "$M/yeni ad.mp4"; sleep 3; esit "ad değişince yerinde" "$(nerede "yeni ad.mp4")" 0,2
hdiutil create -size 20m -fs HFS+ -volname "USB STICK" /tmp/b.dmg >/dev/null; hdiutil attach /tmp/b.dmg | tail -1; sleep 5; echo "USB takıldı:"; bash /tmp/yer.sh; resim 8-masa-usb
esit "USB üçüncü sırada" "$(nerede "USB STICK")" 0,2; esit "dosya onun altında" "$(nerede "yeni ad.mp4")" 0,3
koy 'item "kerzen.mp4" of desktop' 0 4; koy 'item "Ucuncu" of desktop' 6 2; sleep 2; esit "elle taşınan kalır" "$(nerede Ucuncu)" 6,2
hdiutil detach "/Volumes/USB STICK" >/dev/null; sleep 4; for i in 1 2 3; do echo x > "$M/çoklu $i.txt"; done; sleep 3; echo "üç dosya birden:"; bash /tmp/yer.sh; esit "USB'nin yeri boş, dosyalar ondan sonra" "$(nerede "çoklu 1.txt") $(nerede "çoklu 2.txt") $(nerede "çoklu 3.txt")" "0,2 0,3 0,4"; bash /tmp/yer.sh | cut -d= -f2 | grep -v serbest | sort | uniq -d | grep . && kotu "üst üste binen var" || iyi "üst üste binen yok"; resim 9-masa-son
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
killall Finder; sleep 11; ayniMi "Finder yeniden başladı" x x
ILK=$(tablo | wc -l); echo e > "$M/gercekten yeni.txt"; sleep 3; esit "gerçekten yeni olan yine başta" "$(nerede "gercekten yeni.txt")" 0,2
echo "== Yılan, Baran'ın ayarlarıyla: büyük simgeler, en dar aralık, simge bilgisi açık"
pkill -x "$E"; sleep 1; mkdir -p ~/Eski; mv "$M"/* ~/Eski/; P=~/Library/Preferences/com.apple.finder.plist
ayar() { /usr/libexec/PlistBuddy -c "Set :DesktopViewSettings:IconViewSettings:$1 $3" $P 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :DesktopViewSettings:IconViewSettings:$1 $2 $3" $P; }
killall cfprefsd; ayar iconSize real 104; ayar gridSpacing real 1; ayar showItemInfo bool true; ayar textSize real 13; killall cfprefsd; killall Finder; sleep 5
for i in 01 02 03 04 05 06 07 08 09 10 11 12; do echo x > "$M/d$i.txt"; sleep .4; done; sleep 2
hepsi() { osascript -e 'tell application "Finder" to set {n, p} to {name, desktop position} of every item of desktop' -e 'set o to ""' -e 'repeat with i from 1 to count n' -e 'set o to o & item i of n & "|" & item 1 of item i of p & "|" & item 2 of item i of p & linefeed' -e 'end repeat' -e 'return o' | grep .; }
hepsi | tee /tmp/b1.txt; D1=$(ls -d /Volumes/2TB* >/dev/null && echo "2TB SSD"); open "$U"; sleep 4; se "keystroke \"w\" using command down"
hepsi > /tmp/b1.txt; resim 10-baran-once; echo x > "$M/Gemini.png"; sleep 3; echo "Gemini geldi:"; hepsi | tee /tmp/b2.txt; resim 11-baran-sonra
b() { grep "^$2|" "$1" | cut -d'|' -f"$3"; }
esit "HD yerinde" "$(b /tmp/b2.txt "Macintosh HD" 2,3)" "$(b /tmp/b1.txt "Macintosh HD" 2,3)"; esit "Gemini, d01'in eski yerinde" "$(b /tmp/b2.txt Gemini.png 2,3)" "$(b /tmp/b1.txt d01.txt 2,3)"; esit "d01, d02'nin eski yerinde" "$(b /tmp/b2.txt d01.txt 2,3)" "$(b /tmp/b1.txt d02.txt 2,3)"
[ "$(b /tmp/b2.txt Gemini.png 3)" -gt "$(b /tmp/b2.txt "2TB SSD" 3)" ] && iyi "Gemini diskin altında" || kotu "Gemini diskin altında değil"
awk -F'|' '{for(i in x) if(($2-x[i])^2<900 && ($3-y[i])^2<900) print "üst üste: " n[i] " ve " $1; x[NR]=$2; y[NR]=$3; n[NR]=$1}' /tmp/b2.txt | grep . && kotu "üst üste binen var" || iyi "üst üste binen yok"
hepsi > /tmp/b3.txt; hdiutil create -size 20m -fs HFS+ -volname "Solid-state drive" /tmp/c.dmg >/dev/null; hdiutil attach /tmp/c.dmg | tail -1; sleep 5; hepsi > /tmp/b4.txt
esit "ikinci harici disk, dosyalardan önce" "$(b /tmp/b4.txt "Solid-state drive" 2,3)" "$(b /tmp/b3.txt Gemini.png 2,3)"
hdiutil create -size 20m -fs HFS+ -volname "UCUNCU" /tmp/d.dmg >/dev/null; hdiutil attach /tmp/d.dmg | tail -1; sleep 5; hepsi > /tmp/b5.txt; resim 12-baran-ucuncu-disk
esit "üçüncü harici disk hemen onun altında" "$(b /tmp/b5.txt UCUNCU 2,3)" "$(b /tmp/b4.txt Gemini.png 2,3)"; esit "öbür diskler yerinde" "$(b /tmp/b5.txt "Solid-state drive" 2,3) $(b /tmp/b5.txt "2TB SSD" 2,3)" "$(b /tmp/b4.txt "Solid-state drive" 2,3) $(b /tmp/b4.txt "2TB SSD" 2,3)"
awk -F'|' '{for(i in x) if(($2-x[i])^2<900 && ($3-y[i])^2<900) print "üst üste: " n[i] " ve " $1; x[NR]=$2; y[NR]=$3; n[NR]=$1}' /tmp/b5.txt | grep . && kotu "disklerden sonra üst üste binen var" || iyi "disklerden sonra üst üste binen yok"
echo "== Yük"; ps -o %cpu=,rss=,time= -p "$(pgrep -x "$E")"; sleep 12; ps -o %cpu=,rss=,time= -p "$(pgrep -x "$E")"
echo "== Uygulamanın günlüğü"; cut -c12-1500 ~/Library/Logs/"$E.log" | grep -v ' bak$' | tail -45
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "finder usta" && kotu "çökme raporu var"
[ $H = 0 ] && echo "SONUÇ: hepsi iyi" || echo "SONUÇ: hata var"
