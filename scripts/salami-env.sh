#!/bin/sh
# salami-env.sh: preambulo comun de los helpers de la shell movil.
# Exporta XDG_RUNTIME_DIR, WAYLAND_DISPLAY, SWAYSOCK y DBUS_SESSION_BUS_ADDRESS
# sin duplicar el mismo bloque en cada script.
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/1000}"
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    WAYLAND_DISPLAY=$(ls "$XDG_RUNTIME_DIR"/wayland-[0-9]* 2>/dev/null | head -1 | xargs -r basename)
    [ -n "$WAYLAND_DISPLAY" ] && export WAYLAND_DISPLAY
fi
if [ -z "${SWAYSOCK:-}" ]; then
    SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc.* 2>/dev/null | head -1)
    [ -n "$SWAYSOCK" ] && export SWAYSOCK
fi
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
    export DBUS_SESSION_BUS_ADDRESS
fi
