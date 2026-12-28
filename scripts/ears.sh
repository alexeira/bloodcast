#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# On Linux it also builds OUT-avx2, for processors that have it: several times faster, and it crashes anywhere else.
out=${1:?usage: scripts/ears.sh OUT}
system=$(uname)
commit=c331e9ca30b539cb5104150cabd654b6d6cd011c
sha256=eb9477674d4688b6ceb2681730b1ebb7967c14330e951a8dd30a925feaa11643
if [ "$system" = Linux ]; then
  usual_cache=${XDG_CACHE_HOME:-$HOME/.cache}/bloodcast-build
else
  usual_cache=$HOME/Library/Caches/bloodcast-build
fi
cache=${BLOODCAST_CACHE:-$usual_cache}/ears
oldest_macos=15.0
vad_url=https://huggingface.co/ggml-org/whisper-vad/resolve/9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v6.2.0.bin
vad_sha256=2aa269b785eeb53a82983a20501ddf7c1d9c48e33ab63a41391ac6c9f7fb6987

stop() {
  echo "ears: $*" >&2
  exit 1
}

hash_of() {
  if [ "$system" = Linux ]; then sha256sum "$@"; else shasum -a 256 "$@"; fi | cut -d' ' -f1
}

fetch() {
  if [ ! -f "$3" ] || [ "$(hash_of "$3")" != "$2" ]; then
    curl -fsSL -A Bloodcast "$1" -o "$3.part" || stop "$4 did not arrive"
    [ "$(hash_of "$3.part")" = "$2" ] || stop "$4 is not the pinned one"
    mv "$3.part" "$3"
  fi
}

command -v cmake >/dev/null || stop "cmake is needed to build the speech helper: get it from cmake.org and put it on the PATH"

mkdir -p "$cache"
cache=$(cd "$cache" && pwd)
archive=$cache/whisper.cpp-$commit.tar.gz
fetch "https://github.com/ggml-org/whisper.cpp/archive/$commit.tar.gz" "$sha256" "$archive" "the source of whisper.cpp"
vad=$cache/silero-$vad_sha256.bin
fetch "$vad_url" "$vad_sha256" "$vad" "the voice detector"

source=$cache/whisper.cpp-$commit
if [ ! -f "$source/.whole" ]; then
  rm -rf "$source"
  tar -xzf "$archive" -C "$cache"
  touch "$source/.whole"
fi

build_of_these_flags_and_this_checkout=$cache/build-$(cat scripts/ears.sh ears/CMakeLists.txt | hash_of | cut -c1-16)-$(pwd | hash_of | cut -c1-8)
build=$build_of_these_flags_and_this_checkout
log=$build.log
flags="-ffile-prefix-map=$cache=. -ffile-prefix-map=$(pwd)=."

build_for_linux() {
  dir=$build-$1
  shift
  cmake -S ears -B "$dir" -DCMAKE_BUILD_TYPE=Release -DWHISPER_SOURCE="$source" -DSILERO="$vad" \
    -DCMAKE_C_FLAGS="$flags" -DCMAKE_CXX_FLAGS="$flags" -DCMAKE_EXE_LINKER_FLAGS="-static-libstdc++ -static-libgcc" "$@" >"$dir.log" 2>&1 ||
    stop "could not configure the build: see $dir.log"
  cmake --build "$dir" -j "$(nproc)" --target bloodcast-ears >>"$dir.log" 2>&1 || stop "the build failed: see $dir.log"
}

if [ "$system" = Linux ]; then
  if [ "$(uname -m)" = x86_64 ]; then
    build_for_linux any -DGGML_SSE42=ON -DGGML_AVX=OFF -DGGML_AVX2=OFF -DGGML_FMA=OFF -DGGML_F16C=OFF -DGGML_BMI2=OFF
    build_for_linux avx2 -DGGML_SSE42=ON -DGGML_AVX=ON -DGGML_AVX2=ON -DGGML_FMA=ON -DGGML_F16C=ON -DGGML_BMI2=ON
    strip -o "$out-avx2" "$build-avx2/bloodcast-ears"
  else
    build_for_linux any
  fi
  strip -o "$out" "$build-any/bloodcast-ears"
  echo "built $out"
  exit
fi

cmake -S ears -B "$build" -DCMAKE_BUILD_TYPE=Release -DWHISPER_SOURCE="$source" -DSILERO="$vad" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET="$oldest_macos" \
  -DCMAKE_C_FLAGS="$flags" -DCMAKE_CXX_FLAGS="$flags" \
  -DGGML_CPU_ARM_ARCH=armv8.2-a+dotprod+fp16 -DGGML_METAL=ON -DGGML_METAL_EMBED_LIBRARY=ON >"$log" 2>&1 ||
  stop "could not configure the build: see $log"
cmake --build "$build" -j "$(sysctl -n hw.ncpu)" --target bloodcast-ears >>"$log" 2>&1 || stop "the build failed: see $log"

strip -x -o "$out" "$build/bloodcast-ears"
echo "built $out"
