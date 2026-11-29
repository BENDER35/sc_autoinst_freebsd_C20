# Mirror bidireccional GitHub ↔ GitLab

GitHub (principal): `BENDER35/sc_autoinst_freebsd_C20`
GitLab (espejo): `BENDER_5000/sc_autoinst_freebsd_C20`

Ambos sentidos usan el mismo script, `scripts/mirror.sh`, y el marcador `[skip mirror]` para evitar bucles:

| Sentido | Disparador | Credencial | Remote destino |
|---|---|---|---|
| GitHub → GitLab | `push` a `main`, tags `v*`, `workflow_dispatch` |Secreto GitHub `GL_TOKEN` | `https://oauth2:${GL_TOKEN}@gitlab.com/BENDER_5000/sc_autoinst_freebsd_C20.git` |
| GitLab → GitHub | `push` a `main`, `web`, `schedule` | Variable GitLab `GH_TOKEN` (masked) | `https://x-access-token:${GH_TOKEN}@github.com/BENDER35/sc_autoinst_freebsd_C20.git` |

`scripts/mirror.sh` compara `HEAD^{tree}` de ambos lados: si el contenido ya coincide, no hace nada. Si difiere, integra cambios concurrentes con `git merge`, crea un commit vacío marcado cuando hace falta y empuja la rama y las etiquetas.

## Configuración de secrets (una sola vez)

Token de GitLab con scope `api` o `write_repository`:

```sh
glab auth status                       # comprobar sesión como BENDER_5000
gh secret set GL_TOKEN --repo BENDER35/sc_autoinst_freebsd_C20 < token-gitlab.txt
```

Token de GitHub con scopes `repo` + `workflow`:

```sh
gh auth status                         # comprobar sesión como BENDER35
glab api --method POST \
  --field key=GH_TOKEN \
  --field value="$(gh auth token)" \
  --field protected=true \
  --field masked=true \
  projects/BENDER_5000%2Fsc_autoinst_freebsd_C20/variables
```

## Verificación manual

```sh
bash mirroring/verify-mirror.sh main
```

El script clona ambas ramas, compara el árbol (`tree`) y el `HEAD`, e imprime `ESPEJO OK` si el contenido coincide (los hashes de commit pueden diferir porque cada lado genera commits de merge distintos).

## Prueba de ida y vuelta

1. Hacer un commit en GitHub y esperar al workflow `mirror-to-gitlab`.
2. Comprobar con `verify-mirror.sh`.
3. Hacer un commit en GitLab y esperar al job `mirror-to-github`.
4. Volver a comprobar.

Los commits generados por el mirror incluyen `[skip mirror]`, por lo que el sentido inverso no vuelve a empujar.

## Registro de verificaciones

## Verificación realizada (2026-11-29)

| Comprobación | Resultado |
|---|---|
| Workflow GitHub → GitLab (`mirror-to-gitlab`, run `46250681931`) | success |
| Pipeline GitLab → GitHub (`mirror-to-github`) | omitido correctamente por `[skip mirror]` (solo `verify-manifest` se ejecutó) |
| Árbol de `main` en GitHub | `c22cf700a75851c2a2f9af6299e24bd6d00d95e5` |
| Árbol de `main` en GitLab | `c22cf700a75851c2a2f9af6299e24bd6d00d95e5` |
| `mirroring/verify-mirror.sh main` | `ESPEJO OK` |

Los hashes de `HEAD` difieren porque cada lado genera su propio commit de merge, pero el **contenido (tree) es idéntico**.

### Prueba de sentido inverso (GitLab → GitHub)

| Comprobación | Resultado |
|---|---|
| Commit creado en GitLab | `229aa0bdaeff84f03836d10c10ee2f4da36914ad` |
| Pipeline GitLab (`3128546888`) | success — job `mirror-to-github` completado |
| Commit recibido en GitHub | `baf6f94f1c0317e0c2562e3824b1f36f9be3321a` |
| Workflow GitHub para ese commit | `skipped` gracias a `[skip mirror]` (sin bucle) |
| `verify-mirror.sh main` tras la vuelta | `ESPEJO OK` (tree `77d071f6e76193ea80e0f07e37a1cccdd485f1f7`) |

### Release y etiqueta

| Comprobación | Resultado |
|---|---|
| Tag `v1.0.0` en GitHub | `be68d58` — release publicada con `sc_autoinst_freebsd_C20-1.0.0.zip` |
| Tag `v1.0.0` en GitLab | sincronizado y con release propia con el mismo ZIP como asset |
| Verificación final `verify-mirror.sh main` | `ESPEJO OK` (tree `6308123c68e33b27b96c646e8872bab2c554483b`) |
