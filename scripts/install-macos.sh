#!/bin/bash
# Builds the app and installs it in Applications, so it opens from Spotlight without a Terminal window.
# Run it again to update the installed copy. Another folder can be given: scripts/install-macos.sh ~/Applications
set -euo pipefail
cd "$(dirname "$0")/.."

name="Ctrl+C to Are.na"
destination="${1:-/Applications}/$name.app"

# Plain-text match: the “+” in the name means something else to pgrep
if ps -axo command= | grep -xF "$destination/Contents/MacOS/ctrlc2arena" >/dev/null; then
	echo "“${name}” is open. Quit it and run this again." >&2
	exit 1
fi

# The latest tag goes in the bundle. As in releases, the About dialog only shows it when this is exactly that version.
tag=$(git describe --tags --abbrev=0 2>/dev/null || echo v0.0.0)
about=$(git describe --tags --exact-match 2>/dev/null || echo dev)

# Built in a temporary folder, which Spotlight doesn't index, so only the installed copy shows up
work=$(mktemp -d)
app="$work/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/icon.iconset"

echo "Building…"
go build -ldflags="-s -w -X main.version=${about#v}" -o "$app/Contents/MacOS/ctrlc2arena" .

for size in 16 32 128 256 512; do
	sips -z $size $size Icon.png --out "$work/icon.iconset/icon_${size}x${size}.png" >/dev/null
	sips -z $((size * 2)) $((size * 2)) Icon.png --out "$work/icon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$work/icon.iconset" -o "$app/Contents/Resources/icon.icns"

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
	<string>${tag#v}</string>
	<key>CFBundleVersion</key>
	<string>${tag#v}</string>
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

# Signed for this Mac only. To share the app without a warning, it would need an Apple developer certificate.
codesign --force --sign - "$app"

# The old copy moves to the temporary folder, which macOS empties by itself
mkdir -p "$(dirname "$destination")"
if [ -e "$destination" ]; then
	mv "$destination" "$work/previous.app"
fi
ditto "$app" "$destination"
mdimport "$destination"

echo "Installed in $destination"
echo "Open it from Spotlight (⌘ Space) by typing “ctrl”."
