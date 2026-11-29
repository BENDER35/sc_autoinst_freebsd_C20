#!/usr/bin/env python3
"""Genera el manifiesto FreeBSD a partir del inventario dpkg de este equipo.

Fuentes:
  data/inventory_debian_full.txt    inventario completo (dpkg-query)
  data/inventory_debian_manual.txt  paquetes instalados explícitamente (apt-mark showmanual)
  data/aliases.tsv                  equivalencias Debian/Ubuntu -> FreeBSD pkg (editables)
  packagesite.yaml                  catalogo oficial FreeBSD (ver tools/update_catalog.py)

Salidas:
  data/packages.tsv      perfil | debian | freebsd | origin | directo_KiB | total_KiB
  data/unsupported.tsv   debian | motivo
  data/summary.txt       resumen legible
"""
from __future__ import annotations

import fnmatch
import json
import os
import sys
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
CATALOG = os.environ.get("CATALOG_YAML", os.path.join(DATA, "packagesite.yaml"))

# Perfil asignado segun la categoria del puerto FreeBSD.
CATEGORY_PROFILE = {
    "archivers": "base", "shells": "base", "sysutils": "base", "ports-mgmt": "base",
    "misc": "base", "textproc": "base", "devel": "desarrollo", "lang": "desarrollo",
    "java": "desarrollo", "editors": "oficina", "print": "oficina", "deskutils": "oficina",
    "graphics": "graficos", "x11-fonts": "idiomas", "x11-themes": "escritorio",
    "audio": "multimedia", "multimedia": "multimedia", "net": "redes", "mail": "redes",
    "irc": "redes", "www": "redes", "news": "redes", "comms": "redes",
    "games": "juegos", "x11": "escritorio", "x11-wm": "escritorio",
    "x11-clocks": "escritorio", "x11-servers": "escritorio",
    "accessibility": "escritorio", "security": "redes", "databases": "desarrollo",
    "finance": "oficina", "science": "oficina", "math": "oficina",
    "spanish": "idiomas", "asturian": "idiomas", "french": "idiomas",
    "german": "idiomas", "chinese": "idiomas", "japanese": "idiomas",
    "korean": "idiomas", "russian": "idiomas", "ukrainian": "idiomas",
    "vietnamese": "idiomas", "thai": "idiomas", "hungarian": "idiomas",
    "polish": "idiomas", "portuguese": "idiomas", "turkish": "idiomas",
}

# Perfiles explicitos para paquetes cuya categoria no basta.
PROFILE_OVERRIDE = {
    "bash": "base", "fish": "base", "zsh": "base", "htop": "base", "btop": "base",
    "tmux": "base", "screen": "base", "curl": "base", "wget": "base", "git": "base",
    "rsync": "base", "jq": "base", "httrack": "redes", "lynx": "redes", "w3m": "redes",
    "firefox-esr": "redes", "librewolf": "redes", "thunderbird": "redes",
    "libreoffice": "oficina", "es-libreoffice": "idiomas", "ast-libreoffice": "idiomas",
    "abiword": "oficina", "gnumeric": "oficina", "calibre": "oficina",
    "evince": "oficina", "atril": "oficina", "okular": "oficina", "xpdf": "oficina",
    "gimp": "graficos", "inkscape": "graficos", "ffmpeg": "multimedia", "vlc": "multimedia",
    "mpv": "multimedia", "obs-studio": "multimedia", "vlc": "multimedia",
    "es-aspell": "idiomas", "es-hunspell": "idiomas", "es-mythes": "idiomas",
    "es-hyphen": "idiomas", "gnu-unifont": "idiomas", "freefont-ttf": "idiomas",
    "qemu-nox11": "virtualizacion", "virtualbox-ose": "virtualizacion",
    "virt-manager": "virtualizacion", "docker-cli": "virtualizacion",
    "docker-compose": "virtualizacion", "docker-buildx": "virtualizacion",
    "containerd": "virtualizacion",
    "xfce": "escritorio", "gnome": "escritorio", "kde": "escritorio",
    "mate": "escritorio", "cinnamon": "escritorio", "lxde-meta": "escritorio",
    "xorg": "escritorio",
}


def load_aliases() -> dict[str, list[str]]:
    out: dict[str, list[str]] = {}
    path = os.path.join(DATA, "aliases.tsv")
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            cols = [c.strip() for c in line.split("\t")]
            if len(cols) != 2 or not cols[0] or not cols[1]:
                raise SystemExit(f"aliases.tsv:{lineno}: formato incorrecto: {line!r}")
            out[cols[0]] = [p for p in cols[1].split(",") if p]
    return out


def load_reasons() -> dict[str, str]:
    out: dict[str, str] = {}
    path = os.path.join(DATA, "reasons.tsv")
    if not os.path.exists(path):
        return out
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            line = line.split("#", 1)[0].strip()
            if not line:
                continue
            cols = [c.strip() for c in line.split("\t")]
            if len(cols) != 2:
                raise SystemExit(f"reasons.tsv:{lineno}: formato incorrecto: {line!r}")
            out[cols[0]] = cols[1]
    return out


def load_catalog() -> tuple[dict[str, dict], dict[str, dict]]:
    if not os.path.exists(CATALOG):
        raise SystemExit(
            f"No existe {CATALOG}. Ejecuta: python3 tools/update_catalog.py"
        )
    by_name: dict[str, dict] = {}
    with open(CATALOG, encoding="utf-8") as fh:
        for line in fh:
            if not line.strip():
                continue
            rec = json.loads(line)
            by_name[rec["name"]] = rec
    return by_name, {r["origin"]: r for r in by_name.values()}


