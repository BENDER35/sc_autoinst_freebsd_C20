# Didactic guide — automatic installation on FreeBSD

This guide explains **what** `freebsd-autoinst.sh` does, why, and how to check every step. It is written for someone coming from Ubuntu who wants to reproduce their software on FreeBSD, regardless of the desktop environment in use.

## 0. Before you start

You need:

- A FreeBSD 14 machine (amd64) with internet access.
- `root` access to install (or `sudo`).
- At least 2 GB free for the `minimo` profile; about 21 GB for `todo`.
- The release ZIP or a `git clone`.

Check the system:

```sh
uname -s                # should print FreeBSD
df -h /usr/local        # available space
```

> **Safety:** always run `--dry-run` first. It installs nothing and writes `plan-instalacion.txt`.

## 1. The inventory: where the list comes from

The source machine has 4,606 installed dpkg packages, 544 of them explicitly installed by the user (`apt-mark showmanual`). Both lists are stored:

```sh
head data/inventory_debian_manual.txt
wc -l data/inventory_debian_full.txt
```

Why only the manual ones? The rest are dependencies: `pkg` resolves them automatically on FreeBSD. Translating all of them would duplicate work and may install libraries already present in the FreeBSD base system.

## 2. Translation: Debian → FreeBSD

`data/aliases.tsv` holds equivalences verified against the official `FreeBSD:14:amd64/latest` catalog:

| Ubuntu | FreeBSD | Note |
|---|---|---|
| `7zip` | `7-zip` | same program, different name |
| `golang-go` | `go` | official toolchain |
| `google-chrome-stable` | `firefox-esr` | Chrome is not in pkg; free alternative |
| `language-pack-ast` | `ast-libreoffice` | Asturian translation exists! |
| `qemu-system-*` | `qemu-nox11` | single headless build |
| `winehq-devel` | `wine-devel` | official equivalent |

To refresh the table for a new FreeBSD release:

```sh
python3 tools/update_catalog.py     # downloads packagesite.pkg and regenerates packages.tsv
cat data/summary.txt
```

The resulting manifest has 7 columns:

```text
profile <TAB> debian <TAB> freebsd <TAB> origin <TAB> direct_KiB <TAB> total_KiB <TAB> incremental_KiB
```

`incremental_KiB` is the **real** space a package adds to the set after subtracting already-counted dependencies. That is why the report does not count `llvm`, `gtk3` or `python` twice.

Packages with no equivalent are listed in `data/unsupported.tsv` together with the reason (Linux kernel, systemd, snap, proprietary software, etc.).

## 3. Disk detection

The script asks three questions:

1. Which disks exist? → `sysctl -n kern.disks`
2. How big is each one? → `diskinfo -v` (or `gpart list` as fallback)
3. How much free space is there where packages land? → `df -k /usr/local`

Example output:

```text
OS: FreeBSD | install point: /usr/local | disk: 465.00 GB | free: 312.45 GB (32%)
Disks detected:
  ada0: 465.00 GB
```

If you test the script outside FreeBSD (e.g. on Linux), use `--dry-run`: detection falls back to `df` and the rest of the plan still works.

## 4. Verifying what can actually be installed

For every selected package the script checks:

- `pkg info -e name` → already installed (skipped).
- `pkg search -e name` → exists in the repository.
- If missing → recorded under "Not available" in the report.
- Then `pkg install -n -y` computes dependencies and the exact size.
- If the size exceeds 90% of the free space, the largest packages are dropped and listed under "Skipped due to space".

That answers the question: **what can be installed on this disk?**

## 5. The plan before installing

```sh
sh freebsd-autoinst.sh --dry-run --profile todo
cat plan-instalacion.txt
```

The report contains date, OS, profile, disks, free GB, counters and the final package list. Read it before moving on.

## 6. Installation

