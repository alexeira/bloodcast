#!/bin/sh
# Builds the app and installs it for this user alone, under ~/.local or the folder given.
set -eu
cd "$(dirname "$0")/.."
into=${1:-$HOME/.local}

blood pkg fetch
blood build -o "$into/bin/bloodcast.new"
mv "$into/bin/bloodcast.new" "$into/bin/bloodcast"

shared=$into/share/bloodcast/assets
mkdir -p "$shared" "$into/share/applications" "$into/share/icons/hicolor/512x512/apps"
cp -R assets/fonts assets/news assets/mark.png assets/icon.png "$shared/"
cp assets/icon.png "$into/share/icons/hicolor/512x512/apps/bloodcast.png"
sed "s|^Exec=bloodcast|Exec=$into/bin/bloodcast|" assets/linux/bloodcast.desktop > "$into/share/applications/bloodcast.desktop"

echo "installed in $into/bin/bloodcast"
[ -e /etc/udev/rules.d/70-bloodcast.rules ] || cat <<'WORDS'
to record clicks, and have the zooms that come from them:
  sudo cp assets/linux/70-bloodcast.rules /etc/udev/rules.d/
  sudo udevadm control --reload && sudo udevadm trigger -s input
WORDS
