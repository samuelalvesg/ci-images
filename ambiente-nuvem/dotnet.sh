#!/usr/bin/env bash
# .NET SDK from Ubuntu 24.04 (noble-updates). builds.dotnet.microsoft.com is blocked by the default network policy.
# dotnet-ef comes from nuget.org, as in the dotnet image of samuelalvesg/ci-images.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=dotnet

DOTNET_APT_PKG="${DOTNET_APT_PKG:-dotnet-sdk-${DOTNET_MAJOR}.0}"
INSTALL_DOTNET_EF="${INSTALL_DOTNET_EF:-1}"
DOTNET_EF_VERSION="${DOTNET_EF_VERSION:-${DOTNET_MAJOR}.0.*}"   # same as docker/dotnet-image
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1

# Output captured first: with pipefail, `dotnet --list-sdks | grep -q` can fail on SIGPIPE and force a reinstall.
sdks="$(command -v dotnet >/dev/null && dotnet --list-sdks 2>/dev/null || true)"
if grep -q "^${DOTNET_MAJOR}\." <<<"$sdks"; then
  log ".NET ${DOTNET_MAJOR} already installed"
else
  apt_install "$DOTNET_APT_PKG"
fi

env_line 'export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1'
env_line 'export PATH="$PATH:$HOME/.dotnet/tools"'

if [ "$INSTALL_DOTNET_EF" = 1 ]; then
  if dotnet tool list -g 2>/dev/null | grep -q '^dotnet-ef '; then
    log "dotnet-ef already installed"
  else
    dotnet tool install -g dotnet-ef --version "$DOTNET_EF_VERSION" >/dev/null && log "dotnet-ef ok" \
      || log "dotnet-ef failed (not critical; nuget.org reachable?)"
  fi
  # `dotnet ef` looks for dotnet-ef on the PATH; non-login shells do not read the profile file.
  [ -x "$HOME/.dotnet/tools/dotnet-ef" ] && $SUDO ln -sf "$HOME/.dotnet/tools/dotnet-ef" /usr/local/bin/dotnet-ef
fi
log "dotnet $(dotnet --version)"
