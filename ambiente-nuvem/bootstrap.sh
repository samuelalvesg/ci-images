#!/usr/bin/env bash
# Short version for the environment's "Setup script" field, when the single file of montar-script-unico.sh is too long
# for it: downloads this folder from samuelalvesg/ci-images at a fixed commit and runs setup-ambiente.sh. Paste it with
# CI_IMAGES_REF set to a commit hash (a hash names exactly one version of the files; a branch name follows new commits).
# Any variable of setup-ambiente.sh (INSTALL_*, versions) can be exported above the last line.
set -euo pipefail
CI_IMAGES_REF="${CI_IMAGES_REF:-main}"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
base="https://raw.githubusercontent.com/samuelalvesg/ci-images/$CI_IMAGES_REF/ambiente-nuvem"
dir="/opt/dev-setup/$CI_IMAGES_REF"
$SUDO mkdir -p "$dir" && $SUDO chown "$(id -u):$(id -g)" "$dir"
for f in lib setup-ambiente base dotnet flutter linux-desktop rust rust-web proto docker graphify repos verificar; do
  curl -fsSL --retry 4 --retry-delay 3 "$base/$f.sh" -o "$dir/$f.sh"
done
echo "[bootstrap] ci-images $CI_IMAGES_REF in $dir"
bash "$dir/setup-ambiente.sh"
