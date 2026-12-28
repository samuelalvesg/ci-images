#!/usr/bin/env bash
# System packages every other module needs (downloads, archives, native toolchain for cargokit and C crates).
# Same list as the flutter image of samuelalvesg/ci-images, plus libssl-dev for Rust crates that link OpenSSL.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=base

apt_install ca-certificates curl git jq unzip xz-utils zip python3 \
  build-essential clang cmake ninja-build pkg-config libssl-dev libglu1-mesa
log "ok"
