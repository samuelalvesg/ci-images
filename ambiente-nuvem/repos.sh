#!/usr/bin/env bash
# Prepares the clones found on the machine: submodules (proto/vauedge is a submodule of backend and frontend; the build
# fails without it) and the backend local tools (swagger CLI). Clone folders are matched without case, because a cloud
# session may clone them as symmetris-backend instead of Symmetris-backend.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=repos

REPO_ROOTS="${REPO_ROOTS:-/home/user /home/claude}"
REPO_NAMES="symmetris symmetris-backend symmetris-frontend vauedge"

found=0
for root in $REPO_ROOTS; do
  [ -d "$root" ] || continue
  for dir in "$root"/*/; do
    dir="${dir%/}"; name="$(basename "$dir" | tr '[:upper:]' '[:lower:]')"
    [[ " $REPO_NAMES " == *" $name "* ]] && [ -d "$dir/.git" ] || continue
    found=1
    if [ -f "$dir/.gitmodules" ]; then
      git -C "$dir" submodule update --init --recursive >/dev/null 2>&1 \
        && log "submódulos ok ($dir)" || log "submódulos falharam em $dir (não crítico)"
    fi
    if [ -f "$dir/.config/dotnet-tools.json" ] && command -v dotnet >/dev/null; then
      (cd "$dir" && dotnet tool restore >/dev/null 2>&1) \
        && log "dotnet tool restore ok ($dir)" || log "dotnet tool restore falhou em $dir (não crítico)"
    fi
  done
done
[ "$found" = 1 ] || log "nenhum clone do Symmetris em $REPO_ROOTS (rode de novo depois de clonar)"
