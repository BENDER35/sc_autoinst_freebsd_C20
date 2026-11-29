#!/usr/bin/env bash
# Verifica que GitHub y GitLab apuntan al mismo arbol en la rama indicada.
# Uso: mirroring/verify-mirror.sh [rama] [repo-github] [repo-gitlab]
set -Eeuo pipefail

BRANCH="${1:-main}"
GH_REPO="${2:-BENDER35/sc_autoinst_freebsd_C20}"
GL_REPO="${3:-BENDER_5000/sc_autoinst_freebsd_C20}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/verify-mirror.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

fetch_head() {
    url="$1"; dir="$2"
    git clone --quiet --no-checkout --single-branch --branch "$BRANCH" "$url" "$dir"
    printf '%s %s\n' "$(git -C "$dir" rev-parse 'HEAD^{tree}')" "$(git -C "$dir" rev-parse HEAD)"
}

read -r GH_TREE GH_SHA <<EOF
$(fetch_head "https://github.com/${GH_REPO}.git" "$WORK/gh")
EOF
read -r GL_TREE GL_SHA <<EOF
$(fetch_head "https://gitlab.com/${GL_REPO}.git" "$WORK/gl")
EOF

printf 'GitHub : tree=%s head=%s\n' "$GH_TREE" "$GH_SHA"
printf 'GitLab : tree=%s head=%s\n' "$GL_TREE" "$GL_SHA"

if [ "$GH_TREE" = "$GL_TREE" ]; then
    printf 'ESPEJO OK: el contenido de %s coincide en GitHub y GitLab\n' "$BRANCH"
    exit 0
fi
printf 'ESPEJO DESINCRONIZADO: los arboles difieren\n' >&2
exit 1
