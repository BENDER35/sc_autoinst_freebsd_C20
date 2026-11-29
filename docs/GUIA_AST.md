# Guía didáctica — autoinstalación en FreeBSD

Esta guía esplica **qué fai** `freebsd-autoinst.sh`, por qué y cómo comprobar cada pasu. Pensóse pa quien vien d'Ubuntu y quier tornar a asitiar el so software en FreeBSD, ensin importar l'escritoriu que use.

## 0. Antes d'empezar

Precises:

- Un equipu con FreeBSD 14 (amd64) y conexón a internet.
- Accesu `root` pa instalar (o `sudo`).
- Siquier 2 GB llibres pal perfil `minimo`; unos 21 GB pa `todo`.
- El ZIP de la release o un `git clone`.

Comprueba'l sistema:

```sh
uname -s                # tien de dicir FreeBSD
df -h /usr/local        # espaciu disponible
```

> **Seguridá:** ejecuta primero siempre `--dry-run`. N'instala nada y escribe `plan-instalacion.txt`.

## 1. L'inventariu: d'ónde sale la llista

L'equipu d'orixe tien 4.606 paquetes dpkg instalaos, de los que 544 foron instalaos espresamente pol usuariu (`apt-mark showmanual`). Guardamos dambes llistes:

```sh
head data/inventory_debian_manual.txt
wc -l data/inventory_debian_full.txt
```

¿Por qué solo los manuales? Porque los demás son dependencies: `pkg` les resuelve automaticamente en FreeBSD. Traduciles toos duplicaría'l trabayu y podría instalar biblioteques que yá tán nel sistema base de FreeBSD.

## 2. La traducción: Debian → FreeBSD

`data/aliases.tsv` tien les equivalencies comprobaes contra'l catálogu oficial `FreeBSD:14:amd64/latest`:

| Ubuntu | FreeBSD | Comentariu |
|---|---|---|
| `7zip` | `7-zip` | el mesmu programa, otru nome |
| `golang-go` | `go` | ferramienta oficial |
| `google-chrome-stable` | `firefox-esr` | Chrome nun ta en pkg; alternativa llibre |
| `language-pack-ast` | `ast-libreoffice` | ¡hai traducción al asturianu! |
| `qemu-system-*` | `qemu-nox11` | una sola compilación ensin GUI |
| `winehq-devel` | `wine-devel` | equivalente oficial |

Si quieres anovar la tabla cuando salga una versión nueva de FreeBSD:

```sh
python3 tools/update_catalog.py     # baxa packagesite.pkg y rexenera packages.tsv
cat data/summary.txt
```

El manifiestu resultante tien 7 columnes:

```text
perfil <TAB> debian <TAB> freebsd <TAB> origin <TAB> directo_KiB <TAB> total_KiB <TAB> incremental_KiB
```

`incremental_KiB` ye l'espaciu **real** que apurre cada paquete al conxuntu, descontando les dependencies yá contaes. Por eso l'informe nun cunta dos veces `llvm`, `gtk3` nin `python`.

Los paquetes ensin equivalente tán en `data/unsupported.tsv` col motivu (kernel de Linux, systemd, snap, software propietariu, etc.).

## 3. Detección del discu

El script fai trés preguntes:

1. ¿Qué discos hai? → `sysctl -n kern.disks`
2. ¿Cuánto mide caún? → `diskinfo -v` (o `gpart list` como respaldu)
3. ¿Cuántu espaciu llibre hai onde se instalen los paquetes? → `df -k /usr/local`

Exemplu de salida:

```text
SO: FreeBSD | puntu d'instalación: /usr/local | discu: 465.00 GB | llibre: 312.45 GB (32%)
Discos detectaos:
  ada0: 465.00 GB
```

Si pruebes el script fuera de FreeBSD (por exemplu en Linux), usa `--dry-run`: la detección cai a `df` y el restu del plan funciona igual.

## 4. Verificación de lo que se pue instalar

Pa cada paquete seleicionáu comprueba:

- `pkg info -e nome` → yá instaláu (nun se vuelve a instalar).
- `pkg search -e nome` → esiste nel repositoriu.
- Si nun esiste → anótase na seición «Non disponibles» del informe.
- Dempués `pkg install -n -y` calcula les dependencies y l'espaciu exactu.
- Si l'espaciu supera'l 90% del llibre, descártense los paquetes más grandes y anótensense en «Omitíos por falta d'espaciu».

Esto responde a la pregunta: **¿qué coses se pue instalar nesti discu?**

## 5. El plan enantes d'instalar

```sh
sh freebsd-autoinst.sh --dry-run --profile todo
cat plan-instalacion.txt
```

