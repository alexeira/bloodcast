#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
new_page=$(mktemp)
trap 'rm -f "$new_page"' EXIT
blood run -- news-page >"$new_page"
cp "$new_page" "assets/news/$version.json"
blood run -- news-page es >"$new_page"
cp "$new_page" "assets/news/es/$version.json"
