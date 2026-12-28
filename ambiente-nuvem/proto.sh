#!/usr/bin/env bash
# protoc and the Dart plugin, for regenerating gRPC/protobuf code from the vauedge-proto submodule. protoc comes from the
# Ubuntu package and protoc_plugin from pub.dev, as in the flutter-rust image of samuelalvesg/ci-images.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=proto


apt_install protobuf-compiler
if command -v dart >/dev/null; then
  if dart pub global list 2>/dev/null | grep -q "^protoc_plugin $PROTOC_PLUGIN_VERSION\$"; then
    log "protoc_plugin $PROTOC_PLUGIN_VERSION already installed"
  else
    dart pub global activate protoc_plugin "$PROTOC_PLUGIN_VERSION" >/dev/null 2>&1 && log "protoc_plugin $PROTOC_PLUGIN_VERSION ok" \
      || log "protoc_plugin failed (not critical; pub.dev reachable?)"
  fi
  # protoc finds its plugins on the PATH; non-login shells do not read the profile file.
  [ -x "$HOME/.pub-cache/bin/protoc-gen-dart" ] && $SUDO ln -sf "$HOME/.pub-cache/bin/protoc-gen-dart" /usr/local/bin/protoc-gen-dart
else
  log "dart is missing: protoc-gen-dart skipped (run flutter.sh first)"
fi
log "$(protoc --version)"
