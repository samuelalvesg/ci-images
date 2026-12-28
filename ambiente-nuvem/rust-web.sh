#!/usr/bin/env bash
# Tools for the Flutter web build with Rust (wasm32 + atomics) and for flutter_rust_bridge codegen, with the versions of
# the rust image of samuelalvesg/ci-images: the dated nightly with rust-src and wasm32, flutter_rust_bridge_codegen,
# wasm-pack and wasm-opt (binaryen). FRB_VERSION must match flutter_rust_bridge in the app (pubspec.yaml and Cargo.toml).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=rust-web

# sha256 of the release file, taken on 2026-12-28 (the project publishes no checksum).
WASM_PACK_SHA256="${WASM_PACK_SHA256:-278a8d668085821f4d1a637bd864f1713f872b0ae3a118c77562a308c0abfe8d}"
BINARYEN_SHA256="${BINARYEN_SHA256:-3dc677006555b355ea2da5e82602065a161d5e83eaefd3f759afa00b96e83212}"
[ "$(uname -m)" = "x86_64" ] || fail "only x86_64 is covered here (machine: $(uname -m))"
command -v cargo >/dev/null || fail "cargo is missing: run rust.sh first"

if [ -x /opt/cargo/bin/rustup ] && [ "$(command -v rustup)" = /usr/local/bin/rustup ]; then
  ru() { $SUDO env RUSTUP_HOME=/opt/rustup CARGO_HOME=/opt/cargo /opt/cargo/bin/rustup "$@"; }
else
  ru() { rustup "$@"; }
fi
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

ru toolchain list | grep -q "^${RUST_NIGHTLY}-" \
  || ru toolchain install "$RUST_NIGHTLY" --profile minimal -c rust-src -t wasm32-unknown-unknown >/dev/null 2>&1
log "toolchain $RUST_NIGHTLY ok"

# Release archive: fetch, check, unpack one binary into /usr/local/bin.
fetch_bin() {  # fetch_bin <url> <sha256> <path of the binary inside the archive> <name>
  curl -fsSL --retry 4 --retry-delay 3 "$1" -o "$tmp/$4.tgz"
  echo "$2  $tmp/$4.tgz" | sha256sum -c --quiet - || fail "sha256 of $4 does not match"
  tar -xzf "$tmp/$4.tgz" -C "$tmp"
  $SUDO install -m 0755 "$tmp/$3" "/usr/local/bin/$4"
}

if wasm-pack --version 2>/dev/null | grep -q " $WASM_PACK_VERSION\$"; then
  log "wasm-pack $WASM_PACK_VERSION already installed"
else
  fetch_bin "https://github.com/rustwasm/wasm-pack/releases/download/v$WASM_PACK_VERSION/wasm-pack-v$WASM_PACK_VERSION-x86_64-unknown-linux-musl.tar.gz" \
    "$WASM_PACK_SHA256" "wasm-pack-v$WASM_PACK_VERSION-x86_64-unknown-linux-musl/wasm-pack" wasm-pack
  log "wasm-pack $WASM_PACK_VERSION ok"
fi

if wasm-opt --version 2>/dev/null | grep -q "version_$BINARYEN_VERSION"; then
  log "wasm-opt $BINARYEN_VERSION already installed"
else
  curl -fsSL --retry 4 --retry-delay 3 -o "$tmp/binaryen.tgz" \
    "https://github.com/WebAssembly/binaryen/releases/download/version_$BINARYEN_VERSION/binaryen-version_$BINARYEN_VERSION-x86_64-linux.tar.gz"
  echo "$BINARYEN_SHA256  $tmp/binaryen.tgz" | sha256sum -c --quiet - || fail "sha256 of binaryen does not match"
  $SUDO rm -rf /opt/binaryen && $SUDO mkdir -p /opt/binaryen
  $SUDO tar -xzf "$tmp/binaryen.tgz" -C /opt/binaryen --strip-components=1
  $SUDO ln -sf /opt/binaryen/bin/wasm-opt /usr/local/bin/wasm-opt
  log "wasm-opt $BINARYEN_VERSION ok"
fi

# No prebuilt Linux binary of the codegen is published, so it is built from crates.io (a few minutes, once).
if flutter_rust_bridge_codegen --version 2>/dev/null | grep -q " $FRB_VERSION\$"; then
  log "flutter_rust_bridge_codegen $FRB_VERSION already installed"
else
  log "building flutter_rust_bridge_codegen $FRB_VERSION (cargo install, a few minutes)"
  $SUDO env PATH="$PATH" ${RUSTUP_HOME:+RUSTUP_HOME="$RUSTUP_HOME"} ${CARGO_HOME:+CARGO_HOME="$CARGO_HOME"} \
    cargo install --locked --root /usr/local --quiet "flutter_rust_bridge_codegen@$FRB_VERSION"
  log "flutter_rust_bridge_codegen $FRB_VERSION ok"
fi
