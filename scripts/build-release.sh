#!/usr/bin/env bash
# Construye el ZIP de release con el contenido del repositorio.
# Uso: scripts/build-release.sh 1.0.0 -> dist/sc_autoinst_freebsd_C20-1.0.0.zip
set -Eeuo pipefail

VERSION="${1:-1.0.0}"
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
NAME="sc_autoinst_freebsd_C20-${VERSION}"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/release.XXXXXX")/${NAME}"
DIST="$ROOT/dist"
trap 'rm -rf "$(dirname "$STAGE")"' EXIT
mkdir -p "$STAGE" "$DIST"

for f in freebsd-autoinst.sh README.md LICENSE CHANGELOG.md MIRROR.md \
         .gitlab-ci.yml data scripts tools docs mirroring .github; do
    if [ -e "$ROOT/$f" ]; then
        mkdir -p "$STAGE/$(dirname "$f")"
        cp -R "$ROOT/$f" "$STAGE/$f"
    fi
done

# El catalogo crudo (65 MiB) no se distribuye: el manifiesto ya trae los calculos.
rm -f "$STAGE/data/packagesite.yaml" "$STAGE/data/packagesite.pkg"

( cd "$(dirname "$STAGE")" && zip -qr "$DIST/${NAME}.zip" "$NAME" )
if SIZE=$(stat -c%s "$DIST/${NAME}.zip" 2>/dev/null); then :; else SIZE=$(stat -f%z "$DIST/${NAME}.zip"); fi
printf 'Creado: %s (%s KiB)\n' "$DIST/${NAME}.zip" "$(( SIZE / 1024 ))"
