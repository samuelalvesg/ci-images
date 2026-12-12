#!/usr/bin/env bash
# Flutter SDK from the official release archive on GCS (github.com is not needed). The archive is checked against the
# sha256 of Google's release manifest before extraction, as in the flutter image of samuelalvesg/ci-images.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=flutter

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.0}"   # reference version of every repo (frontend ci.yml, ci-images, docs/DEVELOPMENT.md)
FLUTTER_CHANNEL="${FLUTTER_CHANNEL:-stable}"
FLUTTER_DIR="${FLUTTER_DIR:-/opt/flutter-${FLUTTER_VERSION}}"
INSTALL_MELOS="${INSTALL_MELOS:-0}"   # melos is a dev_dependency (^7.8.1) of the frontend; the global 8.x breaks pub get ("Creation failed .dart_tool")
RELEASES="https://storage.googleapis.com/flutter_infra_release/releases"

if [ -x "$FLUTTER_DIR/bin/flutter" ]; then
  log "Flutter $FLUTTER_VERSION já presente"
else
  # Google publishes the Linux archive for x86_64 only; ci-images builds arm64 from the git tag instead.
  [ "$(uname -m)" = "x86_64" ] || fail "só há tarball do Flutter para x86_64 (máquina: $(uname -m))"
  log "baixando Flutter $FLUTTER_VERSION ($FLUTTER_CHANNEL)"
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  curl -fsSL --retry 4 --retry-delay 3 "$RELEASES/releases_linux.json" -o "$tmp/releases.json"
  entry() {
    jq -r --arg v "$FLUTTER_VERSION" --arg c "$FLUTTER_CHANNEL" \
      "first(.releases[] | select(.version==\$v and .channel==\$c)) | .$1 // empty" "$tmp/releases.json"
  }
  archive="$(entry archive)"; sha="$(entry sha256)"
  [ -n "$archive" ] && [ -n "$sha" ] || fail "Flutter $FLUTTER_VERSION ($FLUTTER_CHANNEL) não está no manifesto de releases"
  curl -fsSL --retry 4 --retry-delay 3 "$RELEASES/$archive" -o "$tmp/flutter.tar.xz"
  echo "$sha  $tmp/flutter.tar.xz" | sha256sum -c --quiet - || fail "sha256 do tarball não confere com o manifesto"
  tar -xJf "$tmp/flutter.tar.xz" -C "$tmp"
  $SUDO mkdir -p "$(dirname "$FLUTTER_DIR")"
  $SUDO rm -rf "$FLUTTER_DIR"
  $SUDO mv "$tmp/flutter" "$FLUTTER_DIR"
  own_tree "$FLUTTER_DIR"
fi

git_safe_dir "$FLUTTER_DIR"
$SUDO ln -sf "$FLUTTER_DIR/bin/flutter" /usr/local/bin/flutter
$SUDO ln -sf "$FLUTTER_DIR/bin/dart" /usr/local/bin/dart
export PATH="$FLUTTER_DIR/bin:$HOME/.pub-cache/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true DART_DISABLE_TELEMETRY=1 CI=true
env_line "export PATH=\"$FLUTTER_DIR/bin:\$HOME/.pub-cache/bin:\$PATH\""
env_line 'export FLUTTER_SUPPRESS_ANALYTICS=true DART_DISABLE_TELEMETRY=1'

# Flutter and Dart keep separate analytics switches; the network policy refuses google-analytics.com anyway.
flutter config --no-analytics >/dev/null 2>&1 || true
dart --disable-analytics >/dev/null 2>&1 || true
flutter precache --web >/dev/null 2>&1 || log "flutter precache falhou (será feito no 1º uso)"

if [ "$INSTALL_MELOS" = "1" ] && ! command -v melos >/dev/null; then
  dart pub global activate melos >/dev/null 2>&1 && log "melos ok" || log "melos falhou (não crítico)"
fi
log "$(flutter --version 2>/dev/null | head -1)"
