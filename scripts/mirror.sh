#!/usr/bin/env bash
# Sincroniza SOURCE_URL -> TARGET_URL para una rama, evitando bucles infinitos.
# Usado por .github/workflows/mirror.yml y .gitlab-ci.yml.
set -Eeuo pipefail

BRANCH="${BRANCH:-main}"
SOURCE_URL="${SOURCE_URL:?Falta SOURCE_URL}"
TARGET_URL="${TARGET_URL:?Falta TARGET_URL}"
MIRROR_MESSAGE="${MIRROR_MESSAGE:-chore(mirror): sincronizacion automatica [skip mirror]}"
SKIP_MARKER='[skip mirror]'
WORK="$(mktemp -d "${TMPDIR:-/tmp}/mirror.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

log() { printf '[mirror] %s\n' "$*"; }

git config --global user.name "${MIRROR_USER:-mirror-bot}"
git config --global user.email "${MIRROR_EMAIL:-mirror-bot@users.noreply.github.com}"

log "Clonando rama $BRANCH desde la fuente"
git clone --quiet --branch "$BRANCH" --single-branch "$SOURCE_URL" "$WORK/repo"
cd "$WORK/repo"
git remote add mirror "$TARGET_URL"

# Las etiquetas se sincronizan siempre, incluso si el arbol de la rama ya coincide.
git push --quiet mirror --tags || log "Aviso: no se pudieron enviar etiquetas"

if git ls-remote --exit-code --heads mirror "$BRANCH" >/dev/null 2>&1; then
    log "Obteniendo rama $BRANCH del destino para detectar cambios concurrentes"
    git fetch --quiet mirror "$BRANCH"
    SRC_TREE="$(git rev-parse 'HEAD^{tree}')"
    DST_TREE="$(git rev-parse 'FETCH_HEAD^{tree}')"
    if [ "$SRC_TREE" = "$DST_TREE" ]; then
        log "Sin diferencias: repositorios ya sincronizados"
        exit 0
    fi
    log "Arboles distintos: integrando cambios del destino"
    if ! git merge --no-edit -m "$MIRROR_MESSAGE" FETCH_HEAD; then
        log "Conflicto al integrar; se aborta la sincronizacion"
        git merge --abort || true
        exit 1
    fi
fi

# El ultimo commit debe llevar el marcador para que el CI inverso no haga loop.
if ! git log -1 --pretty=%B | grep -qF "$SKIP_MARKER"; then
    git commit --quiet --allow-empty -m "$MIRROR_MESSAGE"
fi

log "Enviando $BRANCH y etiquetas al destino"
git push --quiet mirror "HEAD:refs/heads/$BRANCH"
git push --quiet mirror --tags || log "Aviso: no se pudieron enviar etiquetas"
log "Sincronizacion completada"
