#!/bin/sh
# build-wvkbd.sh: compila wvkbd con el layout propio de SALAMI y lo instala.
# Pensado para ejecutarse EN el movil (necesita red para bajar el tarball).
#   ./build-wvkbd.sh [directorio-de-trabajo]
set -e
VER=0.19.4
DIR=/tmp/wvkbd-build
if [ -n "$1" ]; then DIR=$1; fi
AQUI=$(cd "$(dirname "$0")" && pwd)
apk add --no-cache wayland-dev wayland-protocols libxkbcommon-dev cairo-dev pango-dev pkgconf make gcc >/dev/null
rm -rf "$DIR"; mkdir -p "$DIR"
if command -v curl >/dev/null 2>&1; then
    curl -sL "https://github.com/jjsullivan5196/wvkbd/archive/refs/tags/v$VER.tar.gz" | tar -xz -C "$DIR" --strip-components=1
else
    wget -qO- "https://github.com/jjsullivan5196/wvkbd/archive/refs/tags/v$VER.tar.gz" | tar -xz -C "$DIR" --strip-components=1
fi
cp "$AQUI/../assets/wvkbd/layout.salami.h" "$DIR/layout.salami.h"
cp "$AQUI/../assets/wvkbd/config.salami.h" "$DIR/config.salami.h"
cp "$AQUI/../assets/wvkbd/keymap.salami.h" "$DIR/keymap.salami.h"
make -C "$DIR" LAYOUT=salami wvkbd-salami
install -m 755 "$DIR/wvkbd-salami" /usr/local/bin/wvkbd-salami
echo "instalado /usr/local/bin/wvkbd-salami"