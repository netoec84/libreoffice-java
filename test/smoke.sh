#!/usr/bin/env bash
# Uso: test/smoke.sh <imagen>
# Convierte fodt -> odt -> docx -> pdf en el entorno más restrictivo soportado.
set -euo pipefail
image=${1:?falta la imagen}
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
chmod 777 "$out"; cp "$here/sample.fodt" "$out/"
convert() {
  docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL \
    --security-opt no-new-privileges -v "$out:/work" "$image" \
    libreoffice --headless --convert-to "$1" --outdir /work "/work/$2"
}
convert odt sample.fodt
convert docx sample.odt
cp "$out/sample.odt" "$out/from-odt.odt"
cp "$out/sample.docx" "$out/from-docx.docx"
convert pdf from-odt.odt
convert pdf from-docx.docx
for f in from-odt from-docx; do
  [[ $(head -c 5 "$out/$f.pdf") == %PDF- ]] || { echo "PDF inválido: $f" >&2; exit 1; }
  grep -aq Carlito "$out/$f.pdf" || { echo "Calibri no se sustituyó por Carlito: $f" >&2; exit 1; }
done
docker run --rm "$image" node --version
[[ $(docker inspect -f '{{.Config.User}}' "$image") == 65532:65532 ]]
echo "OK $image"
