#!/usr/bin/env bash
# The Ubuntu build only needs distro packages. Runner-preinstalled third-party
# repositories (e.g. packages.microsoft.com) must not block the build.
set -euo pipefail

sources=/etc/apt/sources.list.d/ubuntu.sources
if [[ ! -s "$sources" ]]; then
  sources=/etc/apt/sources.list
fi
test -s "$sources"
options=(-o "Dir::Etc::sourcelist=$sources" -o Dir::Etc::sourceparts=-)
sudo apt-get "${options[@]}" update
sudo apt-get "${options[@]}" install -y "$@"
