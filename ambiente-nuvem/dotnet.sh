#!/usr/bin/env bash
# .NET SDK from Ubuntu 24.04 (noble-updates). builds.dotnet.microsoft.com is blocked by the default network policy.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=dotnet

DOTNET_MAJOR="${DOTNET_MAJOR:-10}"            # backend builds net10.0
DOTNET_APT_PKG="${DOTNET_APT_PKG:-dotnet-sdk-${DOTNET_MAJOR}.0}"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1

# Output captured first: with pipefail, `dotnet --list-sdks | grep -q` can fail on SIGPIPE and force a reinstall.
sdks="$(command -v dotnet >/dev/null && dotnet --list-sdks 2>/dev/null || true)"
if grep -q "^${DOTNET_MAJOR}\." <<<"$sdks"; then
  log ".NET ${DOTNET_MAJOR} já presente"
else
  apt_install "$DOTNET_APT_PKG"
fi

env_line 'export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1'
env_line 'export PATH="$PATH:$HOME/.dotnet/tools"'
log "dotnet $(dotnet --version)"
