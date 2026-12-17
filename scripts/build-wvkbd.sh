#!/bin/sh
# build-wvkbd.sh: compila wvkbd con el layout propio de SALAMI y lo instala.
# Pensado para ejecutarse EN el movil (necesita red para bajar el tarball).
#   ./build-wvkbd.sh [directorio-padre]
# El directorio de trabajo se crea con mktemp -d dentro de [directorio-padre]
# (por defecto /tmp) y se borra al salir; nunca se hace rm -rf del argumento.
# M-08: descarga a fichero, comprueba SHA256 fijado y solo entonces extrae.
set -eu
VER=0.19.4
# sha256 del tarball oficial v0.19.4 (github.com/jjsullivan5196/wvkbd,
# refs/tags/v0.19.4.tar.gz), calculado el 2026-12-17.
SHA256=0f259d6c60e52149937020eeb2ab5b2a0d7dff2df735b9b0c54a5654d998d980
URL="https://github.com/jjsullivan5196/wvkbd/archive/refs/tags/v$VER.tar.gz"
BASE=${1:-${TMPDIR:-/tmp}}
case "$BASE" in
    /tmp|/tmp/*|/home|/home/*|/run/user/*|/run/user/*/*) ;;
    *) echo "directorio-padre no permitido: $BASE" >&2; exit 2 ;;
esac
[ -d "$BASE" ] || { echo "no existe el directorio-padre: $BASE" >&2; exit 2; }
DIR=$(mktemp -d "$BASE/wvkbd-build.XXXXXX") || { echo "mktemp fallo" >&2; exit 1; }
trap 'rm -rf "$DIR"' EXIT INT TERM
AQUI=$(cd "$(dirname "$0")" && pwd)
apk add --no-cache wayland-dev wayland-protocols libxkbcommon-dev cairo-dev pango-dev pkgconf make gcc >/dev/null
TAR="$DIR/wvkbd-$VER.tar.gz"
if command -v curl >/dev/null 2>&1; then
    curl -fsSL -o "$TAR" "$URL" || { echo "descarga fallo" >&2; exit 1; }
elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$TAR" "$URL" || { echo "descarga fallo" >&2; exit 1; }
else
    echo "falta curl o wget" >&2; exit 1
fi
[ -s "$TAR" ] || { echo "tarball vacio" >&2; exit 1; }
SUM=$(sha256sum "$TAR" | awk '{print $1}')
if [ "$SUM" != "$SHA256" ]; then
    echo "SHA256 no coincide: esperado $SHA256, obtenido $SUM" >&2
    exit 1
fi
mkdir -p "$DIR/src"
tar -xzf "$TAR" -C "$DIR/src" --strip-components=1 || { echo "tar fallo" >&2; exit 1; }
SRC="$DIR/src"
cp "$AQUI/../assets/wvkbd/layout.salami.h" "$SRC/layout.salami.h"
cp "$AQUI/../assets/wvkbd/config.salami.h" "$SRC/config.salami.h"
cp "$AQUI/../assets/wvkbd/keymap.salami.h" "$SRC/keymap.salami.h"
make -C "$SRC" LAYOUT=salami wvkbd-salami
install -m 755 "$SRC/wvkbd-salami" /usr/local/bin/wvkbd-salami
echo "instalado /usr/local/bin/wvkbd-salami"
