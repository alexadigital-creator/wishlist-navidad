#!/usr/bin/env bash
# Descarga la lista desde Apps Script (anónimo, desde el servidor) y la guarda como JSON estático.
set -euo pipefail
API="${WISHLIST_API:-https://script.google.com/macros/s/AKfycbxjtRffnfqcADEMiBoA4XzEw_B-R8Y4Z0a8bmm_dRLvQohR6RxVZP34P0ldl5mbxM_iXA/exec}"
OUT="${1:-data/wishes.json}"
tmp="$(mktemp)"; raw="$(mktemp)"
for i in 1 2 3 4; do
  if curl -fsSL --max-time 40 "$API?api=list&callback=cb" -o "$raw" \
     && sed -e 's/^cb(//' -e 's/);\?[[:space:]]*$//' "$raw" > "$tmp" \
     && jq -e 'type=="array" and length>0 and all(.[]; has("id") and has("usuario"))' "$tmp" >/dev/null; then ok=1; break; fi
  ok=0; sleep $((i*5))
done
[ "${ok:-0}" = 1 ] || { echo "No se pudo obtener una lista válida; se conserva el archivo anterior" >&2; exit 1; }
# sólo se reescribe si cambió el contenido (la hora de generación no cuenta)
if [ -f "$OUT" ] && [ "$(jq -S -c .wishes "$OUT" 2>/dev/null)" = "$(jq -S -c . "$tmp")" ]; then echo "sin cambios"; exit 0; fi
jq -n --arg g "$(date -u +%FT%TZ)" --slurpfile w "$tmp" '{generated:$g,count:($w[0]|length),wishes:$w[0]}' > "$OUT"
echo "actualizado: $(jq .count "$OUT") deseos"
