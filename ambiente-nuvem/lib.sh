# Shared helpers for the cloud setup scripts in this folder. Sourced by each module, never run directly.
# Each module is also inlined by montar-script-unico.sh, so this file must stay plain function definitions.

SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
export DEBIAN_FRONTEND=noninteractive
SYMMETRIS_ENV_FILE="${SYMMETRIS_ENV_FILE:-/etc/profile.d/symmetris-env.sh}"

log() { echo "[setup:${SETUP_MODULE:-geral}] $*"; }
fail() { echo "[setup:${SETUP_MODULE:-geral}] ERRO: $*" >&2; exit 1; }

# apt-get update runs at most once an hour across modules (each module is its own process).
apt_install() {
  local missing=() p stamp=/tmp/symmetris-setup-apt-updated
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
  $SUDO touch "$SYMMETRIS_ENV_FILE"
  grep -qxF "$1" "$SYMMETRIS_ENV_FILE" || echo "$1" | $SUDO tee -a "$SYMMETRIS_ENV_FILE" >/dev/null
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
