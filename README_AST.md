# sc_autoinst_freebsd_C20

[Español](README.md) · [English](README_EN.md) · [Bable/Asturianu](README_AST.md) · [Guía ES](GUIA_DIDACTICA.md) · [Guía EN](GUIA_DIDACTICA_EN.md) · [Guía AST](GUIA_DIDACTICA_AST.md)

> Documentación en castellán, inglés y bable/asturianu.

## Descripción

Autoinstalador de aplicaciones pa FreeBSD generado a partir del inventario real de esti equipo (Ubuntu 26.04, 4.606 paquetes dpkg, 544 instalados explícitamente, escritorio XFCE). Traduce los paquetes Debian/Ubuntu a paquetes FreeBSD pkg, detecta l’ disco y verifica cuánto se puede instalar antes de tocar nada.

## Ficheros principales

- `freebsd-autoinst.sh`
- `mirroring/verify-mirror.sh`
- `scripts/build-release.sh`
- `scripts/mirror.sh`
- `tools/generate_manifest.py`
- `tools/update_catalog.py`


## Requisitos

- Git y un terminal con Bash (Linux, macOS o WSL).
- Python 3 o PowerShell, según el script.
- Permisos d’execución: `chmod +x *.sh`.

## Instalación

```bash
git clone https://github.com/BENDER35/sc_autoinst_freebsd_C20.git
cd sc_autoinst_freebsd_C20
chmod +x *.sh scripts/*.sh 2>/dev/null || true
```

## Usu

```bash
curl -fLO https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases/latest/download/sc_autoinst_freebsd_C20-1.0.0.zip
unzip sc_autoinst_freebsd_C20-1.0.0.zip
cd sc_autoinst_freebsd_C20-1.0.0
sh freebsd-autoinst.sh --dry-run
sudo sh freebsd-autoinst.sh --profile minimo
sudo sh freebsd-autoinst.sh --profile todo -y
```

Usa siempres `--help` pa ver les opciones reales.

## Espeyu automáticu

Sincronización bidireccional GitHub ↔ GitLab con GitHub Actions y GitLab CI. Los tokens guárden(se) como secretos (`GITLAB_TOKEN` en GitHub, `GH_TOKEN` en GitLab).

- GitHub: `BENDER35/sc_autoinst_freebsd_C20`
- GitLab: `BENDER_5000/sc_autoinst_freebsd_C20`

Pa forzar una sincronización manual, executa `scripts/mirror-to-gitlab.sh` o `scripts/mirror-to-github.sh`.

## Llicencia

Mira el ficheru `LICENSE` del repositoriu.

## Usu en Windows

- **WSL2 (recomendáu):** executar `wsl --install`, abrir Ubuntu y executar los scripts `.sh` como en Linux.
- **PowerShell nativu:** los scripts d’espeyu tienen versión `.ps1` en `scripts/`:

```powershell
$env:GITLAB_TOKEN = "el-to-token-de-gitlab"
.\scripts\mirror-to-gitlab.ps1
$env:GH_TOKEN = "el-to-token-de-github"
.\scripts\mirror-to-github.ps1
```

- Si’l script principal ye solo Bash, executalu dende WSL o Git Bash.


## Usu n'Android

- **Termux (recomendáu):** instala Termux dende F-Droid y executa `pkg update && pkg install git openssh`; dempués clona’l repositoriu con `git clone <url>`.
- **Scripts d’espeyu pa Termux:** tan en `scripts/` col sufixu `.termux.sh`:

```bash
export GITLAB_TOKEN="el-to-token-de-gitlab"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="el-to-token-de-github"
./scripts/mirror-to-github.termux.sh
```

- Los scripts `.sh` orixinales tamién funcionen en Termux. Si una ferramienta rique escritoriu, usa `proot-distro install ubuntu`.
