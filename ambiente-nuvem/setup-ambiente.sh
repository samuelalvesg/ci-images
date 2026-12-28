#!/usr/bin/env bash
# Cloud environment setup for the repositories that use these images (Symmetris backend and frontend, vauedge and other
# Flutter, Rust and .NET apps): .NET 10 SDK, Flutter, Rust with the pinned toolchains, Docker and optional extras. One
# script per tool in this folder, like one folder per image in docker/; this file only chooses which ones run.
# Idempotent and non-interactive; tools end up on the PATH (links or wrappers in /usr/local/bin).
#   From a clone:          bash ambiente-nuvem/setup-ambiente.sh
#   "Setup script" field:  paste the output of ambiente-nuvem/montar-script-unico.sh (all modules in one file)
# After it: `check-dev-env` checks the tools, `prepare-repos` prepares clones made later, `start-docker` starts Docker.
set -euo pipefail
SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"  # bundle:skip
. "$SETUP_DIR/lib.sh"  # bundle:skip

INSTALL_DOTNET="${INSTALL_DOTNET:-1}"
INSTALL_FLUTTER="${INSTALL_FLUTTER:-1}"
INSTALL_RUST="${INSTALL_RUST:-1}"
INSTALL_RUST_WEB="${INSTALL_RUST_WEB:-1}"                    # nightly + wasm32, flutter_rust_bridge_codegen, wasm-pack, wasm-opt
INSTALL_PROTO="${INSTALL_PROTO:-1}"                          # protoc + protoc-gen-dart
INSTALL_DOCKER="${INSTALL_DOCKER:-1}"                        # [DatabaseFact] need Docker
INSTALL_LINUX_DESKTOP_DEPS="${INSTALL_LINUX_DESKTOP_DEPS:-0}"  # only for "flutter build linux"
INSTALL_GRAPHIFY="${INSTALL_GRAPHIFY:-0}"
PREPARE_REPOS="${PREPARE_REPOS:-1}"                          # submodules, dotnet tool restore, pinned Rust toolchains
export INSTALL_DOTNET INSTALL_FLUTTER INSTALL_RUST INSTALL_RUST_WEB INSTALL_PROTO INSTALL_DOCKER
export DEV_ENV_FILE DOTNET_MAJOR FLUTTER_VERSION RUST_NIGHTLY FRB_VERSION WASM_PACK_VERSION BINARYEN_VERSION PROTOC_PLUGIN_VERSION

# A module is a function when this file was built by montar-script-unico.sh, otherwise a script next to this one.
run_module() {
  local start=$SECONDS
  if declare -F "modulo_${1//-/_}" >/dev/null; then "modulo_${1//-/_}"; else bash "$SETUP_DIR/$1.sh"; fi
  log "$1: $((SECONDS - start))s"
}

run_module base
[ "$INSTALL_DOTNET" = 1 ] && run_module dotnet
[ "$INSTALL_FLUTTER" = 1 ] && run_module flutter
[ "$INSTALL_LINUX_DESKTOP_DEPS" = 1 ] && run_module linux-desktop
[ "$INSTALL_RUST" = 1 ] && run_module rust
[ "$INSTALL_RUST_WEB" = 1 ] && run_module rust-web
[ "$INSTALL_PROTO" = 1 ] && run_module proto
[ "$INSTALL_DOCKER" = 1 ] && run_module docker
[ "$INSTALL_GRAPHIFY" = 1 ] && run_module graphify
[ "$PREPARE_REPOS" = 1 ] && run_module repos
run_module verificar || log "the check found missing items (above)"

log "done. Open a new shell (or run: . $DEV_ENV_FILE). Later: check-dev-env, prepare-repos, start-docker"
