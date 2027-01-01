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

echo "Building…"
go build -ldflags="-s -w -X main.version=${about#v}" -o "$work/ctrlc2arena" .
scripts/package-macos.sh "$work/ctrlc2arena" "${tag#v}" "$work"

# The old copy moves to the temporary folder, which macOS empties by itself
mkdir -p "$(dirname "$destination")"
if [ -e "$destination" ]; then
	mv "$destination" "$work/previous.app"
fi
ditto "$app" "$destination"
mdimport "$destination"

echo "Installed in $destination"
echo "Open it from Spotlight (⌘ Space) by typing “ctrl”."
