#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

files_of_this_project_without_its_packages() {
  find src -name '*.blood' ! -name '*_tests.blood'
}

blood pkg fetch
blood check $(files_of_this_project_without_its_packages)
blood test

windows_code=$(mktemp -d)
trap 'rm -rf "$windows_code"' EXIT
blood build --target windows-x64 --emit ir -o "$windows_code/ir"
