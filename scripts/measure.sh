#!/usr/bin/env bash
set -eu -o pipefail

usage() {
  echo "usage: scripts/measure.sh PROGRAM RECORDING.cast [--record SECONDS]" >&2
  exit 2
}

[ $# -ge 2 ] || usage
program=$1
recording=$2
seconds=
if [ $# -gt 2 ]; then
  [ $# -eq 4 ] && [ "$3" = --record ] || usage
  seconds=$4
fi
[ -x "$program" ] && [ -f "$recording/cast.json" ] || usage

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R "$recording" "$scratch/take.cast"

best_of_three_renders() {
  name=$1
  shift
  for _ in 1 2 3; do
    "$program" export "$scratch/take.cast" "$scratch/out.mp4" "$@" | sed -n 's/.* in \([0-9.]*\) s: .*, \([0-9.]*\)x real time.*/\1 \2/p'
  done | sort -n | awk -v name="$name" 'NR == 1 { printf "%-24s %6.2f s  %5.2fx real time\n", name, $1, $2 }'
}

processor_and_memory() {
  name=$1
  shift
  /usr/bin/time -l "$program" tour "$@" >/dev/null 2>"$scratch/time"
  awk -v name="$name" '
    / real / { real = $1; busy = $3 + $5 }
    /maximum resident set size/ { peak = $1 / 1048576 }
    END { printf "%-24s %6.2f s  %5.2f s of processor  %6.0f MB\n", name, real, busy, peak }' "$scratch/time"
}

best_of_three_renders "render 1080p H.265" 1080
best_of_three_renders "render 1080p H.264" 1080 h264
best_of_three_renders "render 2160p H.265" 2160
processor_and_memory "open and quit" "wait 0"
processor_and_memory "bar, 10 s at rest" "wait 10"
processor_and_memory "editor, 10 s at rest" "wait 10" "$scratch/take.cast"
if [ -n "$seconds" ]; then
  "$program" record "$seconds" "$scratch/new.cast" | sed -n 's/^\([0-9]* frames, .* s at .*\), [0-9.]* s, .*/record the screen         \1/p'
fi
