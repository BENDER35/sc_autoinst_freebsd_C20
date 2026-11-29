#!/bin/sh
# freebsd-autoinst.sh — reinstala en FreeBSD las aplicaciones inventariadas en
# este equipo (Ubuntu/XFCE), traducidas a paquetes FreeBSD pkg.
#
# Disenado para /bin/sh de FreeBSD: no depende de bash ni del entorno de
# escritorio (XFCE, GNOME, KDE, Wayland, servidor sin GUI, etc.).
#
# Uso rapido:
#   sh freebsd-autoinst.sh --dry-run            # solo plan + verificacion
#   sudo sh freebsd-autoinst.sh --profile minimo
#   sudo sh freebsd-autoinst.sh                 # todos los paquetes disponibles
#
set -eu

VERSION="1.0.0"
SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
MANIFEST="${MANIFEST:-$SCRIPT_DIR/data/packages.tsv}"
REPORT="${REPORT:-$SCRIPT_DIR/plan-instalacion.txt}"
LOG="${LOG:-$SCRIPT_DIR/instalacion.log}"
PROFILE="todo"
DRY_RUN=0
ASSUME_YES=0
KEEP_GOING=0
TMPDIR_BASE="${TMPDIR:-/tmp}"
WORK=""

PROFILES="base desarrollo escritorio graficos idiomas juegos multimedia oficina redes virtualizacion"

log() {
    printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" | tee -a "$LOG" 2>/dev/null || \
    printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2"
}

die() { log "ERROR" "$1"; exit 1; }

cleanup() { [ -n "$WORK" ] && rm -rf "$WORK"; }
trap cleanup EXIT HUP INT TERM

usage() {
    cat <<EOF
freebsd-autoinst.sh v$VERSION — autoinstalador FreeBSD desde inventario dpkg

Opciones:
  -h, --help               Muestra esta ayuda.
  -n, --dry-run            No instala: genera el plan y verifica disco/paquetes.
  -y, --yes                No pide confirmacion (para automatizacion).
      --profile PERFIL     Perfil o lista separada por comas (por defecto: todo).
      --list-profiles      Lista los perfiles disponibles y sale.
      --manifest RUTA      Manifiesto TSV alternativo.
      --report RUTA        Fichero de informe (por defecto: plan-instalacion.txt).
      --log RUTA           Fichero de log (por defecto: instalacion.log).
      --keep-going         Continua aunque algun paquete falle al instalar.
  -V, --version            Muestra la version.

Perfiles: todo, minimo, $PROFILES
  minimo = base (ideal para equipos antiguos o discos pequenos).
  todo   = todos los perfiles anteriores.

Ejemplos:
  sh freebsd-autoinst.sh --dry-run
  sudo sh freebsd-autoinst.sh --profile "base,oficina,redes" -y
  sudo sh freebsd-autoinst.sh --profile minimo --keep-going

Nota: el script nunca consulta variables de entorno de escritorio
(XDG_CURRENT_DESKTOP, DESKTOP_SESSION...); funciona igual en consola, X11 o Wayland.
EOF
}

list_profiles() {
    printf 'Perfiles disponibles:\n  todo      Todos los paquetes traducidos\n  minimo    Solo base (recomendado en equipos antiguos)\n'
    for p in $PROFILES; do printf '  %-12s\n' "$p"; done
}

while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        -V|--version) printf 'freebsd-autoinst.sh %s\n' "$VERSION"; exit 0 ;;
        -n|--dry-run) DRY_RUN=1; shift ;;
        -y|--yes) ASSUME_YES=1; shift ;;
        --keep-going) KEEP_GOING=1; shift ;;
        --list-profiles) list_profiles; exit 0 ;;
        --profile) [ $# -ge 2 ] || die "--profile necesita un valor"; PROFILE=$2; shift 2 ;;
        --profile=*) PROFILE=${1#--profile=}; shift ;;
        --manifest) [ $# -ge 2 ] || die "--manifest necesita una ruta"; MANIFEST=$2; shift 2 ;;
        --report) [ $# -ge 2 ] || die "--report necesita una ruta"; REPORT=$2; shift 2 ;;
        --log) [ $# -ge 2 ] || die "--log necesita una ruta"; LOG=$2; shift 2 ;;
        *) die "Opcion desconocida: $1 (usa --help)" ;;
    esac
done

[ -f "$MANIFEST" ] || die "No se encuentra el manifiesto: $MANIFEST"
WORK=$(mktemp -d "$TMPDIR_BASE/freebsd-autoinst.XXXXXX") || die "No se pudo crear temporal"

