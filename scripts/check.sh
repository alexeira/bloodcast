#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

files_of_this_project_without_its_packages() {
  find src -name '*.blood' ! -name '*_tests.blood'
}

test_what_does_not_need_a_mac() {
  results=$scratch/tests
  blood test >"$results" 2>&1 || true
  tail -1 "$results"
  not_run_for_another_reason=$(grep '^refused ' "$results" | grep -v -e '@target(os = "macos")' -e ': same as above$' || true)
  if [ -n "$not_run_for_another_reason" ] || ! grep -q 'listed=.* passed=[1-9][0-9]* failed=0 ' "$results"; then
    grep -v '^refused .*@target(os = "macos")' "$results"
    return 1
  fi
}

the_code_says_the_version_of_the_package() {
  version=$(sed -n 's/^    version: "\(.*\)"$/\1/p' package.blood)
  grep -q "^pub const VERSION: str = \"$version\"$" src/update.blood || {
    echo "check: src/update.blood does not say version $version" >&2
    return 1
  }
}

the_code_says_the_version_of_the_package
the_news_knows_the_current_version() { python3 scripts/news.py --check >/dev/null || { echo "check: scripts/news.py --check failed" >&2; return 1; }; }
the_news_knows_the_current_version
blood pkg fetch
blood check $(files_of_this_project_without_its_packages)
if [ "$(uname)" = Linux ]; then
  test_what_does_not_need_a_mac
else
  blood test
fi
blood build --target windows-x64 --emit ir -o "$scratch/ir"
