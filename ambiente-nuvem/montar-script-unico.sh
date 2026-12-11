#!/usr/bin/env bash
# Prints setup-ambiente.sh with every module inlined as a function, for the environment's "Setup script" field, which
# takes one pasted file.
#   bash scripts/nuvem/montar-script-unico.sh > /tmp/setup-nuvem.sh
# Lines marked "bundle:skip" (sourcing lib.sh, finding this folder) are dropped; the shebang of each module too.
set -euo pipefail
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
modules="base dotnet flutter linux-desktop rust docker graphify repos verificar"

body() { sed -e '1{/^#!/d}' -e '/# bundle:skip$/d' "$1"; }

echo '#!/usr/bin/env bash'
echo "# Gerado por scripts/nuvem/montar-script-unico.sh (Symmetris, commit $(git -C "$dir" rev-parse --short HEAD 2>/dev/null || echo '?'))."
echo '# Não edite este arquivo: edite os módulos em scripts/nuvem/ e gere de novo.'
echo 'set -euo pipefail'
body "$dir/lib.sh"
for m in $modules; do
  echo
  echo "modulo_${m//-/_}() ("
  body "$dir/$m.sh"
  echo ')'
done
echo
body "$dir/setup-ambiente.sh" | sed '/^set -euo pipefail$/d'
