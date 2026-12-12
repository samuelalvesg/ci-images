#!/usr/bin/env bash
# Checks the environment the other modules prepared, in the spirit of the test.sh of each ci-images image: expected
# versions, and a failure exit code if anything required is missing. Run it alone at the start of a session to know
# whether the setup must run again.
set -uo pipefail; set +e  # every check runs, even inside the single-file build (which runs with -e)
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=verificar

DOTNET_MAJOR="${DOTNET_MAJOR:-10}"
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.0}"
INSTALL_DOTNET="${INSTALL_DOTNET:-1}" INSTALL_FLUTTER="${INSTALL_FLUTTER:-1}"
INSTALL_RUST="${INSTALL_RUST:-1}" INSTALL_DOCKER="${INSTALL_DOCKER:-1}"

failures=0
check() {  # check <required 0|1> <label> <command...>
  local required="$1" label="$2"; shift 2
  if out="$("$@" 2>&1)"; then
    log "OK   $label${out:+: $(head -1 <<<"$out")}"
  elif [ "$required" = 1 ]; then
    log "FALHA $label"; failures=$((failures + 1))
  else
    log "aviso $label (não obrigatório)"
  fi
}

dotnet_sdk() { dotnet --list-sdks | grep "^${DOTNET_MAJOR}\." | tail -1; }
flutter_version() {
  # Only the JSON block: the first run of a fresh SDK prints a welcome banner on stdout too.
  local v; v="$(flutter --version --machine 2>/dev/null | sed -n '/^{/,/^}/p' | jq -r .frameworkVersion)"
  echo "$v"; [ "$v" = "$FLUTTER_VERSION" ]
}
rust_tools() { rustc --version && cargo clippy --version >/dev/null && rustfmt --version >/dev/null; }

check "$INSTALL_DOTNET" ".NET $DOTNET_MAJOR" dotnet_sdk
check "$INSTALL_FLUTTER" "Flutter $FLUTTER_VERSION" flutter_version
check "$INSTALL_RUST" "Rust (rustc, clippy, rustfmt)" rust_tools
check "$INSTALL_DOCKER" "Docker rodando" docker info --format '{{.ServerVersion}}'
check 0 "graphify" command -v graphify

if [ "$failures" -gt 0 ]; then
  log "$failures item(ns) obrigatório(s) faltando"
  exit 1
fi
log "ambiente pronto"
