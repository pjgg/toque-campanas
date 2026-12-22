#!/usr/bin/env bash
# Comprueba las campañas que un pull request añade o cambia.
#
# Uso: comprobar-cambios.sh <commit base> <commit del pull request>
set -euo pipefail

base="${1:?Uso: comprobar-cambios.sh <base> <cabeza>}"
cabeza="${2:?Uso: comprobar-cambios.sh <base> <cabeza>}"
aqui="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Las carpetas campanas/<nombre> con algún fichero cambiado entre la base y el pull request.
mapfile -t carpetas < <(
  git diff --name-only --no-renames "$base...$cabeza" -- campanas/ |
    awk -F/ 'NF >= 3 { print $1 "/" $2 }' |
    sort -u
)

if [ "${#carpetas[@]}" -eq 0 ]; then
  echo "Este pull request no cambia ninguna campaña."
  exit 0
fi

fallidas=()
for carpeta in "${carpetas[@]}"; do
  if [ ! -d "$carpeta" ]; then
    echo "La campaña $carpeta se ha borrado: no hay nada que comprobar."
    continue
  fi
  echo "::group::Comprobando $carpeta"
  if ! "$aqui/comprobar-campana.sh" "$carpeta"; then
    fallidas+=("$carpeta")
  fi
  echo "::endgroup::"
done

if [ "${#fallidas[@]}" -gt 0 ]; then
  echo "::error::Campañas con errores: ${fallidas[*]}"
  exit 1
fi

echo "Todas las campañas del pull request son válidas."