def closure_kib(name: str, by_name: dict[str, dict], cache: dict[str, int]) -> int:
    """Suma el tamano instalado (flatsize) del paquete y de todas sus dependencias."""
    if name in cache:
        return cache[name]
    rec = by_name.get(name)
    if rec is None:
        return 0
    seen: set[str] = set()

    def walk(n: str) -> int:
        r = by_name.get(n)
        if r is None or n in seen:
            return 0
        seen.add(n)
        total = int(r.get("flatsize") or 0)
        for dep_name, dep in (r.get("deps") or {}).items():
            target = dep.get("name") or dep_name
            if dep.get("origin") and dep["origin"] in by_name:
                target = by_name[dep["origin"]]["name"]
            total += walk(target)
        return total

    cache[name] = walk(name) // 1024
    return cache[name]


def closure_set(names: set[str], by_name: dict[str, dict]) -> set[str]:
    """Union de dependencias de todos los paquetes seleccionados (sin duplicados)."""
    result: set[str] = set()
    stack = list(names)
    while stack:
        name = stack.pop()
        if name in result:
            continue
        rec = by_name.get(name)
        if rec is None:
            result.add(name)  # paquete de base o virtual: no ocupa espacio en pkg
            continue
        result.add(name)
        for dep_name, dep in (rec.get("deps") or {}).items():
            target = dep.get("name") or dep_name
            if dep.get("origin") and dep["origin"] in by_name:
                target = by_name[dep["origin"]]["name"]
            stack.append(target)
    return result


def main() -> int:
    by_name, _origins = load_catalog()
    aliases = load_aliases()
    reasons = load_reasons()
    manual = [
        line.strip()
        for line in open(os.path.join(DATA, "inventory_debian_manual.txt"), encoding="utf-8")
        if line.strip()
    ]

    rows: list[tuple[str, str, str, str, int, int]] = []
    unsupported: list[tuple[str, str]] = []
    cache: dict[str, int] = {}

    for deb in manual:
        targets = aliases.get(deb)
        if targets is None:
            targets = [deb] if deb in by_name else []
        if not targets:
            reason = reasons.get(deb)
            if reason is None:
                reason = next(
                    (v for k, v in reasons.items() if "*" in k and fnmatch.fnmatch(deb, k)),
                    "sin equivalente en FreeBSD pkg",
                )
            unsupported.append((deb, reason))
            continue
        for pkg in targets:
            rec = by_name.get(pkg)
            if rec is None:
                unsupported.append((deb, f"equivalente declarado '{pkg}' no existe en el catalogo"))
                continue
            origin = rec.get("origin", "")
            categories = rec.get("categories") or [origin.split("/")[0] if "/" in origin else "misc"]
            profile = PROFILE_OVERRIDE.get(pkg)
            if profile is None:
                profile = next(
                    (CATEGORY_PROFILE.get(c) for c in categories if c in CATEGORY_PROFILE),
                    "base",
                )
            direct = int(rec.get("flatsize") or 0) // 1024
            rows.append((profile, deb, pkg, origin, direct, closure_kib(pkg, by_name, cache)))

    # Un mismo puerto FreeBSD puede ser objetivo de varios paquetes Debian: deduplicar.
    seen: set[tuple[str, str]] = set()
    unique: list[tuple[str, str, str, str, int, int]] = []
    for row in rows:
        key = (row[1], row[2])
        if key in seen:
            continue
        seen.add(key)
        unique.append(row)
    unique.sort(key=lambda r: (r[0], r[2], r[1]))

    # Columna extra: espacio que aporta cada fila si se instala en este orden,
    # descontando dependencias ya contadas por filas anteriores.
    incremental: dict[str, int] = {}
    union: set[str] = set()
    for row in unique:
        pkg = row[2]
        if pkg in incremental:
            continue
        needed = closure_set({pkg}, by_name) - union
        incremental[pkg] = sum(
            int(by_name[n].get("flatsize") or 0) for n in needed if n in by_name
        ) // 1024
        union |= needed

    with open(os.path.join(DATA, "packages.tsv"), "w", encoding="utf-8") as fh:
        fh.write("# perfil\tdebian\tfreebsd\torigin\tdirecto_KiB\ttotal_KiB\tincremental_KiB\n")
        for r in unique:
            fh.write("\t".join(str(x) for x in r) + "\t" + str(incremental[r[2]]) + "\n")

    with open(os.path.join(DATA, "unsupported.tsv"), "w", encoding="utf-8") as fh:
        fh.write("# debian\tmotivo\n")
        for r in sorted(unsupported):
            fh.write("\t".join(r) + "\n")

    profiles = Counter(r[0] for r in unique)
    total_mib = sum(incremental.values()) / 1024
    with open(os.path.join(DATA, "summary.txt"), "w", encoding="utf-8") as fh:
        fh.write("Manifiesto generado desde inventario dpkg -> FreeBSD pkg\n")
        fh.write(f"Paquetes Debian inventariados: {len(manual)}\n")
        fh.write(f"Paquetes FreeBSD traducidos:   {len({r[2] for r in unique})}\n")
        fh.write(f"Sin equivalente:               {len(unsupported)}\n")
        fh.write(f"Espacio estimado (sin solapar dependencias): {total_mib:.0f} MiB\n\n")
        fh.write("Por perfil (filas de manifiesto):\n")
        for p, n in sorted(profiles.items()):
            fh.write(f"  {p:<16} {n:>4}\n")

    print(open(os.path.join(DATA, "summary.txt"), encoding="utf-8").read())
    return 0


if __name__ == "__main__":
    sys.exit(main())
