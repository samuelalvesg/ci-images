#!/usr/bin/env bash
# Rust for symmetris_native (flutter_rust_bridge/cargokit, toolchain "stable") and vauedge (CI runs cargo fmt --check and
# clippy -D warnings). Reuses a rustup already on the machine; otherwise installs to /opt with rustup-init taken straight
# from static.rust-lang.org (sh.rustup.rs is blocked).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=rust

RUST_TOOLCHAIN="${RUST_TOOLCHAIN:-stable}"
RUST_COMPONENTS="${RUST_COMPONENTS:-rustfmt,clippy}"
RUST_TARGETS="${RUST_TARGETS:-}"     # e.g. "wasm32-unknown-unknown"
RUST_NIGHTLY="${RUST_NIGHTLY:-}"     # web wasm build; ci-images pins nightly-2026-06-01 (with rust-src and wasm32)

opt_install=0
if command -v rustup >/dev/null; then
  log "Rust já presente ($(command -v rustup))"
  ru() { rustup "$@"; }
else
  opt_install=1
  RUSTUP_HOME=/opt/rustup CARGO_HOME=/opt/cargo
  ru() { $SUDO env RUSTUP_HOME="$RUSTUP_HOME" CARGO_HOME="$CARGO_HOME" "$CARGO_HOME/bin/rustup" "$@"; }
  if [ ! -x "$CARGO_HOME/bin/rustup" ]; then
    log "instalando Rust $RUST_TOOLCHAIN em /opt"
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

# Installs the toolchain only when missing: `rustup toolchain install stable` would also update an existing one.
toolchains="$(ru toolchain list)"
grep -q "^${RUST_TOOLCHAIN}" <<<"$toolchains" || ru toolchain install "$RUST_TOOLCHAIN" --profile minimal >/dev/null
for c in ${RUST_COMPONENTS//,/ }; do ru component add --toolchain "$RUST_TOOLCHAIN" "$c" >/dev/null 2>&1 || log "componente $c falhou"; done
for t in ${RUST_TARGETS//,/ }; do ru target add --toolchain "$RUST_TOOLCHAIN" "$t" >/dev/null; done
if [ -n "$RUST_NIGHTLY" ]; then
  ru toolchain install "$RUST_NIGHTLY" --profile minimal -c rust-src -t wasm32-unknown-unknown >/dev/null
  log "nightly $RUST_NIGHTLY ok"
fi
[ "$opt_install" = 0 ] || own_tree /opt/rustup /opt/cargo
log "$(rustc --version)"
