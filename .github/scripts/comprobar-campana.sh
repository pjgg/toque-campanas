#!/usr/bin/env bash
# Comprueba una campaña con `toque sms check`. No envía nada ni gasta créditos.
#
# Uso: comprobar-campana.sh campanas/<nombre>
#
# TOQUE_SIN_VISTA_PREVIA=si deja los textos de los mensajes fuera de la salida.
set -euo pipefail

carpeta="${1:?Uso: comprobar-campana.sh campanas/<nombre>}"
carpeta="${carpeta%/}"
nombre="$(basename "$carpeta")"
plantilla="$carpeta/plantilla.txt"
csv="$carpeta/clientes.csv"

if [ -z "${TOQUE_API_KEY:-}" ]; then
  echo "::error::Falta el secreto TOQUE_API_KEY. Créalo en Settings > Secrets and variables > Actions."
  exit 1
fi

faltan=0
for fichero in "$plantilla" "$csv"; do
  if [ ! -f "$fichero" ]; then
    echo "::error::Falta el fichero $fichero"
    faltan=1
  fi
done
if [ "$faltan" -ne 0 ]; then
  exit 1
fi

opciones=(--template "$plantilla" --csv "$csv")
if [ "${TOQUE_SIN_VISTA_PREVIA:-}" = "si" ]; then
  opciones+=(--no-preview)
fi

set +e
salida="$(toque sms check "${opciones[@]}" 2>&1)"
estado=$?
set -e

printf '%s\n' "$salida"

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Campaña \`$nombre\`"
    echo
    echo '```'
    printf '%s\n' "$salida"
    echo '```'
    echo
  } >> "$GITHUB_STEP_SUMMARY"
fi

exit "$estado"
