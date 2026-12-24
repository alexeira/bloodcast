#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

files_of_this_project_without_its_packages() {
  find src -name '*.blood' ! -name '*_tests.blood'
}

blood pkg fetch
blood check $(files_of_this_project_without_its_packages)
blood test