```sh
sudo sh freebsd-autoinst.sh --profile minimo        # asks for confirmation
sudo sh freebsd-autoinst.sh --profile todo -y       # no prompt
sudo sh freebsd-autoinst.sh --keep-going            # continue even if a batch fails
```

Installation runs in batches of 40 packages to avoid the shell argument limit. Everything is logged to `instalacion.log`.

Exit codes: `0` success/cancelled, `1` configuration or permission error, `2` some batches failed.

## 7. Profiles and advantages on old hardware

| Profile | Packages approx. | Space approx. | Use case |
|---|---|---|---|
| `minimo` | 82 | 6.9 GB | old PC, small disk, server |
| `todo` | 261 | 21.8 GB | full reproduction of the source machine |

**Why FreeBSD helps on aging hardware:**

1. **Prebuilt binaries:** `pkg` installs ready-made packages; no compiling like with Ports or source builds.
2. **Lower RAM use:** no `systemd`; the base system is small and predictable, noticeable on 2–4 GB machines.
3. **Fine-grained dependencies:** only what is needed is installed, with no duplicate libraries per desktop.
4. **Efficient ZFS:** LZ4 compression, snapshots and `trim` help old spinning disks and small SSDs.
5. **No telemetry or hidden services:** fewer background processes, less CPU wake-up.
6. **Desktop freedom:** the script does not depend on XFCE; boot to console or use GNOME/KDE/Wayland as your machine allows.
7. **Automatic brake:** if the disk fills up, the script stops installing instead of leaving a broken system.

Tip for a Pentium/Celeron with 2 GB: install the FreeBSD base plus `xfce` and run the `minimo` profile. Avoid `llvm19`, `rust`, `wine-devel` and `qemu` (they live in `desarrollo` and `virtualizacion`).

## 8. Bidirectional mirror (GitHub ↔ GitLab)

Both repositories hold the same content:

- GitHub: `BENDER35/sc_autoinst_freebsd_C20`
- GitLab: `BENDER_5000/sc_autoinst_freebsd_C20`

`.github/workflows/mirror.yml` pushes to GitLab; `.gitlab-ci.yml` pushes to GitHub. `scripts/mirror.sh` compares trees (`HEAD^{tree}`) before pushing and adds the `[skip mirror]` marker so the other side does not push back, avoiding infinite loops.

To verify:

```sh
bash mirroring/verify-mirror.sh main
# ESPEJO OK: el contenido de main coincide en GitHub y GitLab
```

Secrets and details in [MIRROR.md](../MIRROR.md).

## 9. ZIP release

The ZIP is built with:

```sh
scripts/build-release.sh 1.0.0
# dist/sc_autoinst_freebsd_C20-1.0.0.zip
```

and published when the `v1.0.0` tag is pushed (`release.yml` workflow). Direct download:

```sh
curl -fLO https://github.com/BENDER35/sc_autoinst_freebsd_C20/releases/latest/download/sc_autoinst_freebsd_C20-1.0.0.zip
unzip sc_autoinst_freebsd_C20-1.0.0.zip
```

## 10. Suggested exercises

1. Run `--dry-run` with `minimo` and with `todo`; compare the estimated space.
2. Find your favourite app in `data/packages.tsv`. Is it translated?
3. Open `data/unsupported.tsv` and explain why one package cannot be installed.
4. Add a new alias to `aliases.tsv` and regenerate the manifest.
5. Verify the mirror with `verify-mirror.sh`.

## 11. Cheat sheet

| Action | Command |
|---|---|
| View plan | `sh freebsd-autoinst.sh --dry-run` |
| List profiles | `sh freebsd-autoinst.sh --list-profiles` |
| Install minimum | `sudo sh freebsd-autoinst.sh --profile minimo` |
| Install everything | `sudo sh freebsd-autoinst.sh -y` |
| Verify mirror | `bash mirroring/verify-mirror.sh` |
| Refresh catalog | `python3 tools/update_catalog.py` |
