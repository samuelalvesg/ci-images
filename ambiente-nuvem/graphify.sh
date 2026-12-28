#!/usr/bin/env bash
# Graphify CLI only (code map with tree-sitter, no LLM): `graphify update <folder>`. Does not register the assistant skill
# (`graphify install` is a separate step). Needs pypi.org reachable. Experiment: backlog item "avaliar-graphify".
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=graphify

GRAPHIFY_VERSION="${GRAPHIFY_VERSION:-0.9.97}"  # tested on 2026-10-29 (the PyPI package has two "y": graphifyy)

if command -v graphify >/dev/null; then
  log "graphify already installed"
  exit 0
fi
log "installing graphify $GRAPHIFY_VERSION"
if command -v uv >/dev/null; then
  $SUDO env UV_TOOL_DIR=/opt/uv-tools UV_TOOL_BIN_DIR=/usr/local/bin uv tool install "graphifyy==$GRAPHIFY_VERSION" >/dev/null 2>&1 \
    && log "graphify ok" || log "graphify failed (not critical; pypi.org reachable?)"
else
  { apt_install python3-venv python3-pip \
    && $SUDO python3 -m venv /opt/graphify \
    && $SUDO /opt/graphify/bin/pip install -q "graphifyy==$GRAPHIFY_VERSION" \
    && $SUDO ln -sf /opt/graphify/bin/graphify /usr/local/bin/graphify \
    && log "graphify ok"; } >/dev/null 2>&1 || log "graphify failed (not critical; pypi.org reachable?)"
fi
