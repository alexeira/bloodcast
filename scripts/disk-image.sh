#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

app=${1:?usage: scripts/disk-image.sh APP OUT.dmg}
out=${2:?usage: scripts/disk-image.sh APP OUT.dmg}
volume_name_that_the_layout_remembers="Install Bloodcast"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/Bloodcast.app"
ln -s /Applications "$stage/Applications"
cp assets/installer/background.tiff "$stage/.background.tiff"
cp assets/installer/window-layout "$stage/.DS_Store"
rm -f "$out"
hdiutil create -quiet -volname "$volume_name_that_the_layout_remembers" -srcfolder "$stage" -format UDZO "$out"
