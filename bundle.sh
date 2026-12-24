#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=Bloodcast.app
ad_hoc=-
signing_identity=${1:-$ad_hoc}
build_that_refreshes_the_icon_cache=$(date +%Y%m%d.%H%M)
any_apple_silicon=generic
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
BLOOD_CPU=$any_apple_silicon blood build -o "$app/Contents/MacOS/Bloodcast"
cp -R assets/fonts assets/mark.png "$app/Contents/Resources/"

icons=$(mktemp -d)/Bloodcast.iconset
mkdir -p "$icons"
for s in 16 32 128 256 512; do
  sips -z $s $s assets/icon.png --out "$icons/icon_${s}x$s.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) assets/icon.png --out "$icons/icon_${s}x$s@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/Bloodcast.icns"

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Bloodcast</string>
<key>CFBundleIdentifier</key><string>dev.bloodcast.app</string>
<key>CFBundleExecutable</key><string>Bloodcast</string>
<key>CFBundleIconFile</key><string>Bloodcast</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>$build_that_refreshes_the_icon_cache</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSScreenCaptureUsageDescription</key><string>Bloodcast records the screen or window you choose. Recordings stay on this Mac.</string>
</dict></plist>
PLIST

codesign --force --sign "$signing_identity" "$app"
echo "built $app"
if [ "$signing_identity" = "$ad_hoc" ]; then
  echo "signed ad hoc: macOS will ask for the screen recording permission again"
fi
