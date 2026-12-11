#!/usr/bin/env bash
# System libraries for `flutter build linux`: the list of the frontend linux.yml (also the flutter-linux image of ci-images).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=linux-desktop

apt_install clang cmake git ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev \
  libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libsecret-1-dev libayatana-appindicator3-dev
if command -v flutter >/dev/null; then
  flutter config --enable-linux-desktop >/dev/null 2>&1 || true
fi
log "ok"
