# Guía didáctica — autoinstalación en FreeBSD

Esta guía explica **qué hace** `freebsd-autoinst.sh`, por qué y cómo comprobarlo paso a paso. Está pensada para alguien que viene de Ubuntu y quiere reproducir su software en FreeBSD, con independencia del escritorio que use.

## 0. Antes de empezar

Necesitas:

- Un equipo con FreeBSD 14 (amd64) con conexión a internet.
- Acceso `root` para instalar (o `sudo`).
- Al menos 2 GB libres para el perfil `minimo`; ~21 GB para `todo`.
- El ZIP de la release o un `git clone`.

Comprueba el sistema:

```sh
uname -s                # debe decir FreeBSD
df -h /usr/local        # espacio disponible
```

> **Seguridad:** ejecuta siempre primero `--dry-run`. No instala nada y escribe `plan-instalacion.txt`.

## 1. El inventario: de dónde sale la lista

El equipo de origen tiene 4.606 paquetes dpkg instalados, de los cuales 544 fueron instalados explícitamente por el usuario (`apt-mark showmanual`). Guardamos ambos listados:

```sh
head data/inventory_debian_manual.txt
wc -l data/inventory_debian_full.txt
```

¿Por qué solo los manuales? Porque los otros son dependencias: `pkg` las resolverá automáticamente en FreeBSD. Traducirlas una a una duplicaría el trabajo y podría instalar bibliotecas que en FreeBSD ya están en el sistema base.

## 2. La traducción: Debian → FreeBSD

`data/aliases.tsv` contiene equivalencias comprobadas contra el catálogo oficial `FreeBSD:14:amd64/latest`:

| Ubuntu | FreeBSD | Comentario |
|---|---|---|
| `7zip` | `7-zip` | mismo programa, otro nombre |
| `golang-go` | `go` | toolchain oficial |
| `google-chrome-stable` | `firefox-esr` | Chrome no está en pkg; alternativa libre |
| `language-pack-ast` | `ast-libreoffice` | ¡hay traducción al asturiano! |
| `qemu-system-*` | `qemu-nox11` | una sola build sin GUI |
| `winehq-devel` | `wine-devel` | equivalente oficial |

Si quieres actualizar la tabla cuando salga una versión nueva de FreeBSD:

```sh
python3 tools/update_catalog.py     # descarga packagesite.pkg y regenera packages.tsv
cat data/summary.txt
```

El manifiesto resultante tiene 7 columnas:

```text
perfil <TAB> debian <TAB> freebsd <TAB> origin <TAB> directo_KiB <TAB> total_KiB <TAB> incremental_KiB
```

`incremental_KiB` es el espacio **real** que añade ese paquete al conjunto, descontando dependencias ya contadas. Por eso el informe no suma dos veces `llvm`, `gtk3` o `python`.

Los paquetes que no tienen equivalente están en `data/unsupported.tsv` con el motivo (kernel Linux, systemd, snap, software propietario, etc.).

## 3. Detección de disco

El script hace tres preguntas:

1. ¿Qué discos hay? → `sysctl -n kern.disks`
2. ¿Cuánto mide cada uno? → `diskinfo -v` (o `gpart list` como respaldo)
3. ¿Cuánto espacio libre hay donde se instala? → `df -k /usr/local`

Ejemplo de salida:

```text
SO: FreeBSD | punto de instalacion: /usr/local | disco: 465.00 GB | libre: 312.45 GB (32%)
Discos detectados:
  ada0: 465.00 GB
```

Si estás probando el script fuera de FreeBSD (por ejemplo en Linux), usa `--dry-run`: la detección cae a `df` y el resto del plan funciona igual.

## 4. Verificación de lo que se puede instalar

Para cada paquete seleccionado se comprueba:

- `pkg info -e nombre` → ya instalado (no se vuelve a instalar).
- `pkg search -e nombre` → existe en el repositorio.
- Si no existe → se anota en la sección «No disponibles» del informe.
- Después `pkg install -n -y` calcula dependencias y espacio exacto.
- Si el espacio supera el 90% del libre, se descartan los paquetes más grandes y se anotan en «Omitidos por falta de espacio».

Esto responde a la pregunta: **¿qué cosas se pueden instalar en este disco?**

## 5. El plan antes de instalar

```sh
sh freebsd-autoinst.sh --dry-run --profile todo
cat plan-instalacion.txt
```

El informe incluye: fecha, sistema, perfil, discos, GB libres, contadores y la lista final de paquetes. Léelo antes de dar el paso siguiente.

