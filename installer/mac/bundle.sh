#!/bin/sh
# OBSOS-ja.app を作る: bundle.sh <obsosの実行ファイル> <版> <出力フォルダー>
set -eu
bin=$1 ver=$2 out=$3
app="$out/OBSOS-ja.app"; here=$(cd "$(dirname "$0")/../.." && pwd)
rm -rf "$app"; mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/obsos"
# NOTICEはResourcesに置く(platform.rs の notice_path が探す)
cp "$here/docs/NOTICE.md" "$here/LICENSE-MIT" "$here/LICENSE-APACHE" "$app/Contents/Resources/"
set_=$(mktemp -d)/obsos.iconset; mkdir "$set_"
i="$here/assets/icons/obsos"
cp "$i-16.png" "$set_/icon_16x16.png";   cp "$i-32.png" "$set_/icon_16x16@2x.png"
cp "$i-32.png" "$set_/icon_32x32.png";   cp "$i-64.png" "$set_/icon_32x32@2x.png"
cp "$i-128.png" "$set_/icon_128x128.png"; cp "$i-256.png" "$set_/icon_128x128@2x.png"
cp "$i-256.png" "$set_/icon_256x256.png"
iconutil -c icns "$set_" -o "$app/Contents/Resources/obsos.icns"
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>OBSOS-ja</string>
<key>CFBundleDisplayName</key><string>OBSOS-ja</string>
<key>CFBundleIdentifier</key><string>io.github.rareutsu-cui.obsos-ja</string>
<key>CFBundleExecutable</key><string>obsos</string>
<key>CFBundleIconFile</key><string>obsos</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$ver</string>
<key>CFBundleVersion</key><string>$ver</string>
<key>CFBundleDevelopmentRegion</key><string>ja</string>
<key>CFBundleLocalizations</key><array><string>ja</string><string>en</string><string>ru</string></array>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
plutil -lint "$app/Contents/Info.plist"
# Appleの開発者登録なしの署名(同じMacの中での整合だけを保証する)
codesign --force --deep -s - "$app"
codesign --verify --verbose "$app"
