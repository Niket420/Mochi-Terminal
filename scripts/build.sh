#!/bin/bash
# Builds the Mac app and the zip the website installs. Needs only Apple's command line tools.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="${OUT:-dist}"
APP="$OUT/Mochi Terminal.app"
RES="$APP/Contents/Resources"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$RES"

swift build -c release --arch arm64 ${SWIFTFLAGS:-}
BIN="$(swift build -c release --arch arm64 --show-bin-path)"
cp "$BIN/Mochi" "$APP/Contents/MacOS/Mochi"
strip -x "$APP/Contents/MacOS/Mochi"
cp -R "$BIN/SwiftTerm_SwiftTerm.bundle" "$RES/"      # the graphics-chip shaders

cp index.html sounds.js CREDITS.md "$RES/"
cp -R shell "$RES/"
cp .build/checkouts/SwiftTerm/LICENSE "$RES/SwiftTerm-LICENSE.txt"

icons=$(mktemp -d)/icon.iconset
mkdir "$icons"
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon.png --out "$icons/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) build/icon.png --out "$icons/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$RES/icon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Mochi Terminal</string>
  <key>CFBundleIdentifier</key><string>app.mochi.terminal</string>
  <key>CFBundleExecutable</key><string>Mochi</string>
  <key>CFBundleIconFile</key><string>icon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION:-0.2.0}</string>
  <key>CFBundleVersion</key><string>2</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

codesign --force --sign - "$APP"
ditto -c -k --norsrc --keepParent "$APP" "$OUT/Mochi-Terminal-arm64.zip"
du -sh "$APP" "$OUT/Mochi-Terminal-arm64.zip"
