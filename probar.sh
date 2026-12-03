#!/bin/sh
# probar.sh — comprueba una instalacion ya hecha y captura evidencias reales.
# Uso: ./probar.sh [A|B|C|D]
# No instala ni cambia configuracion: solo lee estado, abre/cierra capas y
# guarda capturas en capturas/real-<fecha>/ (del host).
set -u
AQUI=$(cd "$(dirname "$0")" && pwd) || exit 1
LLAVE=${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}
PUERTO=${SALAMI_SSH_PORT:-2222}
ANFITRION=${SALAMI_SSH_HOST:-root@PHONE_IP}
OPCIONES="-i $LLAVE -p $PUERTO -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=6 -o BatchMode=yes"
OPCIONES_SCP="-i $LLAVE -P $PUERTO -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=6 -o BatchMode=yes"
remoto() { ssh $OPCIONES "$ANFITRION" "$@"; }
traer() { ssh $OPCIONES "$ANFITRION" "cat '$1'" > "$2"; }
FECHA=$(date +%Y%m%d-%H%M%S)
DESTINO="$AQUI/capturas/real-$FECHA"

echo "== estado"
remoto 'export XDG_RUNTIME_DIR=/run/user/0; /usr/local/bin/salami-estado'

echo
echo "== procesos duplicados (deberia haber 1 de cada)"
remoto 'for p in sway waybar swaync lisgd wvkbd-mobintl wob; do printf "%-14s %s\n" "$p" "$(pgrep -c "$p" 2>/dev/null || echo 0)"; done'

echo
echo "== capturas de estado (solo lectura + abrir/cerrar capas)"
mkdir -p "$DESTINO"
remoto 'export XDG_RUNTIME_DIR=/run/user/0; export SALAMI_SSH=1
  /usr/local/bin/salami-shot /tmp/prototipo-00-inicio.png' >/dev/null 2>&1
remoto 'swaync-client --open-panel --skip-wait; sleep 1; /usr/local/bin/salami-shot /tmp/prototipo-01-panel.png' >/dev/null 2>&1
remoto 'swaync-client --close-panel --skip-wait; sleep 0.5; /usr/local/bin/salami-shot /tmp/prototipo-02-cerrado.png' >/dev/null 2>&1
remoto 'export XDG_RUNTIME_DIR=/run/user/0
  setsid /usr/local/bin/salami-lanzador >/dev/null 2>&1 </dev/null &
  sleep 1.5
  /usr/local/bin/salami-shot /tmp/prototipo-03-apps.png' >/dev/null 2>&1
remoto 'export XDG_RUNTIME_DIR=/run/user/0; kill -9 $(cat /run/salami-ui.pid 2>/dev/null) 2>/dev/null; pkill -x wofi 2>/dev/null; pkill -x swaynag 2>/dev/null; true' >/dev/null 2>&1
remoto 'export XDG_RUNTIME_DIR=/run/user/0
  for m in launcher camara ajustes reloj bateria; do
    setsid /usr/local/bin/salami-ui $m >/dev/null 2>&1 </dev/null &
    sleep 2
    /usr/local/bin/salami-shot /tmp/prototipo-ui-$m.png
    kill -9 $(cat /run/salami-ui.pid 2>/dev/null) 2>/dev/null
    sleep 0.5
  done' >/dev/null 2>&1
for f in prototipo-00-inicio prototipo-01-panel prototipo-02-cerrado prototipo-03-apps prototipo-ui-launcher prototipo-ui-camara prototipo-ui-ajustes prototipo-ui-reloj prototipo-ui-bateria; do
    [ -f "$DESTINO/$f.png" ] && continue
    traer "/tmp/$f.png" "$DESTINO/$f.png" >/dev/null 2>&1 || echo "  (sin captura $f)"
done
ls -l "$DESTINO" 2>/dev/null

echo
echo "== guia de prueba manual (en el movil)"
cat <<'FIN'
  1. atras:        desliza desde el borde derecho hacia dentro.
  2. inicio:       desde la esquina inferior derecha, diagonal arriba-izquierda.
  3. panel:        un dedo desde el borde superior hacia abajo (A/B) o esquina
                   inferior derecha hacia la izquierda (C).
  4. multitarea:   dos dedos desde el borde inferior hacia arriba.
  5. bloqueo:      dos dedos desde arriba; si root no tiene clave, avisa y no bloquea.
  6. Si un gesto no responde: lisgd -v en /tmp/lisgd.log y repetir.
  Evidencias: capturas/real-<fecha>/
FIN
