#!/bin/bash
# Builds "Finder Usta.app" for both kinds of Mac and packs it into a disk image. Runs in a fresh checkout.
set -euo pipefail
cd "$(dirname "$0")"
V=1.7; NO="${GITHUB_RUN_NUMBER:-1}"; ID=local.finderusta.app; E="Finder Usta"
mkdir -p cikti/ara; A="cikti/$E.app"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
echo "== tekerlek"
xcrun swiftc -parse-as-library Kaynak/TekerlekKurali.swift Test/tekerlek.swift -o cikti/ara/tekerlek
cikti/ara/tekerlek
echo "== nereye"; xcrun swiftc -O -parse-as-library Kaynak/NereyeKurali.swift Test/nereye.swift -o cikti/ara/nereye; cikti/ara/nereye
echo "== tasi"; xcrun swiftc -O -parse-as-library Kaynak/Tasi.swift Kaynak/NereyeKurali.swift Test/tasimaKurali.swift -o cikti/ara/tasi; cikti/ara/tasi
echo "== kurallar"; xcrun swiftc -O -parse-as-library Kaynak/Takip.swift Kaynak/Yilan.swift Kaynak/Birlesme.swift Test/kurallar.swift -o cikti/ara/kurallar; cikti/ara/kurallar
echo "== yeniler"; xcrun swiftc -O -parse-as-library Kaynak/Birlesme.swift Kaynak/BosaltmaPlani.swift Kaynak/PanoKurali.swift Kaynak/KapananDefteri.swift Kaynak/NereyeKurali.swift Ek/Bak/ZipOku.swift Test/yeniler.swift -o cikti/ara/yeniler; cikti/ara/yeniler
# What Finder starts itself are programs of their own inside the app: the entry in its menu, the pictures and the preview of films.
MOTOR="${MOTOR:-$PWD/kitaplik}"
for m in arm64 x86_64; do [ -f "$MOTOR/$m/lib/libavcodec.a" ] || { echo "== motor $m"; Motor/kur.sh "$MOTOR/$m" $m | tail -3; }; done
echo "== uygulama"
for m in arm64 x86_64; do
  for c in film bilgi; do xcrun clang -O2 -arch $m -mmacosx-version-min=12.0 -Wall -c Motor/$c.c -I"$MOTOR/$m/include" -o cikti/ara/$c-$m.o; done
  b=(-import-objc-header Motor/bilgi.h cikti/ara/bilgi-$m.o)
  for l in avformat avcodec swresample swscale avutil dav1d; do b+=("$MOTOR/$m/lib/lib$l.a"); done
  for l in VideoToolbox CoreMedia CoreVideo CoreFoundation Security; do b+=(-framework $l); done
  xcrun swiftc -O -target $m-apple-macos12.0 -module-name FinderUsta Kaynak/*.swift "${b[@]}" -Xlinker -dead_strip -o cikti/ara/$m
done
lipo -create cikti/ara/arm64 cikti/ara/x86_64 -output "$A/Contents/MacOS/$E"
ek() { # name, "film" if it needs the video engine, source files
  local n=$1 f=$2 m l b; shift 2; mkdir -p "$A/Contents/PlugIns/$n.appex/Contents/MacOS"
  for m in arm64 x86_64; do
    b=()
    if [ "$f" = film ]; then
      xcrun clang -O2 -arch $m -mmacosx-version-min=12.0 -Wall -c Motor/film.c -I"$MOTOR/$m/include" -o cikti/ara/film-$m.o
      b=(-import-objc-header Motor/film.h cikti/ara/film-$m.o)
      for l in avformat avcodec swresample swscale avutil dav1d; do b+=("$MOTOR/$m/lib/lib$l.a"); done
      for l in VideoToolbox CoreMedia CoreVideo CoreFoundation Security; do b+=(-framework $l); done
    fi
    xcrun swiftc -O -target $m-apple-macos12.0 -parse-as-library -application-extension -module-name $n "$@" ${b[@]+"${b[@]}"} -Xlinker -dead_strip -Xlinker -e -Xlinker _NSExtensionMain -o cikti/ara/$n-$m
  done
  lipo -create cikti/ara/$n-arm64 cikti/ara/$n-x86_64 -output "$A/Contents/PlugIns/$n.appex/Contents/MacOS/$n"
}
ek FinderUstaMenu - Ek/Menu.swift
ek FinderUstaResim film Ek/Resim/Resim.swift
ek FinderUstaFilm film Ek/Film/Film.swift Ek/Film/Oynatici.swift
ek FinderUstaBosalt - Ek/Bosalt.swift
ek FinderUstaMedya - Ek/Medya.swift
ek FinderUstaKlasor film Ek/Bak/Klasor.swift Ek/Bak/Gorunum.swift
ek FinderUstaZip - Ek/Bak/Zip.swift Ek/Bak/ZipOku.swift Ek/Bak/Gorunum.swift
DUGMELER="Duz Filmler Yeniler Gizli"; ek FinderUstaDuz - Ek/Dugme.swift
for d in Filmler Yeniler Gizli; do mkdir -p "$A/Contents/PlugIns/FinderUsta$d.appex/Contents/MacOS"; cp "$A/Contents/PlugIns/FinderUstaDuz.appex/Contents/MacOS/FinderUstaDuz" "$A/Contents/PlugIns/FinderUsta$d.appex/Contents/MacOS/FinderUsta$d"; done
echo "== simge"
perl -e 'alarm shift; exec @ARGV' 150 xcrun actool Simge/FinderUsta.icon --compile "$A/Contents/Resources" --platform macosx --minimum-deployment-target 12.0 --app-icon FinderUsta --output-partial-info-plist cikti/ara/simge.plist | grep -iE 'error|warning' || true
cp Simge/BaretTemplate.png Simge/BaretTemplate@2x.png "$A/Contents/Resources/"
ls -la "$A/Contents/Resources"; [ -f "$A/Contents/Resources/Assets.car" ]
if [ ! -f "$A/Contents/Resources/FinderUsta.icns" ]; then
  I=cikti/ara/FinderUsta.iconset; mkdir -p $I
  for s in 16 32 128 256 512; do sips -z $s $s Simge/simge.png --out $I/icon_${s}x$s.png >/dev/null; sips -z $((s*2)) $((s*2)) Simge/simge.png --out $I/icon_${s}x$s@2x.png >/dev/null; done
  iconutil -c icns $I -o "$A/Contents/Resources/FinderUsta.icns"
fi
# Names that films have on different Macs, depending on which other apps are installed. The last ones are how macOS calls them itself.
TURLER="org.matroska.mkv org.matroska.mk3d io.iina.mkv io.iina.webm io.iina.flash io.iina.avi io.iina.asf io.iina.wmv io.iina.3gpp io.iina.3gpp2 com.colliderli.iina.mkv com.colliderli.iina.webm com.colliderli.iina.flash com.colliderli.iina.avi com.colliderli.iina.wmv org.videolan.mkv org.videolan.webm org.videolan.flv org.videolan.flash-video org.videolan.avi org.videolan.wmv org.videolan.asf org.videolan.3gp org.webmproject.webm com.adobe.flash.video public.avi com.microsoft.windows-media-wmv com.microsoft.advanced-systems-format public.3gpp public.3gpp2"
DIZI=$(for t in $TURLER; do echo "<string>$t</string>"; done)
tur() { echo "<dict><key>UTTypeIdentifier</key><string>$1</string><key>UTTypeDescription</key><string>$2</string><key>UTTypeConformsTo</key><array><string>public.movie</string></array><key>UTTypeTagSpecification</key><dict><key>public.filename-extension</key><array><string>$3</string></array><key>public.mime-type</key><array><string>$4</string></array></dict></dict>"; }
cat > "$A/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>$E</string><key>CFBundleIdentifier</key><string>$ID</string><key>CFBundleName</key><string>$E</string><key>CFBundleDisplayName</key><string>$E</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>$V</string><key>CFBundleVersion</key><string>$NO</string><key>CFBundleDevelopmentRegion</key><string>tr</string>
<key>CFBundleIconName</key><string>FinderUsta</string><key>CFBundleIconFile</key><string>FinderUsta</string><key>LSMinimumSystemVersion</key><string>12.0</string><key>LSUIElement</key><true/><key>NSHighResolutionCapable</key><true/>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><true/></dict>
<key>NSAppleEventsUsageDescription</key><string>Finder Usta klasörlerinin görünümünü okur ve geri getirir.</string>
<key>NSRemovableVolumesUsageDescription</key><string>USB’deki gizli Mac dosyalarını silmek ve klasörleri birleştirmek için.</string><key>NSNetworkVolumesUsageDescription</key><string>Klasörleri birleştirmek ve medya bilgisini göstermek için.</string>
<key>UTImportedTypeDeclarations</key><array>$(tur org.matroska.mkv "Matroska video" mkv video/x-matroska)$(tur org.webmproject.webm "WebM video" webm video/webm)$(tur com.adobe.flash.video "Flash video" flv video/x-flv)</array>
<key>NSDesktopFolderUsageDescription</key><string>Klasörleri birleştirmek ve medya bilgisini göstermek için.</string><key>NSDocumentsFolderUsageDescription</key><string>Klasörleri birleştirmek ve medya bilgisini göstermek için.</string><key>NSDownloadsFolderUsageDescription</key><string>Klasörleri birleştirmek ve medya bilgisini göstermek için.</string>
</dict></plist>
P
ekbilgi() { # name, id, extension point, attributes, the class if it isn't called like the program
  cat > "$A/Contents/PlugIns/$1.appex/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>$1</string><key>CFBundleIdentifier</key><string>$ID.$2</string><key>CFBundleName</key><string>$E</string><key>CFBundleDisplayName</key><string>$E</string>
<key>CFBundlePackageType</key><string>XPC!</string><key>CFBundleShortVersionString</key><string>$V</string><key>CFBundleVersion</key><string>$NO</string><key>CFBundleDevelopmentRegion</key><string>tr</string><key>LSMinimumSystemVersion</key><string>12.0</string><key>LSUIElement</key><true/>
<key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>$3</string><key>NSExtensionPrincipalClass</key><string>${5:-$1}</string><key>NSExtensionAttributes</key><dict>$4</dict></dict>
</dict></plist>
P
}
ekbilgi FinderUstaMenu menu com.apple.FinderSync ""
ekbilgi FinderUstaBosalt bosalt com.apple.FinderSync ""
ekbilgi FinderUstaMedya medya com.apple.FinderSync ""
for d in $DUGMELER; do ekbilgi FinderUsta$d $(echo $d | tr A-Z a-z) com.apple.FinderSync "" FinderUstaDugme; done
ekbilgi FinderUstaKlasor klasor com.apple.quicklook.preview "<key>QLSupportedContentTypes</key><array><string>public.folder</string></array><key>QLSupportsSearchableItems</key><false/>"
ekbilgi FinderUstaZip zip com.apple.quicklook.preview "<key>QLSupportedContentTypes</key><array><string>public.zip-archive</string><string>com.pkware.zip-archive</string></array><key>QLSupportsSearchableItems</key><false/>"
ekbilgi FinderUstaResim resim com.apple.quicklook.thumbnail "<key>QLSupportedContentTypes</key><array>$DIZI</array><key>QLThumbnailMinimumDimension</key><integer>0</integer>"
ekbilgi FinderUstaFilm film com.apple.quicklook.preview "<key>QLSupportedContentTypes</key><array>$DIZI</array><key>QLSupportsSearchableItems</key><false/>"
cat > cikti/ara/ek.entitlements <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/><key>com.apple.security.files.user-selected.read-only</key><true/></dict></plist>
P
plutil -lint "$A/Contents/Info.plist" "$A"/Contents/PlugIns/*/Contents/Info.plist
# Without a paid Apple account macOS would forget the permissions with every new version. The fixed rule ties them to the name instead.
for x in menu:Menu resim:Resim film:Film bosalt:Bosalt medya:Medya klasor:Klasor zip:Zip duz:Duz filmler:Filmler yeniler:Yeniler gizli:Gizli; do codesign --force --sign - --identifier $ID.${x%:*} --entitlements cikti/ara/ek.entitlements -r="designated => identifier \"$ID.${x%:*}\"" "$A/Contents/PlugIns/FinderUsta${x#*:}.appex"; done
codesign --force --sign - --identifier $ID -r="designated => identifier \"$ID\"" "$A"
codesign --verify --strict "$A"; codesign -d -r- "$A" 2>&1 | tail -1; lipo -archs "$A/Contents/MacOS/$E"
echo "== paket"
mkdir -p cikti/dmg; ditto "$A" "cikti/dmg/$E.app"; ln -s /Applications cikti/dmg/Applications
hdiutil create -volname "$E" -srcfolder cikti/dmg -format UDZO -ov "cikti/Finder-Usta-$V.dmg" >/dev/null; ls -la cikti/*.dmg
