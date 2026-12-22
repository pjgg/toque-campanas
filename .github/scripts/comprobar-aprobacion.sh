#!/usr/bin/env bash
# Comprueba que el último cambio de una campaña entró por un pull request aprobado por
# otra persona. Es la aprobación previa al envío: funciona en cualquier plan de GitHub.
#
# Uso: comprobar-aprobacion.sh campanas/<nombre>
#
# TOQUE_EXIGIR_APROBACION=no la desactiva (equipos de una sola persona).
set -euo pipefail

carpeta="${1:?Uso: comprobar-aprobacion.sh campanas/<nombre>}"
repo="${GITHUB_REPOSITORY:?Falta GITHUB_REPOSITORY}"

error() {
  echo "::error::$1"
  exit 1
}

if [ "${TOQUE_EXIGIR_APROBACION:-si}" = "no" ]; then
  echo "::warning::La aprobación de otra persona está desactivada (TOQUE_EXIGIR_APROBACION=no)."
  exit 0
fi

commit="$(git log -1 --format=%H -- "$carpeta")"
if [ -z "$commit" ]; then
  error "No hay ningún commit que toque $carpeta."
fi

mapfile -t pulls < <(gh api "repos/$repo/commits/$commit/pulls" | jq -r '.[] | select(.merged_at != null) | .number')
if [ "${#pulls[@]}" -eq 0 ]; then
  error "El último cambio de $carpeta no entró por un pull request. Las campañas se cambian con un pull request que apruebe otra persona."
fi

for pull in "${pulls[@]}"; do
  datos="$(gh api "repos/$repo/pulls/$pull")"
  cabeza="$(jq -r '.head.sha' <<< "$datos")"
  autor="$(jq -r '.user.login' <<< "$datos")"
  # Vale una aprobación de alguien que no sea el autor y hecha sobre el último commit del
  # pull request: una aprobación anterior a un cambio posterior no cuenta.
  aprobadores="$(
    gh api --paginate "repos/$repo/pulls/$pull/reviews" |
      jq -r --arg cabeza "$cabeza" --arg autor "$autor" \
        '.[] | select(.state == "APPROVED" and .commit_id == $cabeza and .user.login != $autor) | .user.login' |
      sort -u | paste -sd ' ' -
  )"
  if [ -n "$aprobadores" ]; then
    echo "El pull request #$pull de $autor está aprobado por: $aprobadores"
    exit 0
  fi
done

error "El pull request (#${pulls[*]}) que trajo el último cambio de $carpeta no tiene la aprobación de otra persona sobre su último commit. Abre un pull request nuevo con la campaña y pide que lo aprueben."
