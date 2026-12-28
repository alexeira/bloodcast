#!/bin/sh
# Builds what is handed out for Linux in a container of Ubuntu 22.04: a program opens on the system it was built on and on
# newer ones. BLOODCAST_FEED, BLOODCAST_BUILD and BLOODCAST_COMMIT reach scripts/linux-app.sh.
set -eu
cd "$(dirname "$0")/.."
docker=${BLOODCAST_DOCKER:-docker}
blood_version=$(sed -n 's/^    toolchain: "\(.*\)"$/\1/p' package.blood)

$docker build -q --platform linux/amd64 --build-arg "BLOOD=$blood_version" -t bloodcast-linux -f scripts/linux.Dockerfile scripts
$docker run --rm --platform linux/amd64 -v "$(pwd):/bloodcast" -v bloodcast-linux-cache:/root/.cache \
  -e BLOODCAST_FEED="${BLOODCAST_FEED:-}" -e BLOODCAST_BUILD="${BLOODCAST_BUILD:-}" -e BLOODCAST_COMMIT="${BLOODCAST_COMMIT:-}" \
  bloodcast-linux sh -c "scripts/linux-app.sh && chown -R $(id -u):$(id -g) dist/linux"
