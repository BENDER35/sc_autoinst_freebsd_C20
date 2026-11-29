# Changelog

## [Unreleased]

### Corregido
- `scripts/mirror.sh`: las etiquetas ahora se empujan incluso cuando el árbol de la rama ya está sincronizado.

## [1.0.0] - 2026-11-29

### Añadido
- `freebsd-autoinst.sh`: autoinstalador POSIX `sh` para FreeBSD con `--dry-run`, perfiles, detección de disco y verificación `pkg`.
- Inventario real del equipo: 4.606 paquetes dpkg, 544 instalados manualmente.
- Manifiesto traducido y verificado: 261 paquetes FreeBSD, 143 sin equivalente documentado.
- Catálogo oficial `FreeBSD:14:amd64/latest` usado para tamaños y dependencias.
- Guías didácticas en español, inglés y bable (asturiano), con ventajas en equipos antiguos.
- Mirror bidireccional GitHub ↔ GitLab con anti-bucles `[skip mirror]`.
- Script de verificación de espejo y construcción de ZIP de release.

### Notas
- El perfil `minimo` ocupa ~6,9 GB; el perfil `todo`, ~21,8 GB con dependencias.
- Aplicaciones propietarias sin paquete FreeBSD se documentan en `data/unsupported.tsv`.
