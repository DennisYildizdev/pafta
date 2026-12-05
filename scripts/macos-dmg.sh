#!/bin/bash
# macOS kurulum dosyası üretir: dist/Pafta-<sürüm>-macos.dmg
# İçinde Apple Silicon ve Intel'de çalışan (universal) Pafta.app ve Applications kısayolu var.
# Gerekenler: Xcode komut satırı araçları, `rustup target add aarch64-apple-darwin x86_64-apple-darwin`
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)
OUT=target/macos
APP="$OUT/Pafta.app"
DMG="dist/Pafta-$VERSION-macos.dmg"

rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$OUT/Pafta.iconset" dist

for t in aarch64-apple-darwin x86_64-apple-darwin; do
    cargo build --release --target "$t"
done
lipo -create -output "$APP/Contents/MacOS/pafta" \
    target/aarch64-apple-darwin/release/pafta target/x86_64-apple-darwin/release/pafta

# Simge: src/icon.rs çiziminden .icns
cargo run --quiet --release --example macos_simge -- "$OUT/tga"
for f in "$OUT"/tga/*.tga; do
    sips -s format png "$f" --out "$OUT/Pafta.iconset/$(basename "${f%.tga}").png" >/dev/null
done
iconutil -c icns "$OUT/Pafta.iconset" -o "$APP/Contents/Resources/Pafta.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Pafta</string>
    <key>CFBundleDisplayName</key><string>Pafta</string>
    <key>CFBundleIdentifier</key><string>dev.dennisyildiz.pafta</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleExecutable</key><string>pafta</string>
    <key>CFBundleIconFile</key><string>Pafta</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key><string>Pafta Design</string>
            <key>CFBundleTypeExtensions</key><array><string>pafta</string></array>
            <key>CFBundleTypeRole</key><string>Editor</string>
        </dict>
    </array>
</dict>
</plist>
PLIST

# Apple Developer imzası yok: yerel (ad-hoc) imza, Apple Silicon'da açılabilmesi için.
codesign --force --deep --sign - "$APP"

STAGE="$OUT/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "Pafta $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG" >/dev/null
echo "$DMG ($(du -h "$DMG" | cut -f1))"