## 6. Instalación

```sh
sudo sh freebsd-autoinst.sh --profile minimo        # pregunta confirmación
sudo sh freebsd-autoinst.sh --profile todo -y       # sin preguntar
sudo sh freebsd-autoinst.sh --keep-going            # sigue aunque falle un lote
```

La instalación se hace en lotes de 40 paquetes para no superar el límite de argumentos del shell. Todo se registra en `instalacion.log`.

Códigos de salida: `0` correcto / cancelado, `1` error de configuración o permisos, `2` hubo lotes con errores.

## 7. Perfiles y ventajas en equipos antiguos

| Perfil | Paquetes aprox. | Espacio aprox. | Para qué |
|---|---|---|---|
| `minimo` | 82 | 6,9 GB | PC antiguo, disco pequeño, servidor |
| `todo` | 261 | 21,8 GB | reproduces todo el equipo de origen |

**Ventajas de FreeBSD en hardware antiguo:**

1. **Binarios precompilados:** `pkg` instala paquetes listos; no compilas como con Ports ni con `apt` desde fuentes.
2. **Menos RAM:** no hay `systemd`; el sistema base es pequeño y predecible. En equipos con 2–4 GB se nota mucho.
3. **Dependencias finas:** se instala solo lo necesario. No hay bibliotecas duplicadas por cada escritorio.
4. **ZFS eficiente:** compresión LZ4, snapshots y `trim` ayudan en discos mecánicos viejos y SSD pequeños.
5. **Sin telemetría ni servicios ocultos:** menos procesos en segundo plano, menos CPU despierta.
6. **Elección de escritorio:** el script no depende de XFCE; puedes arrancar en consola o usar GNOME/KDE/Wayland según tu máquina.
7. **Freno automático:** si el disco no da más, el script deja de instalar en lugar de llenarlo y dejar el sistema arruinado.

Consejo para un Pentium / Celeron con 2 GB: instala FreeBSD base + `xfce` y ejecuta el perfil `minimo`. Evita `llvm19`, `rust`, `wine-devel` y `qemu` (están en `desarrollo` y `virtualizacion`).

## 8. El espejo bidirectional (GitHub ↔ GitLab)

Ambos repositorios tienen el mismo contenido:

- GitHub: `BENDER35/sc_autoinst_freebsd_C20`
- GitLab: `BENDER_5000/sc_autoinst_freebsd_C20`

El workflow `.github/workflows/mirror.yml` empuja a GitLab; `.gitlab-ci.yml` empuja a GitHub. `scripts/mirror.sh` compara los árboles (`HEAD^{tree}`) antes de enviar y añade el marcador `[skip mirror]` para que el otro lado no vuelva a empujar. Así no hay bucles infinitos.

Para comprobarlo:

```sh
bash mirroring/verify-mirror.sh main
# ESPEJO OK: el contenido de main coincide en GitHub y GitLab
```

Detalles y secrets en [MIRROR.md](../MIRROR.md).

## 9. Release en ZIP

El ZIP se genera con:

```sh
scripts/build-release.sh 1.0.0
# dist/sc_autoinst_freebsd_C20-1.0.0.zip
```

y se publica al crear el tag `v1.0.0` (workflow `release.yml`). Descarga directa:

```sh
curl -fLO https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases/latest/download/sc_autoinst_freebsd_C20-1.0.0.zip
unzip sc_autoinst_freebsd_C20-1.0.0.zip
```

## 10. Ejercicios propuestos

1. Ejecuta `--dry-run` con `minimo` y con `todo`. Compara el espacio estimado.
2. Busca tu aplicación favorita en `data/packages.tsv`. ¿Está traducida?
3. Abre `data/unsupported.tsv` y explica por qué no se puede instalar un paquete.
4. Añade una equivalencia nueva a `aliases.tsv` y regenera el manifiesto.
5. Comprueba el espejo con `verify-mirror.sh`.

## 11. Hoja de atajo

| Acción | Orden |
|---|---|
| Ver plan | `sh freebsd-autoinst.sh --dry-run` |
| Ver perfiles | `sh freebsd-autoinst.sh --list-profiles` |
| Instalar mínimo | `sudo sh freebsd-autoinst.sh --profile minimo` |
| Instalar todo | `sudo sh freebsd-autoinst.sh -y` |
| Verificar espejo | `bash mirroring/verify-mirror.sh` |
| Regenerar catálogo | `python3 tools/update_catalog.py` |
