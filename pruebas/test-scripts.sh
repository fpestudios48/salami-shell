#!/bin/sh
# Pruebas negativas de scripts en host (sin movil, sin root). Se ejecutan con
# rutas temporales propias; no tocan /run, /tmp fijo ni el dispositivo.
set -u
RAIZ=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/salami-tests-XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT INT TERM
fallos=0
check() { if "$@"; then :; else echo "FALLO: $*" >&2; fallos=$((fallos + 1)); fi; }

# --- salami-apps: .desktop con nombre/Exec maliciosos -----------------------
mkdir -p "$T/desk"
printf 'Type=Application\nName=Good App\nExec=foo %%U\n' > "$T/desk/ok.desktop"
printf 'Type=Application\nName=Evil|App\nExec=sh -c "touch /tmp/pwn"\n' > "$T/desk/pipe.desktop"
printf 'Type=Application\nName=Evil\nExec=sh -c "touch /tmp/pwn"\n' > "$T/desk/evil;id.desktop"
: > "$T/fav"
SALAMI_APPS_OUT="$T/apps" SALAMI_DESKTOP_DIR="$T/desk" SALAMI_FAVORITOS="$T/fav" \
    sh "$RAIZ/scripts/salami-apps" || { echo "FALLO: salami-apps no termina bien" >&2; exit 1; }
check grep -q '^A|Good App|G|gtk-launch	ok.desktop$' "$T/apps"
check sh -c '! grep -q "sh -c\|/bin/sh\|touch /tmp/pwn" "$1"' _ "$T/apps"
check sh -c '! grep -q "evil;id" "$1"' _ "$T/apps"
# Toda linea debe tener exactamente 4 campos: tipo|nombre|glifo|argv (sin | extra).
check sh -c 'awk -F"|" "NF != 4 {exit 1}" "$1"' _ "$T/apps"
# El nombre con | se limpia a espacio.
check grep -q '^A|Evil App|E|gtk-launch	pipe.desktop$' "$T/apps"

# --- salami-bt-conectar: MAC no valida se rechaza antes de bluetoothctl -----
set +e
sh "$RAIZ/scripts/salami-bt-conectar" 'AA:BB:CC:DD:EE:FF; id' >/dev/null 2>&1
rc=$?
set -e
[ "$rc" = 2 ] && : || { echo "FALLO: salami-bt-conectar acepto MAC maliciosa (rc=$rc)" >&2; fallos=$((fallos + 1)); }
set +e
sh "$RAIZ/scripts/salami-bt-conectar" 'AA:BB:CC:DD:EE' >/dev/null 2>&1
rc=$?
set -e
[ "$rc" = 2 ] && : || { echo "FALLO: salami-bt-conectar acepto MAC corta (rc=$rc)" >&2; fallos=$((fallos + 1)); }

# --- salami-wifi: cliente de salamid; el wrapper valida uso y la validacion
# de SSID/PSK vive en salamid (probada en sus tests host). ---
set +e
sh "$RAIZ/scripts/salami-wifi" connect >/dev/null 2>&1
rc1=$?
sh "$RAIZ/scripts/salami-wifi" connect-open >/dev/null 2>&1
rc2=$?
sh "$RAIZ/scripts/salami-wifi" subcomando-invalido >/dev/null 2>&1
rc3=$?
set -e
[ "$rc1" = 2 ] || { echo "FALLO: salami-wifi connect sin SSID (rc=$rc1)" >&2; fallos=$((fallos + 1)); }
[ "$rc2" = 2 ] || { echo "FALLO: salami-wifi connect-open sin SSID (rc=$rc2)" >&2; fallos=$((fallos + 1)); }
[ "$rc3" = 2 ] || { echo "FALLO: salami-wifi subcomando invalido (rc=$rc3)" >&2; fallos=$((fallos + 1)); }

# --- build-wvkbd: directorio-padre no permitido se rechaza antes de nada ----
set +e
sh "$RAIZ/scripts/build-wvkbd.sh" / >/dev/null 2>&1
rc1=$?
sh "$RAIZ/scripts/build-wvkbd.sh" /etc >/dev/null 2>&1
rc2=$?
set -e
[ "$rc1" = 2 ] || { echo "FALLO: build-wvkbd acepto / (rc=$rc1)" >&2; fallos=$((fallos + 1)); }
[ "$rc2" = 2 ] || { echo "FALLO: build-wvkbd acepto /etc (rc=$rc2)" >&2; fallos=$((fallos + 1)); }

if [ "$fallos" -ne 0 ]; then echo "$fallos prueba(s) de scripts fallaron" >&2; exit 1; fi
echo "OK: pruebas de scripts (salami-apps, bt, wifi, build-wvkbd)"
