#!/bin/sh
set -eu
cd "$(dirname "$0")"

files_of_this_project_without_its_packages() {
  ls *.blood | grep -v -e _tests -e package
}

blood pkg fetch
blood check $(files_of_this_project_without_its_packages)
blood test
