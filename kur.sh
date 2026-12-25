#!/bin/bash
# Builds "Finder Usta.app" for both kinds of Mac and packs it into a disk image. Runs in a fresh checkout.
set -euo pipefail
cd "$(dirname "$0")"
V=1.1.2; NO="${GITHUB_RUN_NUMBER:-1}"; ID=local.finderusta.app; E="Finder Usta"
mkdir -p cikti/ara; A="cikti/$E.app"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
echo "== kurallar"; xcrun swiftc -O -parse-as-library Kaynak/Takip.swift Kaynak/Yilan.swift Test/kurallar.swift -o cikti/ara/kurallar; cikti/ara/kurallar
echo "== uygulama"
for m in arm64 x86_64; do xcrun swiftc -O -target $m-apple-macos13.0 -module-name FinderUsta Kaynak/*.swift -o cikti/ara/$m; done
lipo -create cikti/ara/arm64 cikti/ara/x86_64 -output "$A/Contents/MacOS/$E"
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
</dict></plist>
P
plutil -lint "$A/Contents/Info.plist"
# Without a paid Apple account macOS would forget the permissions with every new version. The fixed rule ties them to the name instead.
codesign --force --sign - --identifier $ID -r="designated => identifier \"$ID\"" "$A"
codesign --verify --strict "$A"; codesign -d -r- "$A" 2>&1 | tail -1; lipo -archs "$A/Contents/MacOS/$E"
echo "== paket"
mkdir -p cikti/dmg; ditto "$A" "cikti/dmg/$E.app"; ln -s /Applications cikti/dmg/Applications
hdiutil create -volname "$E" -srcfolder cikti/dmg -format UDZO -ov "cikti/Finder-Usta-$V.dmg" >/dev/null; ls -la cikti/*.dmg