# ---------------------------------------------------------------------------
# 1. Deteccion de disco y espacio disponible
# ---------------------------------------------------------------------------
OS_NAME=$(uname -s 2>/dev/null || printf 'desconocido')

gb_from_kib() { awk -v k="$1" 'BEGIN { printf "%.2f", k / 1048576 }'; }
gb_from_bytes() { awk -v b="$1" 'BEGIN { printf "%.2f", b / 1073741824 }'; }

DISK_LINES=""
TARGET="/usr/local"
[ -d /usr/local ] || TARGET="/"

if [ "$OS_NAME" = "FreeBSD" ]; then
    DISKS=$(sysctl -n kern.disks 2>/dev/null || printf '')
    for d in $DISKS; do
        size=$(diskinfo -v "$d" 2>/dev/null | awk -F'[:(]' '/mediasize in bytes/ {gsub(/[ \t]/,"",$2); print $2; exit}')
        if [ -z "$size" ]; then
            size=$(gpart list "$d" 2>/dev/null | awk '/mediasize:/ {print $2; exit}')
        fi
        if [ -n "$size" ]; then
            DISK_LINES="$DISK_LINES  $d: $(gb_from_bytes "$size") GB\n"
        fi
    done
else
    # Solo para pruebas en/Linux: permite validar el modo --dry-run fuera de FreeBSD.
    DISK_LINES=$(df -k "$TARGET" 2>/dev/null | awk 'NR==2 {print "  " $1 ": " $2/1048576 " GB (modo no-FreeBSD)"}')
fi
[ -n "$DISK_LINES" ] || DISK_LINES="  (no se pudo consultar el tamano fisico; usando solo df)"

DF_OUT=$(df -k "$TARGET" 2>/dev/null || df -k / 2>/dev/null || printf 'unknown 0 0 0 0 /')
CAPACITY=$(printf '%s\n' "$DF_OUT" | awk 'NR==2 {print $5; exit}')
TOTAL_KIB=$(printf '%s\n' "$DF_OUT" | awk 'NR==2 {print $2+0; exit}')
FREE_KIB=$(printf '%s\n' "$DF_OUT" | awk 'NR==2 {print $4+0; exit}')
FREE_GB=$(gb_from_kib "$FREE_KIB")
TOTAL_GB=$(gb_from_kib "$TOTAL_KIB")

log "INFO" "SO: $OS_NAME | punto de instalacion: $TARGET | disco: $TOTAL_GB GB | libre: $FREE_GB GB ($CAPACITY)"

# ---------------------------------------------------------------------------
# 2. Seleccion de perfiles y lectura del manifiesto
# ---------------------------------------------------------------------------
case ",$PROFILE," in
    *,todo,*) SELECTED=" $PROFILES " ;;
    *,minimo,*) SELECTED=" base " ;;
    *) SELECTED=" $PROFILE " ;;
esac
SELECTED=$(printf '%s' "$SELECTED" | tr ',' ' ')

#-columnas: perfil | debian | freebsd | origin | directo_KiB | total_KiB | incremental_KiB
awk -F'\t' -v sel="$SELECTED" '
    /^#/ || NF < 7 { next }
    {
        p = " " $1 " "
        n = index(sel, p)
        if (n > 0) print $3 "\t" $6 "\t" $7
    }
' "$MANIFEST" | sort -u -k1,1 > "$WORK/seleccion.tsv" || die "Error leyendo el manifiesto"

COUNT=$(awk 'END {print NR+0}' "$WORK/seleccion.tsv")
[ "$COUNT" -gt 0 ] || die "El perfil '$PROFILE' no selecciono paquetes. Usa --list-profiles."

# ---------------------------------------------------------------------------
# 3. Verificacion de disponibilidad en el repositorio pkg
# ---------------------------------------------------------------------------
HAS_PKG=0
if command -v pkg >/dev/null 2>&1; then
    HAS_PKG=1
    if ! pkg -N >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 0 ]; then
            log "INFO" "pkg no esta inicializado; ejecutando pkg bootstrap -y"
            pkg bootstrap -y >/dev/null 2>&1 || die "No se pudo inicializar pkg"
        else
            log "AVISO" "pkg no esta inicializado (en --dry-run no se arranca)"
            HAS_PKG=0
        fi
    fi
else
    log "AVISO" "pkg no disponible: la verificacion se hara solo con el manifiesto"
fi

: > "$WORK/instalables.txt"
: > "$WORK/no_disponibles.txt"
: > "$WORK/ya_instalados.txt"

