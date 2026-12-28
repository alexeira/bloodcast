#!/bin/sh
# Builds the app for Linux in dist/linux: the folder Bloodcast, which holds all of its own, and the packages of it.
# From source, for yourself: scripts/linux-app.sh && dist/linux/Bloodcast/install.sh
# What is handed out is built by scripts/linux-release.sh, on an old system, so that it opens on most.
set -eu
cd "$(dirname "$0")/.."

out=dist/linux
app=$out/Bloodcast
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
build=${BLOODCAST_BUILD:-$(date +%Y%m%d%H%M)}
feed=${BLOODCAST_FEED:-}
commit=${BLOODCAST_COMMIT:-}
renderer=/usr/local/lib/libwgpu_native.so

stop() {
  echo "linux-app: $*" >&2
  exit 1
}

[ -f "$renderer" ] || stop "wgpu-native 29 is needed in /usr/local: scripts/wgpu.sh puts it there"
command -v patchelf >/dev/null || stop "patchelf is needed"

rm -rf "$out"
mkdir -p "$app/assets" "$app/linux"
blood pkg fetch
BLOOD_CPU=generic blood build -o "$app/bloodcast"
cp "$renderer" "$app/"
patchelf --set-rpath '$ORIGIN' "$app/bloodcast"
cp -R assets/fonts assets/news assets/mark.png assets/icon.png "$app/assets/"
cp assets/linux/bloodcast.desktop assets/linux/*.rules "$app/linux/"
cp assets/linux/install.sh "$app/"
cp LICENSE NOTICE "$app/"
[ -n "${BLOODCAST_WITHOUT_EARS:-}" ] || scripts/ears.sh "$app/bloodcast-ears"

# What the app knows about itself: without a feed it never connects to anything.
describe() {
  printf '{"version":"%s","build":%s,"commit":"%s","feed":"%s"}' "$version" "$build" "$commit" "$1" >"$2/RELEASE.json"
}

describe "$feed" "$app"
tar -czf "$out/Bloodcast-linux-$(uname -m).tar.gz" --owner=0 --group=0 -C "$out" Bloodcast
echo "built $app"

command -v dpkg-deb >/dev/null || exit 0
root=$out/deb
mkdir -p "$root/DEBIAN" "$root/usr/lib/udev/rules.d" "$root/usr/bin" "$root/usr/share/applications" "$root/usr/share/icons/hicolor/512x512/apps" "$root/usr/share/doc/bloodcast"
cp -R "$app" "$root/usr/lib/bloodcast"
rm "$root/usr/lib/bloodcast/install.sh"
# The packages of the system keep it up to date, and not itself.
describe "" "$root/usr/lib/bloodcast"
cp assets/linux/70-bloodcast.rules "$root/usr/lib/udev/rules.d/"
ln -s ../lib/bloodcast/bloodcast "$root/usr/bin/bloodcast"
cp assets/linux/bloodcast.desktop "$root/usr/share/applications/"
cp assets/icon.png "$root/usr/share/icons/hicolor/512x512/apps/bloodcast.png"
cp LICENSE "$root/usr/share/doc/bloodcast/copyright"
arch=$(dpkg --print-architecture)
cat >"$root/DEBIAN/control" <<C
Package: bloodcast
Version: $(echo "$version" | sed 's/-/~/')
Architecture: $arch
Maintainer: alexeira <https://github.com/alexeira/bloodcast>
Section: video
Priority: optional
Homepage: https://bloodcast.alexeira.com
Installed-Size: $(du -sk "$root/usr" | cut -f1)
Depends: libc6 (>= 2.35), libpipewire-0.3-0 | libpipewire-0.3-0t64, libgstreamer1.0-0 | libgstreamer1.0-0t64, libgstreamer-plugins-base1.0-0 | libgstreamer-plugins-base1.0-0t64, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good, gstreamer1.0-plugins-bad, gstreamer1.0-plugins-ugly, gstreamer1.0-libav, gstreamer1.0-pipewire, libgdk-pixbuf-2.0-0, libpangocairo-1.0-0, libcairo2, libfontconfig1, libfreetype6, libharfbuzz0b, libegl1, libopengl0, libglib2.0-0 | libglib2.0-0t64, libsoup-3.0-0, libssl3 | libssl3t64, libwayland-client0, libxkbcommon0, libxcb1, libxcb-randr0, libvulkan1, mesa-vulkan-drivers | vulkan-icd, xdg-desktop-portal
Recommends: wl-clipboard
Description: records the screen, with a camera that follows you
 Bloodcast records a screen or a window, zooms in on your clicks, and cuts,
 captions and exports the video. For Wayland.
C
cat >"$root/DEBIAN/postinst" <<'C'
#!/bin/sh
set -e
if command -v udevadm >/dev/null; then udevadm control --reload && udevadm trigger -s input || true; fi
C
chmod 755 "$root/DEBIAN/postinst"
dpkg-deb --root-owner-group -Zxz --build "$root" "$out/bloodcast_$arch.deb" >/dev/null
rm -rf "$root"
echo "built $out/bloodcast_$arch.deb"
