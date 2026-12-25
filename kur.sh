#!/bin/bash
# Builds "Finder Usta.app" for both kinds of Mac and packs it into a disk image. Runs in a fresh checkout.
set -euo pipefail
cd "$(dirname "$0")"
V=1.3; NO="${GITHUB_RUN_NUMBER:-1}"; ID=local.finderusta.app; E="Finder Usta"
mkdir -p cikti/ara; A="cikti/$E.app"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
echo "== kurallar"; xcrun swiftc -O -parse-as-library Kaynak/Takip.swift Kaynak/Yilan.swift Kaynak/Birlesme.swift Test/kurallar.swift -o cikti/ara/kurallar; cikti/ara/kurallar
echo "== uygulama"
for m in arm64 x86_64; do xcrun swiftc -O -target $m-apple-macos13.0 -module-name FinderUsta Kaynak/*.swift -o cikti/ara/$m; done
lipo -create cikti/ara/arm64 cikti/ara/x86_64 -output "$A/Contents/MacOS/$E"
# The entry in Finder's menu is a program of its own inside the app.
M="$A/Contents/PlugIns/FinderUstaMenu.appex"; mkdir -p "$M/Contents/MacOS"
for m in arm64 x86_64; do xcrun swiftc -O -target $m-apple-macos13.0 -parse-as-library -application-extension -module-name FinderUstaMenu Ek/Menu.swift -Xlinker -e -Xlinker _NSExtensionMain -o cikti/ara/ek-$m; done
lipo -create cikti/ara/ek-arm64 cikti/ara/ek-x86_64 -output "$M/Contents/MacOS/FinderUstaMenu"
echo "== simge"
perl -e 'alarm shift; exec @ARGV' 150 xcrun actool Simge/FinderUsta.icon --compile "$A/Contents/Resources" --platform macosx --minimum-deployment-target 13.0 --app-icon FinderUsta --output-partial-info-plist cikti/ara/simge.plist | grep -iE 'error|warning' || true
ls -la "$A/Contents/Resources"; [ -f "$A/Contents/Resources/Assets.car" ]
if [ ! -f "$A/Contents/Resources/FinderUsta.icns" ]; then
  I=cikti/ara/FinderUsta.iconset; mkdir -p $I
  for s in 16 32 128 256 512; do sips -z $s $s Simge/simge.png --out $I/icon_${s}x$s.png >/dev/null; sips -z $((s*2)) $((s*2)) Simge/simge.png --out $I/icon_${s}x$s@2x.png >/dev/null; done
  iconutil -c icns $I -o "$A/Contents/Resources/FinderUsta.icns"
fi
cat > "$A/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>$E</string><key>CFBundleIdentifier</key><string>$ID</string><key>CFBundleName</key><string>$E</string><key>CFBundleDisplayName</key><string>$E</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>$V</string><key>CFBundleVersion</key><string>$NO</string><key>CFBundleDevelopmentRegion</key><string>tr</string>
<key>CFBundleIconName</key><string>FinderUsta</string><key>CFBundleIconFile</key><string>FinderUsta</string><key>LSMinimumSystemVersion</key><string>13.0</string><key>LSUIElement</key><true/><key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Finder Usta klasörlerinin görünümünü okur ve geri getirir.</string>
<key>NSRemovableVolumesUsageDescription</key><string>USB’deki gizli Mac dosyalarını silmek ve klasörleri birleştirmek için.</string><key>NSNetworkVolumesUsageDescription</key><string>Aynı isimli klasörleri birleştirmek için.</string>
<key>NSDesktopFolderUsageDescription</key><string>Aynı isimli klasörleri birleştirmek için.</string><key>NSDocumentsFolderUsageDescription</key><string>Aynı isimli klasörleri birleştirmek için.</string><key>NSDownloadsFolderUsageDescription</key><string>Aynı isimli klasörleri birleştirmek için.</string>
</dict></plist>
P
cat > "$M/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>FinderUstaMenu</string><key>CFBundleIdentifier</key><string>$ID.menu</string><key>CFBundleName</key><string>$E</string><key>CFBundleDisplayName</key><string>$E</string>
<key>CFBundlePackageType</key><string>XPC!</string><key>CFBundleShortVersionString</key><string>$V</string><key>CFBundleVersion</key><string>$NO</string><key>CFBundleDevelopmentRegion</key><string>tr</string><key>LSMinimumSystemVersion</key><string>13.0</string><key>LSUIElement</key><true/>
<key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>com.apple.FinderSync</string><key>NSExtensionPrincipalClass</key><string>FinderUstaMenu</string><key>NSExtensionAttributes</key><dict/></dict>
</dict></plist>
P
cat > cikti/ara/ek.entitlements <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/></dict></plist>
P
plutil -lint "$A/Contents/Info.plist" "$M/Contents/Info.plist"
# Without a paid Apple account macOS would forget the permissions with every new version. The fixed rule ties them to the name instead.
codesign --force --sign - --identifier $ID.menu --entitlements cikti/ara/ek.entitlements -r="designated => identifier \"$ID.menu\"" "$M"
codesign --force --sign - --identifier $ID -r="designated => identifier \"$ID\"" "$A"
codesign --verify --strict "$A"; codesign -d -r- "$A" 2>&1 | tail -1; lipo -archs "$A/Contents/MacOS/$E"
echo "== paket"
mkdir -p cikti/dmg; ditto "$A" "cikti/dmg/$E.app"; ln -s /Applications cikti/dmg/Applications
hdiutil create -volname "$E" -srcfolder cikti/dmg -format UDZO -ov "cikti/Finder-Usta-$V.dmg" >/dev/null; ls -la cikti/*.dmg
