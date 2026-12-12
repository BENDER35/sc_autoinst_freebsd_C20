# Mirror Status
- GitHub: https://github.com/BENDER35/sc_autoinst_freebsd_C20
- GitLab: https://gitlab.com/BENDER_5000/sc_autoinst_freebsd_C20

This project is mirrored between GitHub and GitLab for backup and accessibility.


Autoinstalador de aplicaciones para **FreeBSD** generado a partir del inventario real de este equipo (Ubuntu 26.04, 4.606 paquetes dpkg, 544 instalados explícitamente, escritorio XFCE). Traduce los paquetes Debian/Ubuntu a paquetes FreeBSD `pkg`, detecta el disco y verifica cuánto se puede instalar antes de tocar nada.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![GitHub](https://img.shields.io/badge/GitHub-BENDER35-181717?logo=github)](https://github.com/BENDER35/sc_autoinst_freebsd_C20)
[![GitLab mirror](https://img.shields.io/badge/GitLab-BENDER_5000-FC6D26?logo=gitlab)](https://gitlab.com/BENDER_5000/sc_autoinst_freebsd_C20)

> **Aviso:** ejecuta primero `--dry-run`. El perfil `todo` instala más de 260 paquetes (incluye compiladores, virtualización y entornos de escritorio) y puede ocupar ~21 GB con dependencias. En equipos antiguos usa `--profile minimo`. Algunas aplicaciones propietarias de Windows/Linux no tienen paquete FreeBSD y se listan en `data/unsupported.tsv` con el motivo.

## Espejos

- GitHub (principal): https://github.com/BENDER35/sc_autoinst_freebsd_C20
- GitLab (mirror bidireccional): https://gitlab.com/BENDER_5000/sc_autoinst_freebsd_C20

## Qué hace

1. **Inventario:** importa los 544 paquetes marcados como manuales y el inventario completo de 4.606 paquetes (`data/inventory_debian_*.txt`).
2. **Traducción:** aplica `data/aliases.tsv` y el catálogo oficial `FreeBSD:14:amd64/latest` para obtener 261 paquetes FreeBSD reales con tamaño y dependencias verificados.
3. **Detección de disco:** consulta `kern.disks`, `diskinfo`/`gpart` y `df -k /usr/local`; muestra GB totales y libres.
4. **Verificación:** comprueba con `pkg search -e` qué paquetes existen en el repositorio, cuáles ya están instalados y cuáles no caben en el disco.
5. **Plan:** escribe `plan-instalacion.txt` con todas las decisiones antes de instalar.
6. **Instalación:** instala por lotes con `pkg install -y`, con posibilidad de continuar si un lote falla (`--keep-going`).
7. **Independiente del escritorio:** no lee `XDG_CURRENT_DESKTOP`, `DESKTOP_SESSION` ni nada similar; funciona en consola, XFCE, GNOME, KDE o Wayland.

## Uso rápido

```sh
# 1) Descargar (release) y descomprimir
curl -fLO https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases/latest/download/sc_autoinst_freebsd_C20-1.0.0.zip
unzip sc_autoinst_freebsd_C20-1.0.0.zip
cd sc_autoinst_freebsd_C20-1.0.0

# 2) Ver el plan sin instalar nada (recomendado siempre)
sh freebsd-autoinst.sh --dry-run

# 3) Instalar solo lo esencial (equipos antiguos / discos pequeños)
sudo sh freebsd-autoinst.sh --profile minimo

# 4) Instalar todo lo que quepa
sudo sh freebsd-autoinst.sh --profile todo -y
```

En FreeBSD también puedes clonar directamente:

```sh
git clone https://github.com/BENDER35/sc_autoinst_freebsd_C20.git
cd sc_autoinst_freebsd_C20
sh freebsd-autoinst.sh --dry-run
```

## Opciones

| Opción | Descripción |
|---|---|
| `-n`, `--dry-run` | Genera el plan y verifica disco/paquetes sin instalar. |
| `-y`, `--yes` | Omite la confirmación interactiva. |
| `--profile PERFIL` | `todo`, `minimo` o lista: `base,oficina,redes,...`. |
| `--list-profiles` | Muestra los perfiles disponibles. |
| `--manifest RUTA` | Usa otro manifiesto TSV. |
| `--report RUTA` | Cambia `plan-instalacion.txt`. |
| `--log RUTA` | Cambia `instalacion.log`. |
| `--keep-going` | Continúa aunque falle un lote de instalación. |
| `-V`, `--version` | Muestra la versión. |

## Estructura

| Ruta | Contenido |
|---|---|
| `freebsd-autoinst.sh` | Script principal (POSIX `sh`, sin bash). |
| `data/packages.tsv` | Manifiesto traducido y verificado (7 columnas). |
| `data/inventory_debian_full.txt` | Inventario completo de dpkg. |
| `data/inventory_debian_manual.txt` | Paquetes instalados explícitamente. |
| `data/aliases.tsv` | Equivalencias Debian → FreeBSD (editables). |
| `data/unsupported.tsv` | Paquetes sin equivalente y motivo. |
| `tools/generate_manifest.py` | Regenera el manifiesto desde el catálogo oficial. |
| `tools/update_catalog.py` | Descarga `packagesite.pkg` y regenera todo. |
| `scripts/mirror.sh` | Sincronización GitHub ↔ GitLab con anti-bucles. |
| `mirroring/verify-mirror.sh` | Comprueba que ambos espejos tienen el mismo árbol. |
| `docs/` | Guías didácticas ES / EN / AST. |

## Ventajas en equipos antiguos

- FreeBSD `pkg` usa paquetes binarios precompilados: **no hay que compilar** como en Ports.
- El perfil `minimo` evita escritorio, compiladores y virtualización (~6,9 GB frente a ~21 GB del perfil `todo`).
- `pkg` tiene dependencias muy fines: se instala solo lo necesario, sin arrastrar systemd ni bibliotecas duplicadas.
- ZFS con compresión LZ4 y `trim` permite exprimir discos mecánicos antiguos y SSD pequeños.
- sin `systemd`, sin telemetría y con menos procesos en segundo plano: menos RAM y CPU en equipos de 2–4 GB.
- La verificación previa evita llenar el disco: el script descarta los paquetes más grandes si no caben.

Detalle completo en las guías: [Español](docs/GUIA_ES.md) · [English](docs/GUIDE_EN.md) · [Bable](docs/GUIA_AST.md).

## Mirror y release

Ver [MIRROR.md](MIRROR.md) para secrets, disparadores y verificación.
Los ZIP se publican en [Releases](https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases); se construyen con `scripts/build-release.sh`.

## Licencia

MIT. Los nombres y tamaños de paquetes proceden del catálogo público de FreeBSD; cada aplicación mantiene su propia licencia.

## Uso en Windows

- **WSL2 (recomendado):** `wsl --install`, después abre Ubuntu y ejecuta los scripts `.sh` como en Linux.
- **PowerShell nativo:** los scripts de espejo tienen versión `.ps1` en `scripts/`:

```powershell
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\scripts\mirror-to-gitlab.ps1
$env:GH_TOKEN = "tu-token-de-github"
.\scripts\mirror-to-github.ps1
```

- Si el script principal solo existe en Bash, ejecútalo desde WSL o Git Bash.


## Uso en Android

- **Termux (recomendado):** instala Termux desde F-Droid y ejecuta `pkg update && pkg install git openssh`; después clona el repositorio con `git clone <url>`.
- **Scripts de espejo para Termux:** están en `scripts/` con el sufijo `.termux.sh`:

```bash
export GITLAB_TOKEN="tu-token-de-gitlab"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="tu-token-de-github"
./scripts/mirror-to-github.termux.sh
```

- Los scripts `.sh` originales también funcionan en Termux. Si alguna herramienta requiere escritorio, usa `proot-distro install ubuntu`.


## Versión Windows (.NET)

El espejo también está implementado en C#/.NET 10 en `dotnet/MirrorNet`:

```powershell
cd dotnet\MirrorNet
dotnet publish -c Release -r win-x64 --self-contained false
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=gitlab
$env:GH_TOKEN = "tu-token-de-github"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=github
```

Los repositorios de destino ya vienen configurados en `mirror.json`; también puedes indicarlos con `--repo=owner/name.git`.

<!-- PLATAFORMAS:INICIO -->
## Plataformas: Windows · Android (APK) · Termux y espejo GitHub <-> GitLab

| Plataforma | Versión en este repo | Uso |
|---|---|---|
| Linux | Programa principal del repo (`freebsd-autoinst.sh`) | Ejecuta el programa como indica el README principal |
| Windows | `windows/sc-autoinst-freebsd-c20.cmd` / `windows/sc-autoinst-freebsd-c20.ps1` | `powershell -ExecutionPolicy Bypass -File windows\sc-autoinst-freebsd-c20.ps1 --list` · `windows\sc-autoinst-freebsd-c20.cmd` |
| Android (APK) | `android/sc-autoinst-freebsd-c20.apk` (WebView + puente a Termux) | Instala el APK y pulsa «Ejecutar en Termux» (requiere Termux de F-Droid) |
| Termux | `termux/sc-autoinst-freebsd-c20.sh` | `bash termux/sc-autoinst-freebsd-c20.sh --install` · `bash termux/sc-autoinst-freebsd-c20.sh --list` · `bash termux/sc-autoinst-freebsd-c20.sh --run 1` |

- **Espejo bidireccional automático:** GitHub: https://github.com/BENDER35/sc_autoinst_freebsd_C20 · GitLab: https://gitlab.com/BENDER_5000/sc_autoinst_freebsd_C20
- GitLab → GitHub: *push mirror* nativo de GitLab (Settings → Repository → Mirroring) + respaldo `mirror-pull-gitlab.yml`.
- GitHub → GitLab: workflow `mirror-to-gitlab.yml` + `scripts/mirror.sh --to gitlab` (sin `--force`; si diverge, avisa).
- Verificar sin escribir: `bash scripts/mirror.sh --to gitlab --verify` y `bash scripts/mirror.sh --to github --verify`.
- Detalle completo y comandos de compilación: [`PLATAFORMAS.md`](PLATAFORMAS.md).
<!-- PLATAFORMAS:FIN -->
