#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

mkdir -p docs
new_guide=$(mktemp)
trap 'rm -f "$new_guide"' EXIT
blood run -- guide >"$new_guide"
cp "$new_guide" docs/agents.md
