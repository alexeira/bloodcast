#!/bin/sh
# Installs the folder this stands in for this user alone, under ~/.local, or takes that away with --remove.
set -eu
from=$(cd "$(dirname "$0")" && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
app=$data/bloodcast/app
command=$HOME/.local/bin/bloodcast
entry=$data/applications/bloodcast.desktop

if [ "${1:-}" = --remove ]; then
  rm -rf "$app"
  rm -f "$command" "$entry"
  echo "bloodcast is gone. your recordings and settings stay where they were."
  exit
fi

mkdir -p "$data/bloodcast" "$(dirname "$command")" "$(dirname "$entry")"
if [ "$from" != "$app" ]; then
  # Whole or not at all: the old copy only goes once the new one is there.
  rm -rf "$app.new" "$app.old"
  cp -R "$from" "$app.new"
  if [ -e "$app" ]; then mv "$app" "$app.old"; fi
  mv "$app.new" "$app"
  rm -rf "$app.old"
fi
ln -sf "$app/bloodcast" "$command"
# The icon by its path: a desktop that keeps a list of icons would not see a new one.
sed "s|^Exec=bloodcast|Exec=\"$app/bloodcast\"|; s|^Icon=.*|Icon=$app/assets/icon.png|" "$app/linux/bloodcast.desktop" >"$entry"
if command -v update-desktop-database >/dev/null; then update-desktop-database -q "$data/applications" || true; fi
echo "installed in $app"

missing=$(ldd "$app/bloodcast" | awk '/not found/ { print $1 }' | sort -u | tr '\n' ' ')
[ -z "$missing" ] || printf '\nyour system is missing what it needs to open: %s\nhow to install it: https://github.com/alexeira/bloodcast#linux\n' "$missing"
if [ ! -e /etc/udev/rules.d/70-bloodcast.rules ] && [ ! -e /usr/lib/udev/rules.d/70-bloodcast.rules ]; then
  cat <<W

to record your clicks, and have the zooms that follow them:
  sudo cp "$app/linux/70-bloodcast.rules" /etc/udev/rules.d/
  sudo udevadm control --reload && sudo udevadm trigger -s input
W
fi
