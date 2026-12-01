# Guía didáctica: sc_autoinst_freebsd_C20

[Español](README.md) · [English](README_EN.md) · [Bable/Asturianu](README_AST.md) · [Guía ES](GUIA_DIDACTICA.md) · [Guía EN](GUIA_DIDACTICA_EN.md) · [Guía AST](GUIA_DIDACTICA_AST.md)

## Objetivo

Aprender a usar `freebsd-autoinst.sh` paso a paso, entender qué hace cada opción y saber comprobar el resultado.

## Antes de empezar

Autoinstalador de aplicaciones para FreeBSD generado a partir del inventario real de este equipo (Ubuntu 26.04, 4.606 paquetes dpkg, 544 instalados explícitamente, escritorio XFCE). Traduce los paquetes Debian/Ubuntu a paquetes FreeBSD pkg, detecta el disco y verifica cuánto se puede instalar antes de tocar nada.

## Paso 1. Preparar el entorno

```bash
git clone https://github.com/BENDER35/sc_autoinst_freebsd_C20.git
cd sc_autoinst_freebsd_C20
chmod +x freebsd-autoinst.sh
```

## Paso 2. Probar sin efectos

Ejecuta primero el modo de ayuda o simulación (si existe) y lee la salida:

```bash
./freebsd-autoinst.sh --help
```

## Paso 3. Ejecutar un caso real

```bash
curl -fLO https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases/latest/download/sc_autoinst_freebsd_C20-1.0.0.zip
unzip sc_autoinst_freebsd_C20-1.0.0.zip
cd sc_autoinst_freebsd_C20-1.0.0
sh freebsd-autoinst.sh --dry-run
sudo sh freebsd-autoinst.sh --profile minimo
sudo sh freebsd-autoinst.sh --profile todo -y
```

## Paso 4. Verificar

- Revisa los archivos generados y la salida por terminal.
- Comprueba que no se han modificado archivos inesperados con `git status`.
- Si algo falla, vuelve a ejecutar con `--help` y revisa los requisitos.

## Ejercicios propuestos

1. Ejecuta el script con cada opción principal y anota la diferencia.
2. Cambia un parámetro y explica cómo cambia el resultado.
3. Restaura el estado inicial con `git checkout -- .`.

## Solución de problemas

| Síntoma | Acción |
|---|---|
| `Permission denied` | `chmod +x freebsd-autoinst.sh` |
| Falta un módulo de Python | `python3 -m pip install <módulo>` |
| El espejo no sincroniza | Comprueba los secretos `GITLAB_TOKEN` / `GH_TOKEN` |

## Glosario

- **script**: archivo con instrucciones para automatizar una tarea.
- **espejo**: copia idéntica del repositorio en otra plataforma.
- **dry-run**: simulación que no modifica nada.

Para más contexto: Autoinstalador de aplicaciones para FreeBSD generado a partir del inventario real de este equipo (Ubuntu 26.04, 4.606 paquetes dpkg, 544 instalados explícitamente, escritorio XFCE). Traduce los paquetes Debian/Ubuntu a paquetes FreeBSD pkg, detecta el disco y verifica cuánto se puede instalar antes de tocar nada..

## Apéndice: Windows

1. Instala WSL2 con `wsl --install` y trabaja desde la distro Ubuntu.
2. Para sincronizar espejos desde PowerShell, define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta el `.ps1` correspondiente en `scripts/`.
3. Comprueba el resultado con `git status` y con `git ls-remote` en ambas plataformas.


## Apéndice: Android

1. Instala Termux desde F-Droid (no desde Google Play) y ejecuta `pkg update && pkg install git openssh`.
2. Clona el repositorio y entra en él: `git clone <url> && cd <repo>`.
3. Para sincronizar espejos desde el móvil, define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta `scripts/mirror-to-gitlab.termux.sh` o `scripts/mirror-to-github.termux.sh`.
4. Verifica con `git status`, `git ls-remote` y comprobando que los cambios aparecen en la otra plataforma.


## Apéndice: versión Windows (.NET)

1. Instala el SDK de .NET 10 y abre PowerShell en `dotnet/MirrorNet`.
2. Compila con `dotnet publish -c Release -r win-x64 --self-contained false`.
3. Define `GITLAB_TOKEN` o `GH_TOKEN` y ejecuta `MirrorNet.exe --to=gitlab` o `--to=github`.
4. El programa comprueba cada código de salida de `git` y avisa si falla algo.
