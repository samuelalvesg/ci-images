#!/usr/bin/env bash
# Checks the environment the other modules prepared, in the spirit of the test.sh of each ci-images image: expected
# versions, and a failure exit code if anything required is missing. Installs the same checks as `check-dev-env`, to
# run alone at the start of a session and know whether the setup must run again.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=check

# The chosen versions and modules are written into the command, so a later session checks the same set.
{
  echo '#!/usr/bin/env bash'
  echo '# check-dev-env: checks the tools the cloud setup installed. Exit 1 when a required one is missing.'
  for v in DOTNET_MAJOR FLUTTER_VERSION RUST_NIGHTLY FRB_VERSION INSTALL_DOTNET INSTALL_FLUTTER INSTALL_RUST \
           INSTALL_DOCKER INSTALL_RUST_WEB INSTALL_PROTO; do
    printf ': "${%s:=%s}"\n' "$v" "${!v:-}"
  done
  cat <<'CHECKDEVENV'
set -uo pipefail
failures=0
log() { echo "[check-dev-env] $*"; }
check() {  # check <required 0|1> <label> <command...>
  local required="$1" label="$2" out; shift 2
  if out="$("$@" 2>&1)"; then
    log "OK    $label${out:+: $(head -1 <<<"$out")}"
  elif [ "$required" = 1 ]; then
    log "FAIL  $label"; failures=$((failures + 1))
  else
    log "skip  $label (not required)"
  fi
}
dotnet_sdk() { dotnet --list-sdks | grep "^${DOTNET_MAJOR}\." | tail -1 | grep .; }
flutter_version() {
  # Only the JSON block: the first run of a fresh SDK prints a welcome banner on stdout too.
  local v; v="$(flutter --version --machine 2>/dev/null | sed -n '/^{/,/^}/p' | jq -r .frameworkVersion)"
  echo "$v"; [ "$v" = "$FLUTTER_VERSION" ]
}
rust_tools() { rustc --version && cargo clippy --version >/dev/null && rustfmt --version >/dev/null; }
nightly() { rustup toolchain list | grep "^${RUST_NIGHTLY}-"; }

check "${INSTALL_DOTNET:-0}" ".NET ${DOTNET_MAJOR:-}" dotnet_sdk
check "${INSTALL_FLUTTER:-0}" "Flutter ${FLUTTER_VERSION:-}" flutter_version
check "${INSTALL_RUST:-0}" "Rust (rustc, clippy, rustfmt)" rust_tools
check "${INSTALL_RUST_WEB:-0}" "Rust ${RUST_NIGHTLY:-nightly} (web)" nightly
check "${INSTALL_RUST_WEB:-0}" "flutter_rust_bridge_codegen ${FRB_VERSION:-}" flutter_rust_bridge_codegen --version
check "${INSTALL_RUST_WEB:-0}" "wasm-pack" wasm-pack --version
check "${INSTALL_RUST_WEB:-0}" "wasm-opt" wasm-opt --version
check "${INSTALL_PROTO:-0}" "protoc" protoc --version
check "${INSTALL_DOCKER:-0}" "Docker running" docker info --format '{{.ServerVersion}}'
check 0 "Node" node --version
check 0 "Python" python3 --version
check 0 "dotnet-ef" dotnet ef --version
check 0 "protoc-gen-dart" command -v protoc-gen-dart
check 0 "graphify" command -v graphify

if [ "$failures" -gt 0 ]; then
  log "$failures required item(s) missing"
  exit 1
fi
log "environment ready"
CHECKDEVENV
} | $SUDO tee /usr/local/bin/check-dev-env >/dev/null
$SUDO chmod +x /usr/local/bin/check-dev-env
check-dev-env
