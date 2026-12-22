#!/usr/bin/env bash
# Descarga el CLI de toque y lo deja en el PATH del job.
#
# TOQUE_CLI_URL permite fijar otra descarga (por ejemplo, una versión concreta).
set -euo pipefail

url="${TOQUE_CLI_URL:-https://storage.googleapis.com/prod-el-toque-public-assets/cli/latest/toque-linux-amd64}"
destino="${RUNNER_TEMP:-/tmp}/toque-bin"

mkdir -p "$destino"
curl --fail --silent --show-error --location --retry 3 --output "$destino/toque" "$url"
chmod +x "$destino/toque"

if [ -n "${GITHUB_PATH:-}" ]; then
  echo "$destino" >> "$GITHUB_PATH"
fi

"$destino/toque" version

# Las comprobaciones necesitan `toque sms check`, que las versiones antiguas del CLI no tienen.
# La ayuda se guarda antes de buscar en ella: en una tubería, `grep -q` termina en la primera
# coincidencia, el CLI muere a medio escribir y pipefail lo cuenta como fallo, a ratos.
ayuda="$("$destino/toque" sms --help 2>&1)"
if ! grep -Eq '^[[:space:]]+check[[:space:]]' <<< "$ayuda"; then
  echo "::error::Este CLI de toque no tiene el comando 'sms check'. Hace falta una versión más reciente."
  exit 1
fi
