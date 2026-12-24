#!/bin/bash
# Installs the finished app and uses Finder like a person, with real keys. $1: folder for the results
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
sw_vers -productVersion; hdiutil attach -readonly -nobrowse -mountpoint /tmp/fu cikti/*.dmg >/dev/null; ls /tmp/fu; ditto "/tmp/fu/$E.app" "$U"; hdiutil detach /tmp/fu >/dev/null
klasorler "$HOME/Kiyas"; klasorler "$T"

echo "== Finder tek başına (karşılaştırma)"
finder_ac "$HOME/Kiyas"; tus 1; gir Resimler; tus 2; cik; tus 1; gir Resimler; echo "Finder kendi başına Resimler'i böyle açıyor: $(bicim)"; cik

echo "== İlk açılış, izinler yokken"
open "$U"; sleep 4; pgrep -x "$E" >/dev/null && iyi "çalışıyor" || kotu "çalışmıyor"; resim 1-izinsiz; pencere 1-pencere
tcc kTCCServiceAccessibility; tcc kTCCServiceAppleEvents 0 com.apple.finder; sudo pkill tccd; sleep 1
pkill -x "$E"; sleep 1; open "$U"; sleep 4; resim 2-izinli; pencere 2-pencere
se "tell process \"$E\" to get entire contents of window 1" | tr ',' '\n' | grep -c button
se "keystroke \"w\" using command down"; sleep 1; pgrep -x "$E" >/dev/null && iyi "pencere kapanınca çalışmaya devam ediyor" || kotu "pencere kapanınca kapandı"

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

echo "== Yeniden başlatınca"
pkill -x "$E"; sleep 1; open "$U"; sleep 3; se "keystroke \"w\" using command down"; finder_ac "$T"; tus 1; gir Resimler; esit "yeniden başlatınca liste" "$(bicim)" "list view"
sudo sfltool dumpbtm 2>/dev/null | grep -B4 -A6 'local.finderusta' | grep -E 'Name|Type|Disposition|Identifier' | head -8
fi_ 'open (POSIX file "/Applications" as alias)' >/dev/null; sleep 2; fi_ 'set current view of front Finder window to icon view' >/dev/null; fi_ "select (POSIX file \"$U\" as alias)" >/dev/null; sleep 5; resim 5-simge
echo "== Yük"; ps -o %cpu=,rss=,time= -p "$(pgrep -x "$E")"; sleep 12; ps -o %cpu=,rss=,time= -p "$(pgrep -x "$E")"
sure 20 log show --last 6m --predicate 'eventMessage CONTAINS "FinderUsta "' --style compact 2>/dev/null | cut -c1-240 | tail -15
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "finder usta" && kotu "çökme raporu var"
[ $H = 0 ] && echo "SONUÇ: hepsi iyi" || echo "SONUÇ: hata var"
