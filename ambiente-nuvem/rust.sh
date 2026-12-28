#!/usr/bin/env bash
# Rust for symmetris_native (flutter_rust_bridge/cargokit, toolchain "stable"), vauedge and the other Rust repos. Reuses
# a rustup already on the machine (the cloud image ships one); otherwise installs to /opt with rustup-init taken straight
# from static.rust-lang.org (sh.rustup.rs is blocked). Toolchains pinned by a repo's rust-toolchain.toml are installed
# by repos.sh; RUST_EXTRA_TOOLCHAINS installs them ahead of the clones.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=rust

RUST_TOOLCHAIN="${RUST_TOOLCHAIN:-stable}"
RUST_COMPONENTS="${RUST_COMPONENTS:-rustfmt,clippy}"
RUST_TARGETS="${RUST_TARGETS:-wasm32-unknown-unknown}"
# Space-separated "toolchain[:target,target]". Defaults: the vauedge pin and the pin of the frontend Rust packages.
RUST_EXTRA_TOOLCHAINS="${RUST_EXTRA_TOOLCHAINS-1.100.1:x86_64-unknown-linux-musl,wasm32-unknown-unknown 1.95:wasm32-unknown-unknown}"

opt_install=0
if command -v rustup >/dev/null && [ "$(command -v rustup)" != /usr/local/bin/rustup ]; then
  log "Rust already installed ($(command -v rustup))"
  ru() { rustup "$@"; }
  # The image puts ~/.cargo/bin on the PATH of its own shells only; links keep the tools reachable from any shell.
  rustup_bin="$(dirname "$(command -v rustup)")"
  for b in cargo rustc rustup rustfmt cargo-fmt cargo-clippy clippy-driver rustdoc; do
    [ -e "$rustup_bin/$b" ] && [ ! -e "/usr/local/bin/$b" ] && $SUDO ln -s "$rustup_bin/$b" "/usr/local/bin/$b"
  done
  env_line "export PATH=\"\$PATH:$rustup_bin\""
else
  opt_install=1
  RUSTUP_HOME=/opt/rustup CARGO_HOME=/opt/cargo
  ru() { $SUDO env RUSTUP_HOME="$RUSTUP_HOME" CARGO_HOME="$CARGO_HOME" "$CARGO_HOME/bin/rustup" "$@"; }
  if [ ! -x "$CARGO_HOME/bin/rustup" ]; then
    log "installing Rust $RUST_TOOLCHAIN to /opt"
    apt_install build-essential pkg-config libssl-dev curl ca-certificates
    $SUDO mkdir -p "$RUSTUP_HOME" "$CARGO_HOME"
    tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
    curl -fsSL --retry 4 https://static.rust-lang.org/rustup/dist/x86_64-unknown-linux-gnu/rustup-init -o "$tmp/rustup-init"
    chmod +x "$tmp/rustup-init"
    $SUDO env RUSTUP_HOME="$RUSTUP_HOME" CARGO_HOME="$CARGO_HOME" "$tmp/rustup-init" -y --no-modify-path \
      --profile minimal --default-toolchain "$RUST_TOOLCHAIN" >/dev/null
  fi
  # Wrappers instead of symlinks: a symlinked rustup proxy looks for ~/.rustup when RUSTUP_HOME is unset, which is the
  # case in non-login shells that never read /etc/profile.d.
  for b in cargo rustc rustup rustfmt cargo-fmt cargo-clippy clippy-driver rustdoc; do
    printf '#!/bin/sh\nexport RUSTUP_HOME=%s CARGO_HOME=%s\nexec %s/bin/%s "$@"\n' \
      "$RUSTUP_HOME" "$CARGO_HOME" "$CARGO_HOME" "$b" | $SUDO tee "/usr/local/bin/$b" >/dev/null
    $SUDO chmod +x "/usr/local/bin/$b"
  done
  env_line "export RUSTUP_HOME=\"$RUSTUP_HOME\" CARGO_HOME=\"$CARGO_HOME\""
fi

# musl-gcc for C code in crates built for x86_64-unknown-linux-musl (vauedge static release).
apt_install musl-tools

# Installs a toolchain only when missing: `rustup toolchain install stable` would also update an existing one.
add_toolchain() {  # add_toolchain <name> <comma targets> <comma components>
  local name="$1" t c
  ru toolchain list | grep -q "^${name}[-(]" || ru toolchain list | grep -qx "$name" \
    || ru toolchain install "$name" --profile minimal >/dev/null 2>&1
  for c in ${3//,/ }; do ru component add --toolchain "$name" "$c" >/dev/null 2>&1 || log "component $c failed ($name)"; done
  for t in ${2//,/ }; do ru target add --toolchain "$name" "$t" >/dev/null 2>&1 || log "target $t failed ($name)"; done
  log "toolchain $name ok${2:+ (targets: $2)}"
}

add_toolchain "$RUST_TOOLCHAIN" "$RUST_TARGETS" "$RUST_COMPONENTS"
for spec in $RUST_EXTRA_TOOLCHAINS; do
  add_toolchain "${spec%%:*}" "$([ "${spec#*:}" = "$spec" ] || echo "${spec#*:}")" "$RUST_COMPONENTS"
done
[ "$opt_install" = 0 ] || own_tree /opt/rustup /opt/cargo
log "$(rustc --version)"