while IFS="$(printf '\t')" read -r pkg_name pkg_total pkg_inc; do
    [ -n "$pkg_name" ] || continue
    if [ "$HAS_PKG" -eq 1 ]; then
        if pkg info -q -e "$pkg_name" >/dev/null 2>&1; then
            printf '%s\t%s\t%s\n' "$pkg_name" "$pkg_total" "$pkg_inc" >> "$WORK/ya_instalados.txt"
            continue
        fi
        if ! pkg search -q -e "$pkg_name" >/dev/null 2>&1; then
            printf '%s\t%s\t%s\n' "$pkg_name" "$pkg_total" "$pkg_inc" >> "$WORK/no_disponibles.txt"
            continue
        fi
    fi
    printf '%s\t%s\t%s\n' "$pkg_name" "$pkg_total" "$pkg_inc" >> "$WORK/instalables.txt"
done < "$WORK/seleccion.tsv"

N_INST=$(awk 'END {print NR+0}' "$WORK/instalables.txt")
N_NO=$(awk 'END {print NR+0}' "$WORK/no_disponibles.txt")
N_YA=$(awk 'END {print NR+0}' "$WORK/ya_instalados.txt")

# ---------------------------------------------------------------------------
# 4. Estimacion de espacio y ajuste al disco disponible
# ---------------------------------------------------------------------------
MANIFEST_KIB=$(awk -F'\t' '{s+=$3} END {printf "%.0f", s+0}' "$WORK/instalables.txt")
REQUIRED_KIB=$MANIFEST_KIB
PKG_PLAN="$WORK/paquetes.a.instalar"

awk -F'\t' '{print $1}' "$WORK/instalables.txt" | sort -u > "$PKG_PLAN"

