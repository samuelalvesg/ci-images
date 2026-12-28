# Shared helpers for the cloud setup scripts in this folder. Sourced by each module, never run directly.
# Each module is also inlined by montar-script-unico.sh, so this file must stay plain function definitions.

SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
export DEBIAN_FRONTEND=noninteractive
# Login shells read this file. SYMMETRIS_ENV_FILE is the older name of the variable and still works.
DEV_ENV_FILE="${DEV_ENV_FILE:-${SYMMETRIS_ENV_FILE:-/etc/profile.d/dev-env.sh}}"

# Versions, in one place for every module and for check-dev-env. Each one can be overridden from the environment. Keep
# them equal to the images in docker/ (Dockerfile ARGs) and to the CI of the repositories that use them.
DOTNET_MAJOR="${DOTNET_MAJOR:-10}"                    # docker/dotnet-image; Symmetris backend builds net10.0
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.0}"          # docker/flutter-image; Symmetris frontend workflows
RUST_NIGHTLY="${RUST_NIGHTLY:-nightly-2026-06-01}"    # docker/rust-image (nightlies broke from 2026-05-06)
FRB_VERSION="${FRB_VERSION:-2.13.0}"                  # docker/rust-image; must match flutter_rust_bridge in the app
WASM_PACK_VERSION="${WASM_PACK_VERSION:-0.14.0}"      # docker/rust-image
BINARYEN_VERSION="${BINARYEN_VERSION:-117}"           # docker/rust-image; the wasm-opt wasm-pack downloads, not Ubuntu's 108
PROTOC_PLUGIN_VERSION="${PROTOC_PLUGIN_VERSION:-21.1.2}"  # docker/rust-image; matches protobuf ^3.1.0 of the gRPC client

log() { echo "[setup:${SETUP_MODULE:-main}] $*"; }
fail() { echo "[setup:${SETUP_MODULE:-main}] ERROR: $*" >&2; exit 1; }

# apt-get update runs at most once an hour across modules (each module is its own process).
apt_install() {
  local missing=() p stamp=/tmp/dev-setup-apt-updated
  for p in "$@"; do dpkg -s "$p" >/dev/null 2>&1 || missing+=("$p"); done
  [ "${#missing[@]}" -eq 0 ] && return 0
  if [ -z "$(find "$stamp" -mmin -60 2>/dev/null)" ]; then
    $SUDO apt-get update -qq && touch "$stamp"
  fi
  log "apt: ${missing[*]}"
  $SUDO apt-get install -y -qq --no-install-recommends "${missing[@]}" >/dev/null
}

# Appends a line to the profile file once, so reruns do not duplicate it. Login shells read it; tools that
# must work in non-login shells are also linked into /usr/local/bin.
env_line() {
  $SUDO touch "$DEV_ENV_FILE"
  grep -qxF "$1" "$DEV_ENV_FILE" || echo "$1" | $SUDO tee -a "$DEV_ENV_FILE" >/dev/null
}

git_safe_dir() {
  git config --global --get-all safe.directory 2>/dev/null | grep -qxF "$1" \
    || git config --global --add safe.directory "$1"
}

# A tree installed with sudo stays writable by the user who runs the tools (flutter and cargo write caches inside it).
own_tree() {
  [ -n "$SUDO" ] || return 0
  $SUDO chown -R "$(id -u):$(id -g)" "$@"
}
