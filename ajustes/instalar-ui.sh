#!/bin/bash
# instalar-ui.sh: compila e instala salami-ui (launcher + ajustes + camara) en el movil.
set -u
AQUI=$(cd "$(dirname "$0")" && pwd)
SSH=(ssh -i "${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}" -p "${SALAMI_SSH_PORT:-2222}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -o BatchMode=yes root@PHONE_IP)
remoto() { "${SSH[@]}" "$@"; }
echo "== subir fuentes"
remoto "mkdir -p /usr/local/share/salami/ui"
cat "$AQUI/../variantes/D-cristal/assets/fondo-ui.jpg" | remoto "cat > /usr/local/share/salami/fondo-ui.jpg"
for f in "$AQUI"/*.qml; do cat "$f" | remoto "cat > /usr/local/share/salami/ui/$(basename "$f")"; done
cat "$AQUI/main.cpp" | remoto "cat > /usr/local/share/salami/ui/main.cpp"
cat "$AQUI/salami-ui-wrapper" | remoto "cat > /usr/local/bin/salami-ui; chmod 755 /usr/local/bin/salami-ui"
cat "$AQUI/../../../bin/raw10bmp.c" | remoto "cat > /usr/local/share/salami/ui/raw10bmp.c"
cat "$AQUI/../../../bin/raw10jpg.c" | remoto "cat > /usr/local/share/salami/ui/raw10jpg.c"
cat "$AQUI/../../../bin/raw10preview.c" | remoto "cat > /usr/local/share/salami/ui/raw10preview.c"
cat "$AQUI/../../../bin/bmp-sanear.c" | remoto "cat > /usr/local/share/salami/ui/bmp-sanear.c"
cat "$AQUI/../../../bin/raw10avg.c" | remoto "cat > /usr/local/share/salami/ui/raw10avg.c"
cat "$AQUI/../../../bin/rotate24.py" | remoto "cat > /usr/local/bin/rotate24; chmod 755 /usr/local/bin/rotate24"
cat "$AQUI/../../../bin/mkavi.py" | remoto "cat > /usr/local/bin/mkavi.py; chmod 755 /usr/local/bin/mkavi.py"
cat "$AQUI/../scripts/salami-video" | remoto "cat > /usr/local/bin/salami-video; chmod 755 /usr/local/bin/salami-video"
cat "$AQUI/../scripts/salami-foto" | remoto "cat > /usr/local/bin/salami-foto; chmod 755 /usr/local/bin/salami-foto"
for f in salami-cam-preview salami-camara-prep salami-camara-estado salami-panel salami-panel-estado salami-eventos salami-estado-service salami-ventanas salami-ventanas-list salami-terminal salami-navegador salami-fotos-list salami-snapshot salami-smoke-test ; do cat "$AQUI/../scripts/$f" | remoto "cat > /usr/local/bin/$f; chmod 755 /usr/local/bin/$f"; done
cat "$AQUI/../scripts/salami-supervise" | remoto "cat > /usr/local/bin/salami-supervise; chmod 755 /usr/local/bin/salami-supervise"
echo "== compilar en el movil"
remoto 'killall salami-ui salami-ui-bin 2>/dev/null; cd /usr/local/share/salami/ui; ok=0; for i in 1 2; do /usr/lib/qt6/libexec/moc main.cpp -o main.moc && g++ -O2 -fPIC -std=c++17 main.cpp -o salami-ui $(pkg-config --cflags --libs Qt6Quick Qt6Gui Qt6Qml) && ok=1 && break; sleep 1; done; [ "$ok" = 1 ] && install -m 755 salami-ui /usr/local/bin/salami-ui-bin && ln -sf /usr/local/bin/salami-ui /usr/local/bin/salami-ajustes && gcc -O2 -o /usr/local/bin/raw10bmp /usr/local/share/salami/ui/raw10bmp.c -lm && gcc -O2 -o /usr/local/bin/raw10jpg /usr/local/share/salami/ui/raw10jpg.c -ljpeg -lm && gcc -O2 -o /usr/local/bin/raw10preview /usr/local/share/salami/ui/raw10preview.c -ljpeg -lm && gcc -O2 -o /usr/local/bin/bmp-sanear /usr/local/share/salami/ui/bmp-sanear.c && gcc -O2 -o /usr/local/bin/raw10avg /usr/local/share/salami/ui/raw10avg.c && echo compilado' || { echo "fallo la compilacion"; exit 1; }
echo "== desplegar rail y lanzador"
cat "$AQUI/../variantes/D-cristal/waybar/rail.json" | remoto "cat > /root/.config/waybar/rail.json"
cat "$AQUI/../variantes/D-cristal/waybar/rail.css" | remoto "cat > /root/.config/waybar/rail.css"
cat "$AQUI/../scripts/salami-env.sh" | remoto "cat > /usr/local/bin/salami-env.sh; chmod 755 /usr/local/bin/salami-env.sh"
cat "$AQUI/../scripts/salami-lanzador" | remoto "cat > /usr/local/bin/salami-lanzador; chmod 755 /usr/local/bin/salami-lanzador"
remoto 'export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-1; killall waybar 2>/dev/null; sleep 1; setsid waybar -c /root/.config/waybar/config -s /root/.config/waybar/style.css >/tmp/waybar.log 2>&1 </dev/null & sleep 2; echo rail_ok'
remoto 'export XDG_RUNTIME_DIR=/run/user/0; if [ -s /run/salami-supervise.pid ] && kill -0 "$(cat /run/salami-supervise.pid)" 2>/dev/null; then echo supervise_ok; else setsid /usr/local/bin/salami-supervise >/tmp/salami-supervise.log 2>&1 </dev/null & sleep 2; echo supervise_ok; fi'
echo ok
