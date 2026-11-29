#!/usr/bin/env python3
"""Descarga el catalogo oficial de pkg de FreeBSD y regenera data/packages.tsv.

Uso:
  python3 tools/update_catalog.py                  # FreeBSD 14 amd64 latest
  ABI=FreeBSD:15:amd64 python3 tools/update_catalog.py
  python3 tools/update_catalog.py --no-regenerate  # solo descargar
"""
from __future__ import annotations

import os
import subprocess
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
ABI = os.environ.get("ABI", "FreeBSD:14:amd64")
BRANCH = os.environ.get("BRANCH", "latest")
BASE = f"https://pkg.freebsd.org/{ABI}/{BRANCH}/"


def main() -> int:
    regen = "--no-regenerate" not in sys.argv
    pkgfile = os.path.join(DATA, "packagesite.pkg")
    yamlfile = os.path.join(DATA, "packagesite.yaml")
    url = BASE + "packagesite.pkg"
    print(f"Descargando {url} ...")
    urllib.request.urlretrieve(url, pkgfile)
    print(f"Descargado: {os.path.getsize(pkgfile) / 1048576:.1f} MiB")
    # El fichero es un tar comprimido con zstd; bsdtar/tar lo detectan solos.
    subprocess.run(["tar", "-xf", pkgfile, "-C", DATA, "packagesite.yaml"], check=True)
    print(f"Catalogo extraido: {yamlfile} ({os.path.getsize(yamlfile) / 1048576:.1f} MiB)")
    if regen:
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "generate_manifest.py")], check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
