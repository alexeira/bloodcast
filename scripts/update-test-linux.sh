#!/bin/sh
# Builds a test copy of Bloodcast that trusts a throwaway key and a feed of this computer, then drives the real updater
# through copies of it. Nothing here touches the release key or the network. Run it on Linux, inside a Wayland session.
set -eu
cd "$(dirname "$0")/.."
lab=${1:-/tmp/bloodcast-update-lab}
port=18999
feed=http://127.0.0.1:$port
old_build=202612261900
new_build=202612262000
pack=Bloodcast-linux-x86_64.tar.gz

rm -rf "$lab"
mkdir -p "$lab/feed/bad" "$lab/feed/badhash" "$lab/copies" "$lab/config/bloodcast"
export XDG_CONFIG_HOME="$lab/config"

echo "update lab: a throwaway key, and a build that trusts it"
openssl ecparam -name prime256v1 -genkey -noout -out "$lab/key.pem"
public=$(openssl ec -in "$lab/key.pem" -pubout -outform DER 2>/dev/null | tail -c 65 | od -An -tx1 | tr -d ' \n')
cp -R . "$lab/src"
sed -i "s/^const UPDATE_KEY: str = \"[0-9a-f]*\"/const UPDATE_KEY: str = \"$public\"/" "$lab/src/src/update.blood"
(cd "$lab/src" && BLOODCAST_WITHOUT_EARS=1 BLOODCAST_FEED=$feed BLOODCAST_BUILD=$old_build scripts/linux-app.sh >/dev/null)

echo "update lab: a newer one, signed"
cp -R "$lab/src/dist/linux/Bloodcast" "$lab/feed/Bloodcast"
sed -i "s/$old_build/$new_build/" "$lab/feed/Bloodcast/RELEASE.json"
tar -czf "$lab/feed/$pack" -C "$lab/feed" Bloodcast
version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
describe() {
  printf '{"system":"linux-x86_64","version":"%s","build":%s,"sha256":"%s","size":%s}' "$version" "$2" "$3" "$(stat -c %s "$lab/feed/$pack")" >"$1/update-linux-x86_64.json"
}
sign() { openssl dgst -sha256 -sign "$lab/key.pem" -out "$1/update-linux-x86_64.json.sig" "$1/update-linux-x86_64.json"; }
sum=$(sha256sum "$lab/feed/$pack" | cut -d' ' -f1)
describe "$lab/feed" $new_build "$sum"
sign "$lab/feed"
describe "$lab/feed/badhash" $new_build "$(printf '0%.0s' $(seq 64))"
sign "$lab/feed/badhash"
describe "$lab/feed/bad" $((new_build + 1)) "$sum"
cp "$lab/feed/update-linux-x86_64.json.sig" "$lab/feed/bad/"

echo good >"$lab/mode"
blood run scripts/update-test-feed.blood -- "$lab" $port >/dev/null 2>&1 &
trap 'echo stop >"$lab/mode"; curl -s "$feed/" >/dev/null || true' EXIT
for _ in $(seq 120); do curl -fs "$feed/update-linux-x86_64.json" >/dev/null && break || sleep 0.5; done

failed=0
# NAME MODE AUTO TOUR EXPECTED_BUILD EXPECTED_WORDS
try() {
  dir=$lab/copies/$1
  mkdir -p "$dir"
  [ -d "$dir/Bloodcast" ] || cp -R "$lab/src/dist/linux/Bloodcast" "$dir/"
  echo "$2" >"$lab/mode"
  settings=$lab/$1.json
  printf '{"auto_update":%s,"last_version":"%s","seen_news_version":"%s"}' "$3" "$version" "$version" >"$settings"
  said=$(BLOODCAST_TOUR_SETTINGS="$settings" "$dir/Bloodcast/bloodcast" tour "$4" 2>&1 | grep '^sheet=' | tail -1 || true)
  build=$(sed 's/.*"build":\([0-9]*\).*/\1/' "$dir/Bloodcast/RELEASE.json")
  left=$(find "$dir" -maxdepth 1 -name '.bloodcast-update-*' | wc -l)
  if [ "$build" = "$5" ] && [ "$left" = 0 ] && echo "$said" | grep -q "$6"; then echo "ok $1"; else
    echo "FAIL $1: build $build, $left left behind, $said"
    failed=1
  fi
}
leave="click 48 30; wait 0.6"
try asked good false "wait 4.5; say" $old_build 'phase=UpdatePhase.Available'
try by-itself good true "wait 6; say; $leave" $new_build 'phase=UpdatePhase.Ready'
try unsigned badsig true "wait 5; say; $leave" $old_build 'phase=UpdatePhase.Quiet'
try damaged badhash true "wait 6; say; $leave" $old_build 'UpdateTrouble.Damaged'
try cut cut true "wait 6; say; $leave" $old_build 'UpdateTrouble.Offline'
try closed-half-way slow true "wait 4.3; say; $leave" $old_build 'phase=UpdatePhase.Downloading'
mkdir -p "$lab/copies/locked" && cp -R "$lab/src/dist/linux/Bloodcast" "$lab/copies/locked/"
chmod a-w "$lab/copies/locked"
try locked good true "wait 6; say; $leave" $old_build 'UpdateTrouble.ReadOnly' || true
chmod u+w "$lab/copies/locked"
exit $failed
