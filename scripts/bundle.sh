#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

app=Bloodcast.app
ad_hoc=-
signing_identity=${1:-$ad_hoc}
signing_keychain=${BLOODCAST_KEYCHAIN:-}
update_feed_only_in_official_builds=${BLOODCAST_FEED:-}
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
build_that_refreshes_the_icon_cache=${BLOODCAST_BUILD:-$(date +%Y%m%d.%H%M)}
any_apple_silicon=generic
oldest_macos=15

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
blood pkg fetch
BLOOD_CPU=$any_apple_silicon blood build -o "$app/Contents/MacOS/Bloodcast"
cp -R assets/fonts assets/mark.png assets/news "$app/Contents/Resources/"
cp NOTICE "$app/Contents/Resources/"
spanish_permission_words=assets/es.lproj
cp -R "$spanish_permission_words" "$app/Contents/Resources/"
helper=$app/Contents/MacOS/bloodcast-ears
if [ -z "${BLOODCAST_WITHOUT_EARS:-}" ]; then
  scripts/ears.sh "$helper"
fi

icons=$(mktemp -d)/Bloodcast.iconset
mkdir -p "$icons"
for s in 16 32 128 256 512; do
  sips -z $s $s assets/icon.png --out "$icons/icon_${s}x$s.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) assets/icon.png --out "$icons/icon_${s}x$s@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/Bloodcast.icns"

plist=$app/Contents/Info.plist
set_plist() {
  /usr/libexec/PlistBuddy -c "Add :$1 $2 $3" "$plist" >/dev/null
}
set_plist CFBundleName string Bloodcast
set_plist CFBundleIdentifier string dev.bloodcast.app
set_plist CFBundleDevelopmentRegion string en
set_plist CFBundleLocalizations array ""
set_plist CFBundleLocalizations: string en
set_plist CFBundleLocalizations: string es
set_plist CFBundleExecutable string Bloodcast
set_plist CFBundleIconFile string Bloodcast
set_plist CFBundlePackageType string APPL
set_plist CFBundleShortVersionString string "${version%%-*}"
set_plist CFBundleVersion string "$build_that_refreshes_the_icon_cache"
set_plist LSMinimumSystemVersion string "$oldest_macos.0"
set_plist NSHighResolutionCapable bool true
set_plist NSScreenCaptureUsageDescription string "Bloodcast records the screen or window you choose. Recordings stay on this Mac."
set_plist NSMicrophoneUsageDescription string "Bloodcast records the microphone you choose, to put your voice in the video. It stays on this Mac."
set_plist NSCameraUsageDescription string "Bloodcast records the camera you choose, to show you in the video. It stays on this Mac."
set_plist NSCameraUseContinuityCameraDeviceType bool true
if [ -n "$update_feed_only_in_official_builds" ]; then
  set_plist BloodcastFeed string "$update_feed_only_in_official_builds"
fi

sign() {
  if [ -n "$signing_keychain" ]; then
    codesign --force --sign "$signing_identity" --keychain "$signing_keychain" "$@"
  else
    codesign --force --sign "$signing_identity" "$@"
  fi
}
if [ -f "$helper" ]; then
  sign --identifier dev.bloodcast.app.ears "$helper"
fi
sign "$app"
echo "built $app"
if [ "$signing_identity" = "$ad_hoc" ]; then
  echo "signed ad hoc: macOS will ask for the screen recording permission again"
fi
