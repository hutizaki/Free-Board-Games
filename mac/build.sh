#!/usr/bin/env bash
# Builds "Free Board Games.app" from mac/main.swift with the Swift compiler that
# ships with Xcode's command line tools. No Xcode project, no dependencies.
#
#   bash mac/build.sh            build into mac/build/
#   bash mac/build.sh --open     build, then launch it against the live site
#
# To try it against a local dev server (npm run dev):
#   open "mac/build/Free Board Games.app" --args --url http://localhost:5173/
#
# The app is signed ad hoc, so it runs on this Mac. Another Mac will refuse it
# until it is signed with a Developer ID; that is out of scope here.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
app="$here/build/Free Board Games.app"
icon_src="$here/../public/web-app-manifest-512x512.png"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$here/Info.plist" "$app/Contents/Info.plist"

swiftc -O -swift-version 5 \
  -target "$(uname -m)-apple-macos13.0" \
  -framework AppKit -framework WebKit \
  -o "$app/Contents/MacOS/FreeBoardGames" "$here/main.swift"

# App icon from the site's 512px icon. A missing icon is cosmetic, so a failure
# here warns and carries on rather than failing the build.
if [ -f "$icon_src" ]; then
  iconset="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$iconset"
  for s in 16 32 128 256 512; do
    sips -z $s $s "$icon_src" --out "$iconset/icon_${s}x${s}.png" >/dev/null
    d=$((s * 2)); [ $d -le 512 ] && sips -z $d $d "$icon_src" --out "$iconset/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$iconset" -o "$app/Contents/Resources/AppIcon.icns" || echo "warning: icon not built; the app uses the generic icon"
fi

codesign --force --sign - "$app"
echo "Built: $app"

if [ "${1:-}" = "--open" ]; then open "$app"; fi
