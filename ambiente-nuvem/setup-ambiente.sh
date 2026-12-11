#!/usr/bin/env bash
# Cloud environment setup for Symmetris: .NET 10 SDK (backend), Flutter (frontend), Rust, Docker and optional extras.
# One script per tool in this folder, like one folder per image in samuelalvesg/ci-images; this file only chooses which
# ones run. Idempotent and non-interactive; tools end up on the PATH (links or wrappers in /usr/local/bin).
#   From a clone:          bash scripts/nuvem/setup-ambiente.sh
#   "Setup script" field:  paste the output of scripts/nuvem/montar-script-unico.sh (all modules in one file)
# Every variable below can be overridden from the environment; each module documents its own (versions, toolchains).
set -euo pipefail
SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"  # bundle:skip
. "$SETUP_DIR/lib.sh"  # bundle:skip

INSTALL_DOTNET="${INSTALL_DOTNET:-1}"
INSTALL_FLUTTER="${INSTALL_FLUTTER:-1}"
INSTALL_RUST="${INSTALL_RUST:-1}"
INSTALL_DOCKER="${INSTALL_DOCKER:-1}"                        # [DatabaseFact] need Docker
INSTALL_LINUX_DESKTOP_DEPS="${INSTALL_LINUX_DESKTOP_DEPS:-0}"  # only for "flutter build linux"
INSTALL_GRAPHIFY="${INSTALL_GRAPHIFY:-0}"
PREPARE_REPOS="${PREPARE_REPOS:-1}"                          # submodules and dotnet tool restore of the clones found
export INSTALL_DOTNET INSTALL_FLUTTER INSTALL_RUST INSTALL_DOCKER

# A module is a function when this file was built by montar-script-unico.sh, otherwise a script next to this one.
run_module() {
  if declare -F "modulo_${1//-/_}" >/dev/null; then "modulo_${1//-/_}"; else bash "$SETUP_DIR/$1.sh"; fi
}

run_module base
[ "$INSTALL_DOTNET" = 1 ] && run_module dotnet
[ "$INSTALL_FLUTTER" = 1 ] && run_module flutter
[ "$INSTALL_LINUX_DESKTOP_DEPS" = 1 ] && run_module linux-desktop
[ "$INSTALL_RUST" = 1 ] && run_module rust
[ "$INSTALL_DOCKER" = 1 ] && run_module docker
[ "$INSTALL_GRAPHIFY" = 1 ] && run_module graphify
[ "$PREPARE_REPOS" = 1 ] && run_module repos
run_module verificar || log "verificação apontou falhas (acima)"

log "pronto. Abra um shell novo (ou rode: . $SYMMETRIS_ENV_FILE). Se o Docker não persistir entre sessões, rode: start-docker"
