#!/bin/bash
# instalar-ui.sh: compila e instala salami-ui (launcher + ajustes + camara) en el movil.
set -u
AQUI=$(cd "$(dirname "$0")" && pwd)
ANFITRION=${SALAMI_SSH_HOST:-root@PHONE_IP}
SSH=(ssh -i "${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}" -p "${SALAMI_SSH_PORT:-2222}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -o BatchMode=yes "$ANFITRION")
remoto() { "${SSH[@]}" "$@"; }
echo "== subir fuentes"
remoto "mkdir -p /usr/local/share/salami/ui"
cat "$AQUI/../variantes/D-cristal/assets/fondo-ui.png" | remoto "cat > /usr/local/share/salami/fondo-ui.png"
remoto "mkdir -p /usr/local/share/salami/fondos"
for c in turquesa rojo fucsia; do cat "$AQUI/../variantes/D-cristal/assets/tema/fondo-$c.png" | remoto "cat > /usr/local/share/salami/fondos/fondo-$c.png"; done
remoto 'if [ ! -L /usr/local/share/salami/fondo-ui.png ]; then ln -sf /usr/local/share/salami/fondos/fondo-turquesa.png /usr/local/share/salami/fondo-ui.png; fi'
for f in "$AQUI"/*.qml; do cat "$f" | remoto "cat > /usr/local/share/salami/ui/$(basename "$f")"; done
cat "$AQUI/main.cpp" | remoto "cat > /usr/local/share/salami/ui/main.cpp"
cat "$AQUI/cliente.c" | remoto "cat > /usr/local/share/salami/ui/cliente.c"
cat "$AQUI/encendido.c" | remoto "cat > /usr/local/share/salami/ui/encendido.c"
cat "$AQUI/../wob/wob.ini" | remoto "mkdir -p /root/.config/wob; cat > /root/.config/wob/wob.ini"
cat "$AQUI/salami-ui-wrapper" | remoto "cat > /usr/local/bin/salami-ui; chmod 755 /usr/local/bin/salami-ui"
# Gestor de archivos: un toque entra en la carpeta (single_click de libfm).
remoto "mkdir -p /root/.config/libfm"
cat "$AQUI/../config/libfm/libfm.conf" | remoto "cat > /root/.config/libfm/libfm.conf"
cat "$AQUI/../scripts/salami-video" | remoto "cat > /usr/local/bin/salami-video; chmod 755 /usr/local/bin/salami-video"
cat "$AQUI/../scripts/salami-foto" | remoto "cat > /usr/local/bin/salami-foto; chmod 755 /usr/local/bin/salami-foto"
for f in salami-cam-preview salami-camara-prep salami-camara-estado salami-panel salami-panel-estado salami-eventos salami-estado-service salami-ventanas salami-ventanas-list salami-terminal salami-navegador salami-fotos-list salami-snapshot salami-smoke-test salami-medir salami-rotar salami-recuperar salami-idioma salami-encendido-supervise salami-awb-calibrar salami-wifi salami-wifi-redes salami-tema salami-limpieza salami-audio salami-bt-dispositivos salami-bt-conectar ; do cat "$AQUI/../scripts/$f" | remoto "cat > /usr/local/bin/$f; chmod 755 /usr/local/bin/$f"; done
cat "$AQUI/../scripts/salami-supervise" | remoto "cat > /usr/local/bin/salami-supervise; chmod 755 /usr/local/bin/salami-supervise"
echo "== compilar en el movil"
remoto 'killall salami-ui salami-ui-bin 2>/dev/null; cd /usr/local/share/salami/ui; ok=0; for i in 1 2; do /usr/lib/qt6/libexec/moc main.cpp -o main.moc && g++ -O2 -fPIC -std=c++17 main.cpp -o salami-ui $(pkg-config --cflags --libs Qt6Quick Qt6Gui Qt6Qml) && ok=1 && break; sleep 1; done; [ "$ok" = 1 ] && install -m 755 salami-ui /usr/local/bin/salami-ui-bin && ln -sf /usr/local/bin/salami-ui /usr/local/bin/salami-ajustes && echo compilado' || { echo "fallo la compilacion"; exit 1; }
echo "== compilar lector de la tecla de encendido"
remoto 'cd /usr/local/share/salami/ui && gcc -O2 -o salami-encendido encendido.c && install -m 755 salami-encendido /usr/local/bin/salami-encendido && echo encendido-ok' || { echo "fallo encendido.c"; exit 1; }
echo "== compilar cliente C del socket"
remoto 'cd /usr/local/share/salami/ui && gcc -O2 -o salami-ui-enviar cliente.c && install -m 755 salami-ui-enviar /usr/local/bin/salami-ui-enviar && echo cliente-ok' || { echo "fallo el cliente C"; exit 1; }
echo "== comprobar herramientas de camara"
remoto 'falta=""; for b in raw10bmp raw10jpg raw10preview bmp-sanear raw10avg rotate24 mkavi.py; do command -v "$b" >/dev/null 2>&1 || falta="$falta $b"; done; if [ -n "$falta" ]; then echo "AVISO: faltan herramientas de camara:$falta — instala el paquete salami-camera-cphy (cd tools && make install)"; else echo "herramientas de camara ok"; fi'
echo "== desplegar rail y lanzador"
cat "$AQUI/../variantes/D-cristal/waybar/rail.json" | remoto "cat > /root/.config/waybar/rail.json"
cat "$AQUI/../variantes/D-cristal/waybar/rail.css" | remoto "cat > /root/.config/waybar/rail.css"
cat "$AQUI/../scripts/salami-env.sh" | remoto "cat > /usr/local/bin/salami-env.sh; chmod 755 /usr/local/bin/salami-env.sh"
cat "$AQUI/../scripts/salami-lanzador" | remoto "cat > /usr/local/bin/salami-lanzador; chmod 755 /usr/local/bin/salami-lanzador"
remoto 'export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-1; killall waybar 2>/dev/null; sleep 1; setsid waybar -c /root/.config/waybar/config -s /root/.config/waybar/style.css >/tmp/waybar.log 2>&1 </dev/null & sleep 2; echo rail_ok'
remoto 'export XDG_RUNTIME_DIR=/run/user/0; if [ -s /run/salami-supervise.pid ] && kill -0 "$(cat /run/salami-supervise.pid)" 2>/dev/null; then echo supervise_ok; else setsid /usr/local/bin/salami-supervise >/tmp/salami-supervise.log 2>&1 </dev/null & sleep 2; echo supervise_ok; fi'
echo ok
