#!/bin/bash
# Bikin build/Lumo.app
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product Lumo
APP=build/Lumo.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/Lumo" "$APP/Contents/MacOS/Lumo"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>io.github.alekalekalekwk.Lumo</string>
    <key>CFBundleName</key><string>Lumo</string>
    <key>CFBundleExecutable</key><string>Lumo</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
CERT="Lumo Local Signing"
if security find-certificate -c "$CERT" >/dev/null 2>&1; then
    codesign --force --sign "$CERT" "$APP"
else
    echo "Tanpa sertifikat lokal: izin Accessibility bakal reset setiap habis build."
    echo "Jalankan scripts/create-signing-cert.sh sekali buat menghindarinya."
    codesign --force --sign - "$APP"
fi
echo "Jadi: $APP"
