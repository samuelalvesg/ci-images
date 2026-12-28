#!/usr/bin/env bash
# Prepares every git clone found on the machine, whatever the repository: submodules (proto/vauedge in the Symmetris
# backend and frontend, proto and third_party in vauedge; builds fail without them), the .NET local tools of each
# .config/dotnet-tools.json, and the Rust toolchain each rust-toolchain.toml pins. Installs the same steps as the
# `prepare-repos` command, because the environment's setup script may run before the repositories are cloned.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=repos

$SUDO tee /usr/local/bin/prepare-repos >/dev/null <<'PREPAREREPOS'
#!/usr/bin/env bash
# prepare-repos [folder...]: submodules, dotnet tool restore and pinned Rust toolchains of each git clone in the folders
# (default: REPO_ROOTS or /home/user /home/claude), one level down. Safe to run again at any time.
set -uo pipefail
log() { echo "[prepare-repos] $*"; }
roots=("$@"); [ "${#roots[@]}" -gt 0 ] || read -r -a roots <<<"${REPO_ROOTS:-/home/user /home/claude}"
# Folders whose rust-toolchain.toml is not installed ahead: fuzzing wants the newest nightly, spikes are experiments.
skip_re="${TOOLCHAIN_SKIP_RE:-/(fuzz|spikes|third_party|target|node_modules|\.git)/}"
# Blobless submodule clones: only the files of the pinned commit are downloaded, not every old version of them.
filter="${SUBMODULE_FILTER-blob:none}"

found=0
for root in "${roots[@]}"; do
  [ -d "$root" ] || continue
  for dir in "$root" "$root"/*/; do
    dir="${dir%/}"
    [ -e "$dir/.git" ] || continue
    found=1
    if [ -f "$dir/.gitmodules" ]; then
      if git -C "$dir" submodule update --init --recursive ${filter:+--filter="$filter"} >/dev/null 2>&1; then
        log "submodules ok ($dir)"
      else
        missing="$(git -C "$dir" submodule status --recursive 2>/dev/null | awk '/^-/ {print $2}' | paste -sd' ' -)"
        log "submodules missing in $dir: ${missing:-?} (a private one needs its repository attached to the session)"
      fi
    fi
    if command -v dotnet >/dev/null; then
      while IFS= read -r manifest; do
        tool_dir="$(dirname "$(dirname "$manifest")")"
        (cd "$tool_dir" && dotnet tool restore >/dev/null 2>&1) \
          && log "dotnet tool restore ok ($tool_dir)" || log "dotnet tool restore failed in $tool_dir"
      done < <(find "$dir" -maxdepth 4 -path '*/.config/dotnet-tools.json' -not -path '*/node_modules/*' 2>/dev/null)
    fi
    if command -v rustup >/dev/null; then
      while IFS= read -r file; do
        [[ "$file/" =~ $skip_re ]] && continue
        tc_dir="$(dirname "$file")"
        # Inside the folder, `rustup toolchain install` with no name installs what the file pins (targets and components too).
        if (cd "$tc_dir" && rustup toolchain install >/dev/null 2>&1); then
          log "toolchain $(cd "$tc_dir" && rustup show active-toolchain 2>/dev/null | cut -d' ' -f1) ok ($tc_dir)"
        else
          log "toolchain of $file failed"
        fi
      done < <(find "$dir" -maxdepth 4 \( -name rust-toolchain.toml -o -name rust-toolchain \) 2>/dev/null)
    fi
  done
done
[ "$found" = 1 ] || log "no git clone in ${roots[*]} (run prepare-repos again after cloning)"
exit 0
PREPAREREPOS
$SUDO chmod +x /usr/local/bin/prepare-repos
prepare-repos
