#!/usr/bin/env bash
# Regenerates the app icon PNGs, the DMG volume icon and the DMG background. Requires `brew install resvg`.
set -euo pipefail
cd "$(dirname "$0")/.."
SET=CoperaAgentAwake/Assets.xcassets/AppIcon.appiconset
mkdir -p "$SET"
resvg -w 1024 Branding/AppIcon.svg Branding/AppIcon-1024.png
for size in 16 32 128 256 512; do
  resvg -w "$size" Branding/AppIcon.svg "$SET/icon_${size}x${size}.png"
  resvg -w "$((size * 2))" Branding/AppIcon.svg "$SET/icon_${size}x${size}@2x.png"
done

TMP="$(mktemp -d)"
cp -R "$SET" "$TMP/VolumeIcon.iconset"
iconutil -c icns -o Branding/VolumeIcon.icns "$TMP/VolumeIcon.iconset"

resvg --use-font-file /System/Library/Fonts/SFNS.ttf -w 660 Branding/dmg-background.svg Branding/dmg-background.png
resvg --use-font-file /System/Library/Fonts/SFNS.ttf -w 1320 Branding/dmg-background.svg "Branding/dmg-background@2x.png"
