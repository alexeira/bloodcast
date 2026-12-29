#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

repo=alexeira/bloodcast
keys=${BLOODCAST_KEYS:-$HOME/Library/Application Support/bloodcast-release}
feed=${BLOODCAST_FEED:-https://github.com/$repo/releases/latest/download}
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
build=${BLOODCAST_BUILD:-$(date +%Y%m%d.%H%M)}
out=dist/$version
windows_zip=dist/windows.zip
linux_built=dist/linux
linux_pack=Bloodcast-linux-x86_64.tar.gz
linux_deb=bloodcast_amd64.deb
linux_description=update-linux-x86_64.json
oldest_windows_build=22000
publish=false
only_the_mac_changed=false
for option in "$@"; do
  case $option in
  --publish) publish=true ;;
  --keep-windows) only_the_mac_changed=true ;;
  *) echo "usage: scripts/release.sh [--keep-windows] [--publish]" >&2 && exit 2 ;;
  esac
done

stop() {
  echo "release: $*" >&2
  exit 1
}

refuse_to_publish_half_done_work() {
  [ -z "$(git status --porcelain)" ] || stop "there are changes without a commit"
  [ "$(git branch --show-current)" = main ] || stop "releases come from main"
  git fetch -q origin main
  [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || stop "main is not what GitHub has: changes arrive there by pull request"
  gh release view "v$version" -R "$repo" >/dev/null 2>&1 && stop "v$version is already published" || true
}

sign_the_app() {
  security unlock-keychain -p "$(cat "$keys/keychain-password")" "$keys/signing.keychain-db"
  identity=$(openssl x509 -in "$keys/app-cert.pem" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g')
  BLOODCAST_WITHOUT_EARS= BLOODCAST_FEED=$feed BLOODCAST_BUILD=$build BLOODCAST_KEYCHAIN=$keys/signing.keychain-db scripts/bundle.sh "$identity"
  codesign --verify --deep --strict Bloodcast.app
}

check_that_every_copy_of_the_key_is_the_same() {
  published_key=$(sed -n 's/^const UPDATE_KEY: str = "\(.*\)"$/\1/p' src/update.blood)
  [ "$published_key" = "$(cat "$keys/update-key.pub.hex")" ] || stop "the app trusts another key than the one that signs"
  sed -n '/^public_key=/,/END PUBLIC KEY/p' install.sh | sed "s/^public_key='//; s/'$//" >"$out/key.pub"
  openssl dgst -sha256 -verify "$out/key.pub" -signature "$out/update.json.sig" "$out/update.json" >/dev/null ||
    stop "install.sh trusts another key than the one that signs"
  rm "$out/key.pub"
}

describe_and_sign_the_release() {
  printf '{"version":"%s","build":%s,"sha256":"%s","size":%s,"macos":%s}' \
    "$version" "$(echo "$build" | tr -d .)" "$(shasum -a 256 "$out/Bloodcast.zip" | cut -d' ' -f1)" \
    "$(stat -f %z "$out/Bloodcast.zip")" "$(plutil -extract LSMinimumSystemVersion raw Bloodcast.app/Contents/Info.plist | cut -d. -f1)" \
    >"$out/update.json"
  openssl dgst -sha256 -sign "$keys/update-key.pem" -out "$out/update.json.sig" "$out/update.json"
}

notes_of_this_version() {
  awk -v heading="## $version" '$0 == heading { inside = 1; next } /^## / { inside = 0 } inside' CHANGELOG.md
}

notes_of_versions_nobody_received() {
  awk -v this="## $version" 'past && /^## / { print $2 } $0 == this { past = 1 }' CHANGELOG.md | while read -r older; do
    git rev-parse -q --verify "refs/tags/v$older" >/dev/null && break
    printf '\n### From %s, which was never published\n' "$older"
    awk -v heading="## $older" '$0 == heading { inside = 1; next } /^## / { inside = 0 } inside' CHANGELOG.md
  done
}

add_the_app_for_windows() {
  [ -f "$windows_zip" ] || stop "build the app for Windows with scripts/windows-app.ps1 and leave its zip in $windows_zip"
  unzip -p "$windows_zip" Bloodcast/RELEASE.json >"$out/windows.json" || stop "the app for Windows does not say what it is"
  git diff --quiet "$(plutil -extract commit raw "$out/windows.json")" HEAD -- src assets ears NOTICE package.blood package.lock scripts/windows-app.ps1 scripts/ears.ps1 ||
    stop "the app for Windows was built from other code"
  [ "$(plutil -extract feed raw "$out/windows.json")" = "$feed" ] || stop "the app for Windows looks for updates in another place"
  cp "$windows_zip" "$out/Bloodcast-windows.zip"
  printf '{"system":"windows","version":"%s","build":%s,"sha256":"%s","size":%s,"windows":%s}' \
    "$version" "$(plutil -extract build raw "$out/windows.json")" "$(shasum -a 256 "$out/Bloodcast-windows.zip" | cut -d' ' -f1)" \
    "$(stat -f %z "$out/Bloodcast-windows.zip")" "$oldest_windows_build" >"$out/update-windows.json"
  openssl dgst -sha256 -sign "$keys/update-key.pem" -out "$out/update-windows.json.sig" "$out/update-windows.json"
  rm "$out/windows.json"
}

add_the_app_for_linux() {
  [ -f "$linux_built/$linux_pack" ] && [ -f "$linux_built/$linux_deb" ] || stop "build the app for Linux with scripts/linux-release.sh, which leaves it in $linux_built"
  tar -xzOf "$linux_built/$linux_pack" Bloodcast/RELEASE.json >"$out/linux.json" || stop "the app for Linux does not say what it is"
  git diff --quiet "$(plutil -extract commit raw "$out/linux.json")" HEAD -- src assets ears NOTICE package.blood package.lock scripts/linux-app.sh scripts/linux.Dockerfile scripts/ears.sh scripts/wgpu.sh ||
    stop "the app for Linux was built from other code"
  [ "$(plutil -extract feed raw "$out/linux.json")" = "$feed" ] || stop "the app for Linux looks for updates in another place"
  cp "$linux_built/$linux_pack" "$linux_built/$linux_deb" "$out/"
  linux_sum=$(shasum -a 256 "$out/$linux_pack" | cut -d' ' -f1)
  printf '{"system":"linux-x86_64","version":"%s","build":%s,"sha256":"%s","size":%s}' \
    "$version" "$(plutil -extract build raw "$out/linux.json")" "$linux_sum" "$(stat -f %z "$out/$linux_pack")" >"$out/$linux_description"
  openssl dgst -sha256 -sign "$keys/update-key.pem" -out "$out/$linux_description.sig" "$out/$linux_description"
  # For the AUR, which takes it from whoever keeps the package there.
  sed "s/@version@/$(echo "$version" | tr -d -)/; s/@tag@/$version/; s/@sha256@/$linux_sum/" assets/linux/PKGBUILD >"$out/PKGBUILD"
  rm "$out/linux.json"
}

keep_the_published_app_for_linux() {
  gh release download -R "$repo" -D "$out" -p "$linux_pack" -p "$linux_deb" -p "$linux_description" -p "$linux_description.sig"
  openssl dgst -sha256 -prverify "$keys/update-key.pem" -signature "$out/$linux_description.sig" "$out/$linux_description" >/dev/null ||
    stop "the published app for Linux is not signed by this key"
  [ "$(plutil -extract sha256 raw "$out/$linux_description")" = "$(shasum -a 256 "$out/$linux_pack" | cut -d' ' -f1)" ] ||
    stop "the published app for Linux is not the one its description says"
}

keep_the_published_app_for_windows() {
  gh release download -R "$repo" -D "$out" -p Bloodcast-windows.zip -p update-windows.json -p update-windows.json.sig
  openssl dgst -sha256 -prverify "$keys/update-key.pem" -signature "$out/update-windows.json.sig" "$out/update-windows.json" >/dev/null ||
    stop "the published app for Windows is not signed by this key"
  [ "$(plutil -extract sha256 raw "$out/update-windows.json")" = "$(shasum -a 256 "$out/Bloodcast-windows.zip" | cut -d' ' -f1)" ] ||
    stop "the published app for Windows is not the one its description says"
  unzip -p "$out/Bloodcast-windows.zip" Bloodcast/RELEASE.json >"$out/windows.json"
  git diff --quiet "$(plutil -extract commit raw "$out/windows.json")" HEAD -- src ':(exclude)src/mac' assets ears NOTICE package.lock scripts/windows-app.ps1 scripts/ears.ps1 ||
    stop "more than the Mac's code changed: build the app for Windows and Linux"
  rm "$out/windows.json"
}

[ -f "$keys/update-key.pem" ] || stop "the keys are not in $keys"
[ -n "$(notes_of_this_version)" ] || stop "write what is new in CHANGELOG.md, under \"## $version\""
$publish && refuse_to_publish_half_done_work
scripts/check.sh >/dev/null || stop "check.sh does not pass"

rm -rf "$out"
mkdir -p "$out"
sign_the_app
ditto -c -k --keepParent Bloodcast.app "$out/Bloodcast.zip"
scripts/disk-image.sh Bloodcast.app "$out/Bloodcast.dmg"
describe_and_sign_the_release
check_that_every_copy_of_the_key_is_the_same
{ notes_of_this_version && notes_of_versions_nobody_received; } >"$out/notes.md"
if $only_the_mac_changed; then
  keep_the_published_app_for_windows
  keep_the_published_app_for_linux
else
  add_the_app_for_windows
  add_the_app_for_linux
fi

if ! $publish; then
  echo "rehearsed in $out. Nothing was published; add --publish for that"
  exit 0
fi

git tag -a "v$version" -m "Bloodcast $version"
git push origin "v$version"
gh release create "v$version" -R "$repo" --title "Bloodcast $version" --notes-file "$out/notes.md" --latest \
  "$out/Bloodcast.dmg" "$out/Bloodcast.zip" "$out/Bloodcast-windows.zip" "$out/update.json" "$out/update.json.sig" \
  "$out/update-windows.json" "$out/update-windows.json.sig" \
  "$out/$linux_pack" "$out/$linux_deb" "$out/$linux_description" "$out/$linux_description.sig"
echo "published: https://github.com/$repo/releases/tag/v$version"