if [ "$HAS_PKG" -eq 1 ] && [ "$N_INST" -gt 0 ]; then
    # pkg install -n calcula con exactitud las dependencias y el espacio.
    # Se ejecuta por lotes para no superar el limite de argumentos.
    : > "$WORK/dryrun.txt"
    split -l 80 "$PKG_PLAN" "$WORK/lote-" 2>/dev/null || cp "$PKG_PLAN" "$WORK/lote-aa"
    for lote in "$WORK"/lote-*; do
        [ -f "$lote" ] || continue
        # shellcheck disable=SC2046
        pkg install -n -y $(cat "$lote") >> "$WORK/dryrun.txt" 2>&1 || true
    done
    DECLARED_KIB=$(awk '
        /additional space|of free space|requiere|necesita/ {
            for (i=1; i<=NF; i++) {
                v=$i
                if (v ~ /^[0-9]+([.][0-9]+)?$/) {
                    val=v+0; unit=$(i+1)
                    if (unit ~ /^GB/i || unit ~ /^GiB/i) { val*=1048576; printf "%.0f\n", val; exit }
                    if (unit ~ /^MB/i || unit ~ /^MiB/i) { val*=1024; printf "%.0f\n", val; exit }
                    if (unit ~ /^KB/i || unit ~ /^KiB/i) { printf "%.0f\n", val; exit }
                    printf "%.0f\n", val; exit
                }
            }
        }
    ' "$WORK/dryrun.txt" | tail -1)
    if [ -n "$DECLARED_KIB" ] && [ "$DECLARED_KIB" -gt 0 ]; then
        REQUIRED_KIB=$DECLARED_KIB
    fi
fi

# Si no cabe, se descartan los paquetes mas grandes hasta que quepan.
: > "$WORK/omitidos_por_espacio.txt"
if [ "$FREE_KIB" -gt 0 ] && [ "$REQUIRED_KIB" -gt "$FREE_KIB" ]; then
    log "AVISO" "Espacio insuficiente: se necesitan $REQUIRED_KIB KiB y hay $FREE_KIB KiB libres"
    # Margen de seguridad del 10% para metadata del sistema.
    LIMITE=$((FREE_KIB * 90 / 100))
    while [ "$REQUIRED_KIB" -gt "$LIMITE" ]; do
        BIGGEST=$(sort -t "$(printf '\t')" -k2,2nr "$WORK/instalables.txt" | head -1 | cut -f1)
        [ -n "$BIGGEST" ] || break
        BIGGEST_ROW=$(sort -t "$(printf '\t')" -k2,2nr "$WORK/instalables.txt" | head -1)
        SIZE=$(printf '%s\n' "$BIGGEST_ROW" | cut -f2)
        SIZE_INC=$(printf '%s\n' "$BIGGEST_ROW" | cut -f3)
        grep -v "^$BIGGEST	" "$WORK/instalables.txt" > "$WORK/tmp.txt" || true
        mv "$WORK/tmp.txt" "$WORK/instalables.txt"
        printf '%s\t%s\n' "$BIGGEST" "$SIZE" >> "$WORK/omitidos_por_espacio.txt"
        REQUIRED_KIB=$((REQUIRED_KIB - SIZE_INC))
        N_INST=$((N_INST - 1))
    done
    awk -F'\t' '{print $1}' "$WORK/instalables.txt" | sort -u > "$PKG_PLAN"
fi

# ---------------------------------------------------------------------------
# 5. Informe y confirmacion
# ---------------------------------------------------------------------------
{
    printf '========================================================\n'
    printf ' PLAN DE INSTALACION — freebsd-autoinst.sh v%s\n' "$VERSION"
    printf '========================================================\n'
    printf 'Fecha            : %s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
    printf 'Sistema          : %s\n' "$OS_NAME"
    printf 'Perfil           : %s\n' "$PROFILE"
    printf 'Manifiesto       : %s\n' "$MANIFEST"
    printf 'Punto /usr/local : %s (%s GB totales, %s GB libres, uso %s)\n' "$TARGET" "$TOTAL_GB" "$FREE_GB" "$CAPACITY"
    printf 'Discos detectados:\n'
    printf '%b' "$DISK_LINES"
    printf '\nPaquetes del manifiesto : %s\n' "$COUNT"
    printf 'Ya instalados           : %s\n' "$N_YA"
    printf 'Instalables             : %s\n' "$N_INST"
    printf 'No disponibles en repo  : %s\n' "$N_NO"
    printf 'Omitidos por espacio    : %s\n' "$(awk 'END {print NR+0}' "$WORK/omitidos_por_espacio.txt")"
    printf 'Espacio estimado        : %s MiB\n\n' "$((REQUIRED_KIB / 1024))"
    printf '%s\n' '--- No disponibles (nombre FreeBSD, KiB estimados) ---'
    cat "$WORK/no_disponibles.txt"
    printf '%s\n' '' '--- Omitidos por falta de espacio ---'
    cat "$WORK/omitidos_por_espacio.txt"
    printf '%s\n' '' '--- Paquetes a instalar ---'
    cat "$PKG_PLAN"
    printf '\n========================================================\n'
} > "$REPORT"

log "INFO" "Informe escrito en: $REPORT"
printf 'Resumen: %s instalables | %s ya instalados | %s no disponibles | %s omitidos por espacio\n' \
    "$N_INST" "$N_YA" "$N_NO" "$(awk 'END {print NR+0}' "$WORK/omitidos_por_espacio.txt")"

if [ "$DRY_RUN" -eq 1 ]; then
    log "INFO" "Modo --dry-run: no se instala nada. Fin."
    exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
    die "Se necesitan privilegios de root para instalar (usa sudo o ejecuta como root)"
fi

if [ "$N_INST" -eq 0 ]; then
    log "INFO" "No hay paquetes pendientes de instalacion. Fin."
    exit 0
fi

if [ "$ASSUME_YES" -eq 0 ]; then
    printf 'Se instalaran %s paquetes (~%s MiB). Continuar? [s/N] ' "$N_INST" "$((REQUIRED_KIB/1024))"
    read -r answer || answer=""
    case "$answer" in
        s|S|si|SI|Si|y|Y|yes) ;;
        *) log "INFO" "Instalacion cancelada por el usuario"; exit 0 ;;
    esac
fi

# ---------------------------------------------------------------------------
# 6. Instalacion por lotes
# ---------------------------------------------------------------------------
FAILED=0
: > "$WORK/fallidos.txt"
rm -f "$WORK"/lote-* 2>/dev/null || true
split -l 40 "$PKG_PLAN" "$WORK/lote-" 2>/dev/null || cp "$PKG_PLAN" "$WORK/lote-aa"
TOTAL_LOTES=$(find "$WORK" -name 'lote-*' -type f | wc -l | tr -d ' ')
I=0
for lote in "$WORK"/lote-*; do
    [ -f "$lote" ] || continue
    I=$((I+1))
    log "INFO" "Instalando lote $I/$TOTAL_LOTES"
    # shellcheck disable=SC2046
    if pkg install -y $(cat "$lote") 2>&1 | tee -a "$LOG"; then
        :
    else
        cat "$lote" >> "$WORK/fallidos.txt"
        FAILED=$((FAILED+1))
        [ "$KEEP_GOING" -eq 1 ] || break
    fi
done

if [ "$FAILED" -gt 0 ]; then
    log "AVISO" "$FAILED lotes con errores; revisa $LOG"
    exit 2
fi

log "INFO" "Instalacion finalizada correctamente. Informe: $REPORT"
exit 0
