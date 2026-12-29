#!/bin/sh
# Puts wgpu-native, which Blood's interface draws with on Linux, in /usr/local, where Blood looks for it.
set -eu
version=v29.0.0.0
case $(uname -m) in
x86_64) sha256=cf614af80f23c6364a13f6569e7ae4ca7367ebf6062e3d3d6e80e205264636b4 ;;
aarch64) sha256=d763c855a15ab77d43638769514e4cb24b2ab025928160ffbd8b791b1d5a083f ;;
*) echo "wgpu: there is none for $(uname -m)" >&2 && exit 1 ;;
esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/wgpu.zip" "https://github.com/gfx-rs/wgpu-native/releases/download/$version/wgpu-linux-$(uname -m)-release.zip"
echo "$sha256  $work/wgpu.zip" | sha256sum -c --quiet
unzip -q "$work/wgpu.zip" -d "$work"
install -d /usr/local/include/webgpu /usr/local/lib
install -m 644 "$work"/include/webgpu/* /usr/local/include/webgpu/
install -m 755 "$work/lib/libwgpu_native.so" /usr/local/lib/
if command -v ldconfig >/dev/null; then ldconfig; fi
