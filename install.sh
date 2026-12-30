#!/bin/sh
set -eu

feed=${BLOODCAST_FEED:-https://github.com/alexeira/bloodcast/releases/latest/download}
public_key='-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEi6DPbUTesMRFsW9ATlIFGXHk880X
8oon/ijXKdwANiDubYyXqmivVP4V/breOe2wnRWowxVYD3JH4S/tRNNePQ==
-----END PUBLIC KEY-----'

stop() {
  printf '\n  %s\n\n' "$*" >&2
  exit 1
}

can_animate() {
  [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && [ -z "${NO_COLOR:-}" ] && [ "$(tput cols 2>/dev/null || echo 0)" -ge 68 ]
}

tidy_up() {
  can_animate && printf '\033[?25h\033[0m'
  rm -rf "$work"
}

fetch_everything() {
  for file in $description $description.sig $pack; do
    curl -fsSL -o "$work/$file" "$feed/$file" || { echo failed >"$work/done"; return; }
  done
  echo arrived >"$work/done"
}

drip_until_done_then_spell_the_name() {
  awk -v done_file="$work/done" '
    function put(x, y, c) { x = int(x + 0.5); y = int(y + 0.5); if (x >= 0 && x < W && y >= 0 && y < H) px[x, y] = c }
    function shade(l) { return l > 0.96 ? 217 : l > 0.74 ? 203 : l > 0.40 ? 160 : l > 0.10 ? 124 : l > -0.22 ? 88 : 52 }
    function wipe(  k) { for (k in px) delete px[k] }
    function drop(cx, cy, r, stretch,  x, y, u, v, half, tip) {
      tip = r * (1.7 + stretch)
      for (y = -tip; y <= r; y++) for (x = -r; x <= r; x++) {
        half = y > 0 ? sqrt(r * r - y * y) : r * (1 + y / tip) ^ 0.85
        if (half > 0.3 && x >= -half && x <= half) {
          u = x / r; v = y / r
          put(cx + x, cy + y, shade(0.36 - 0.52 * u - 0.16 * v + ((u + 0.36) ^ 2 + (v + 0.02) ^ 2 < 0.05 ? 0.7 : 0)))
        }
      }
    }
    function pool(cx, w,  x) { for (x = -w; x <= w; x++) { put(cx + x, FLOOR, shade(0.42 - 0.36 * x / (w + 1))); if (x > -w + 2 && x < w - 2) put(cx + x, FLOOR + 1, 88) } }
    function splash(t,  i, vx, vy, x, y, j) {
      pool(W / 2, 5 + 17 * (1 - exp(-4 * t)))
      for (i = -5; i <= 5; i++) {
        vx = i * 5.2; vy = 40 - (i < 0 ? -i : i) * 3.4 + (i * i * 7) % 9
        x = W / 2 + vx * t; y = FLOOR - vy * t + 52 * t * t
        if (y < FLOOR) {
          put(x, y, 203); put(x + 1, y, 160); put(x, y + 1, 160); put(x + 1, y + 1, 88)
          if (t < 0.22) for (j = y + 2; j < FLOOR; j++) put(W / 2 + (x - W / 2) * (FLOOR - j) / (FLOOR - y), j, 124)
        }
      }
    }
    function name(t,  n, l, r, c, x, y, reach) {
      for (n = 1; n <= 9; n++) for (r = 0; r < 11; r++) for (c = 0; c < 6; c++) {
        l = substr("BLOODCAST", n, 1)
        if (substr(glyph[l], r * 6 + c + 1, 1) != "1") continue
        y = TOP + r
        if (r <= t * 17 - (n * 5 % 4)) put((n - 1) * 7 + c, y, r < 1 ? 203 : r < 8 ? 160 : 124)
      }
      for (n = 1; n <= split("1 11 23 29 43 58", at, " "); n++) {
        reach = (t - 0.7) * (9 + n * 5 % 7)
        for (y = 1; y <= reach && y <= 2 + n * 3 % 5; y++) put(at[n], TOP + 10 + y, y + 1 > reach || y == 2 + n * 3 % 5 ? 160 : 124)
      }
    }
    function show(  x, y, a, b, line, out) {
      out = started ? sprintf("\033[%dA", H / 2) : ""
      started = 1
      for (y = 0; y < H; y += 2) {
        line = "  "
        for (x = 0; x < W; x++) {
          a = px[x, y]; b = px[x, y + 1]
          if (a && b) line = line "\033[38;5;" a ";48;5;" b "m▀\033[0m"
          else if (a) line = line "\033[38;5;" a "m▀\033[0m"
          else if (b) line = line "\033[38;5;" b "m▄\033[0m"
          else line = line " "
        }
        out = out line "\033[K\n"
      }
      printf "%s", out; fflush(); system("sleep 0.03"); wipe()
    }
    function finished(  w) { w = ""; getline w < done_file; close(done_file); return w }
    BEGIN {
      W = 63; H = 30; FLOOR = 27; TOP = 5
      glyph["B"] = "111110111111110011110011110011111110110011110011110011111111111110"
      glyph["L"] = "110000110000110000110000110000110000110000110000110000111111111111"
      glyph["O"] = "011110111111110011110011110011110011110011110011110011111111011110"
      glyph["D"] = "111110111111110011110011110011110011110011110011110011111111111110"
      glyph["C"] = "011110111111110011110011110000110000110000110011110011111111011110"
      glyph["A"] = "001100011110011110110011110011110011111111111111110011110011110011"
      glyph["S"] = "011111111111110000110000111110011111000011000011000011111111111110"
      glyph["T"] = "111111111111001100001100001100001100001100001100001100001100001100"
      do {
        for (t = 0; t < 1; t += 0.075) { if (round_two) pool(W / 2, 22 * (1 - t)); drop(W / 2, -4 + 26 * t * t, 5, t * 1.4); show() }
        round_two = 1; state = finished()
        for (t = 0; t < (state ? 0.62 : 0.86); t += 0.045) { splash(t); show() }
      } while (!state)
      if (state == "failed") exit
      for (t = 0; t < 1.9; t += 0.06) { if (t < 0.5) pool(W / 2, 22 * (1 - 2 * t)); name(t); show() }
      name(2); show()
    }'
}

check_the_signature() {
  printf '%s\n' "$public_key" >"$work/key.pub"
  "$1" dgst -sha256 -verify "$work/key.pub" -signature "$work/$description.sig" "$work/$description" >/dev/null 2>&1 ||
    stop "the release is not signed by bloodcast. nothing was installed."
}

check_the_release() {
  check_the_signature /usr/bin/openssl
  expected=$(plutil -extract sha256 raw "$work/update.json")
  [ "$(shasum -a 256 "$work/Bloodcast.zip" | cut -d' ' -f1)" = "$expected" ] || stop "the download arrived damaged. nothing was installed."
  [ "$(sw_vers -productVersion | cut -d. -f1)" -ge "$(plutil -extract macos raw "$work/update.json")" ] || stop "bloodcast needs a newer macOS."
  ditto -x -k "$work/Bloodcast.zip" "$work/new"
  codesign --verify --deep --strict "$work/new/Bloodcast.app" 2>/dev/null || stop "the app is not whole. nothing was installed."
}

said_of_linux() {
  sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p" "$work/$description"
}

check_and_install_on_linux() {
  check_the_signature openssl
  [ "$(sha256sum "$work/$pack" | cut -d' ' -f1)" = "$(said_of_linux sha256)" ] || stop "the download arrived damaged. nothing was installed."
  tar -xzf "$work/$pack" -C "$work"
  "$work/Bloodcast/install.sh"
  if ldd "$work/Bloodcast/bloodcast" | grep -q 'not found'; then
    printf '\n  bloodcast %s is installed, and its signature is good.\n  it does not open yet: install first what is missing above.\n\n' "$(said_of_linux version)"
  else
    printf '\n  bloodcast %s is in your menu, and its signature is good.\n\n' "$(said_of_linux version)"
  fi
}

put_it_in_place() {
  place=/Applications
  [ -w "$place" ] || place=$HOME/Applications
  mkdir -p "$place"
  if [ -e "$place/Bloodcast.app" ]; then mv "$place/Bloodcast.app" "$work/old"; fi
  if ! ditto "$work/new/Bloodcast.app" "$place/Bloodcast.app"; then
    rm -rf "$place/Bloodcast.app"
    if [ -e "$work/old" ]; then mv "$work/old" "$place/Bloodcast.app"; fi
    stop "there was no room for it in $place."
  fi
}

main() {
  case $(uname -sm) in
  "Darwin arm64")
    description=update.json pack=Bloodcast.zip
    pgrep -xq Bloodcast && stop "bloodcast is open. close it and try again."
    ;;
  "Linux x86_64")
    description=update-linux-x86_64.json pack=Bloodcast-linux-x86_64.tar.gz
    command -v openssl >/dev/null || stop "openssl is needed to check the signature. install it and try again."
    [ "$(curl -sIL -o /dev/null -w '%{http_code}' "$feed/$description")" != 404 ] || stop "there is no release of bloodcast for Linux yet."
    ;;
  *) stop "bloodcast runs on Macs with Apple silicon and on 64-bit Linux. for Windows, see https://github.com/alexeira/bloodcast" ;;
  esac
  work=$(mktemp -d)
  trap tidy_up EXIT
  trap 'exit 130' INT TERM

  if can_animate; then
    printf '\n\033[?25l'
    fetch_everything &
    drip_until_done_then_spell_the_name
    wait
  else
    echo "downloading bloodcast"
    fetch_everything
  fi
  [ "$(cat "$work/done")" = arrived ] || stop "bloodcast could not be downloaded. is there a connection?"

  if [ "$(uname)" = Linux ]; then
    check_and_install_on_linux
    return
  fi
  check_the_release
  put_it_in_place
  printf '\n  bloodcast %s is in %s, and its signature is good.\n' "$(plutil -extract version raw "$work/update.json")" "$place"
  printf '  macOS will ask to let it see the screen. allow it, then open it again.\n\n'
  [ -n "${BLOODCAST_DO_NOT_OPEN:-}" ] || open "$place/Bloodcast.app"
}

main "$@"