L'informe inclúi fecha, sistema, perfil, discos, GB llibres, contadores y la llista final de paquetes. Lléelo enantes de dar el pasu siguiente.

## 6. Instalación

```sh
sudo sh freebsd-autoinst.sh --profile minimo        # pregunta confirmación
sudo sh freebsd-autoinst.sh --profile todo -y       # ensin preguntar
sudo sh freebsd-autoinst.sh --keep-going            # sigue anque falle un llote
```

La instalación faise en llotes de 40 paquetes pa nun pasar el llímite d'argumentos del shell. Too se rexistra en `instalacion.log`.

Códigos de salida: `0` correutu/canceláu, `1` error de configuración o permisos, `2` hubo llotes con errores.

## 7. Perfiles y ventayes n'equipos antiguos

| Perfil | Paquetes aprox. | Espaciu aprox. | Pa qué |
|---|---|---|---|
| `minimo` | 82 | 6,9 GB | PC antiguu, discu pequeñu, sirvidor |
| `todo` | 261 | 21,8 GB | reproducir too l'equipu d'orixe |

**Ventayes de FreeBSD en hardware vieyu:**

1. **Binarios yá compilaos:** `pkg` instala paquetes fechos; nun compiles como con Ports nin con `apt` dende fonte.
2. **Menos RAM:** nun hai `systemd`; el sistema base ye pequeñu y predecible. N'equipos de 2–4 GB nótase abondo.
3. **Dependencies fines:** instálase solo lo necesario. Nun hai biblioteques doblaes per cada escritoriu.
4. **ZFS eficiente:** compresión LZ4, snapshots y `trim` ayuden en discos mecánicos vieyos y SSD pequeños.
5. **Sin telemetría nin servicios escondíos:** menos procesos en segundu planu, menos CPU despierta.
6. **Llibertá d'escritoriu:** el script nun depende de XFCE; puedes arrancar en consola o usar GNOME/KDE/Wayland según el to equipu.
7. **Frenu automáticu:** si'l discu yá nun da más, el script dexa d'instalar en llugar de llenalu y dexar el sistema estropiáu.

Conseyu pa un Pentium / Celeron con 2 GB: instala la base de FreeBSD más `xfce` y executa'l perfil `minimo`. Evita `llvm19`, `rust`, `wine-devel` y `qemu` (tan en `desarrollo` y `virtualizacion`).

## 8. L'espeyu bidireccional (GitHub ↔ GitLab)

Dambos repositorios tienen el mesmu conteníu:

- GitHub: `BENDER35/sc_autoinst_freebsd_C20`
- GitLab: `BENDER_5000/sc_autoinst_freebsd_C20`

El workflow `.github/workflows/mirror.yml` unvia a GitLab; `.gitlab-ci.yml` unvia a GitHub. `scripts/mirror.sh` compara los árboles (`HEAD^{tree}`) enantes d'unviar y añade la marca `[skip mirror]` pa que l'otru llau nun vuelva unviar. Asina nun hai bucles infinitos.

Pa comprobalo:

```sh
bash mirroring/verify-mirror.sh main
# ESPEJO OK: el contenido de main coincide en GitHub y GitLab
```

Detalles y secrets en [MIRROR.md](../MIRROR.md).

## 9. Release en ZIP

El ZIP xénérase con:

```sh
scripts/build-release.sh 1.0.0
# dist/sc_autoinst_freebsd_C20-1.0.0.zip
```

y publícase al crear la etiqueta `v1.0.0` (workflow `release.yml`). Descarga directa:

```sh
curl -fLO https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases/latest/download/sc_autoinst_freebsd_C20-1.0.0.zip
unzip sc_autoinst_freebsd_C20-1.0.0.zip
```

## 10. Exercicios propuestos

1. Executa `--dry-run` con `minimo` y con `todo`. Compara l'espaciu envaloráu.
2. Busca la to aplicación favorita en `data/packages.tsv`. ¿Ta traducida?
3. Abre `data/unsupported.tsv` y esplica por qué nun se pue instalar un paquete.
4. Añade una equivalencia nueva a `aliases.tsv` y rexenera'l manifiestu.
5. Comprueba l'espeyu con `verify-mirror.sh`.

## 11. Fuelga d'atajos

| Aición | Orde |
|---|---|
| Ver plan | `sh freebsd-autoinst.sh --dry-run` |
| Llistar perfiles | `sh freebsd-autoinst.sh --list-profiles` |
| Instalar mínimu | `sudo sh freebsd-autoinst.sh --profile minimo` |
| Instalar too | `sudo sh freebsd-autoinst.sh -y` |
| Comprobar espeyu | `bash mirroring/verify-mirror.sh` |
| Rexenerar catálogu | `python3 tools/update_catalog.py` |
