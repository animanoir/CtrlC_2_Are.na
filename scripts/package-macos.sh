#!/bin/bash
# Wraps a built binary in a macOS app, with its icon, so it opens without a Terminal window.
# Used by install-macos.sh and by the release workflow: scripts/package-macos.sh <binary> <version> <folder>
set -euo pipefail

binary="$1"
version="$2"
name="Ctrl+C to Are.na"
app="$3/$name.app"
icon="$(dirname "$0")/../Icon.png"

# macOS only takes numbers here, and builds without a tag are called "dev"
[[ "$version" =~ ^[0-9] ]] || version="0.0.0"

iconset="$(mktemp -d)/icon.iconset"
mkdir -p "$iconset" "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/ctrlc2arena"
chmod +x "$app/Contents/MacOS/ctrlc2arena"

for size in 16 32 128 256 512; do
	sips -z $size $size "$icon" --out "$iconset/icon_${size}x${size}.png" >/dev/null
	sips -z $((size * 2)) $((size * 2)) "$icon" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$app/Contents/Resources/icon.icns"

# LSAppNapIsDisabled: macOS slows down apps it can't see, and this one has to keep watching the clipboard
cat >"$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key>
	<string>$name</string>
	<key>CFBundleDisplayName</key>
	<string>$name</string>
	<key>CFBundleIdentifier</key>
	<string>io.github.animanoir.ctrlc2arena</string>
	<key>CFBundleExecutable</key>
	<string>ctrlc2arena</string>
	<key>CFBundleIconFile</key>
	<string>icon.icns</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleShortVersionString</key>
	<string>$version</string>
	<key>CFBundleVersion</key>
	<string>$version</string>
	<key>LSApplicationCategoryType</key>
	<string>public.app-category.productivity</string>
	<key>LSAppNapIsDisabled</key>
	<true/>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST
plutil -lint -s "$app/Contents/Info.plist"

# Signing the whole app keeps macOS from calling a downloaded copy damaged. Without an Apple developer certificate it
# still warns the first time (see the README).
codesign --force --sign - "$app"
