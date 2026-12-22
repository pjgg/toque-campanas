#!/usr/bin/env bash
# Lanza una campaña: exige que otra persona haya aprobado su pull request, la comprueba,
# deja una etiqueta para que no salga dos veces y la envía.
#
# Entradas, por variables de entorno:
#   CAMPANA       nombre de la carpeta dentro de campanas/
#   CONFIRMACION  el mismo nombre, escrito otra vez por quien lanza
#   REENVIAR      "true" para enviar una campaña que ya tiene etiqueta de envío
set -euo pipefail

aqui="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
campana="${CAMPANA:?Falta CAMPANA}"
confirmacion="${CONFIRMACION:-}"
reenviar="${REENVIAR:-false}"

error() {
  echo "::error::$1"
  exit 1
}

resumen() {
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    printf '%s\n' "$@" >> "$GITHUB_STEP_SUMMARY"
  fi
}

if ! [[ "$campana" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]]; then
  error "El nombre de la campaña solo puede llevar letras sin tilde, números, guiones y guiones bajos."
fi

carpeta="campanas/$campana"
if [ ! -d "$carpeta" ]; then
  error "No existe la carpeta $carpeta en esta rama."
fi
if [[ "$campana" == ejemplo-* ]]; then
  error "Las campañas de ejemplo no se envían. Copia la carpeta con otro nombre y pon tus datos."
fi
if [ "$confirmacion" != "$campana" ]; then
  error "La confirmación no coincide con el nombre de la campaña. No se ha enviado nada."
fi

# Una etiqueta enviada/<campaña>/<fecha> por cada lanzamiento. Si ya hay alguna, la campaña
# no vuelve a salir salvo que se pida expresamente.
git fetch --quiet --tags origin
anteriores="$(git tag --list "enviada/$campana/*")"
if [ -n "$anteriores" ] && [ "$reenviar" != "true" ]; then
  echo "Lanzamientos anteriores de esta campaña:"
  printf '%s\n' "$anteriores" | sed 's/^/  /'
  error "Esta campaña ya se lanzó. Para enviarla otra vez, marca la casilla de reenviar."
fi

echo "::group::Aprobación de otra persona"
"$aqui/comprobar-aprobacion.sh" "$carpeta"
echo "::endgroup::"

echo "::group::Comprobación antes de enviar"
if ! "$aqui/comprobar-campana.sh" "$carpeta"; then
  echo "::endgroup::"
  error "La campaña tiene errores. No se ha enviado nada."
fi
echo "::endgroup::"

# La etiqueta se deja antes de enviar. Si el envío fallara a medias, es preferible una
# campaña marcada que no salió a una campaña que sale dos veces.
etiqueta="enviada/$campana/$(date -u +%Y%m%d-%H%M%S)"
git -c user.name="github-actions[bot]" \
    -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
    tag -a "$etiqueta" -m "Campaña $campana lanzada por ${GITHUB_ACTOR:-desconocido} (ejecución ${GITHUB_RUN_ID:-local})"
git push --quiet origin "$etiqueta"

set +e
salida="$(toque sms send --template "$carpeta/plantilla.txt" --csv "$carpeta/clientes.csv" 2>&1)"
estado=$?
set -e
printf '%s\n' "$salida"

if [ "$estado" -ne 0 ]; then
  resumen "### La campaña \`$campana\` NO se ha confirmado" "" \
    "El envío ha devuelto un error. La etiqueta \`$etiqueta\` se queda puesta para evitar un envío doble." \
    "Mira en el panel de toque.cc si la campaña aparece antes de volver a lanzarla con la casilla de reenviar." \
    "" '```' "$salida" '```'
  error "El envío ha fallado. Revisa en toque.cc si la campaña llegó a crearse antes de reenviar."
fi

identificador="$(printf '%s\n' "$salida" | sed -n 's/^Job ID:[[:space:]]*//p' | head -n 1)"
resumen "### Campaña \`$campana\` enviada" "" \
  "- Identificador en toque: \`${identificador:-no disponible}\`" \
  "- Etiqueta en el repositorio: \`$etiqueta\`" \
  "- Lanzada por: ${GITHUB_ACTOR:-desconocido}" \
  "" \
  "El estado de cada mensaje y el informe de entrega y coste están en el panel de toque.cc."
