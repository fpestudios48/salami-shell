#!/bin/sh
# probar.sh — comprueba una instalacion ya hecha y captura evidencias reales.
# Uso: ./probar.sh [A|B|C|D]
# No instala ni cambia configuracion: solo lee estado, abre/cierra capas y
# guarda capturas en SALAMI_CAPTURAS o en un mktemp -d (077), fuera del repo.
set -u
LLAVE=${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}
PUERTO=${SALAMI_SSH_PORT:-2222}
ANFITRION=${SALAMI_SSH_HOST:-root@PHONE_IP}
CONOCIDOS=${SALAMI_SSH_KNOWN_HOSTS:-$HOME/.ssh/known_hosts}
# M-04: estricto por defecto; SALAMI_SSH_STRICT=0 solo para laboratorio (docs/SSH.md).
SSH_ESTRICTO=${SALAMI_SSH_STRICT:-1}
ssh_base() {
  if [ "$SSH_ESTRICTO" = 0 ]; then
    ssh -i "$LLAVE" -p "$PUERTO" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=6 -o BatchMode=yes "$ANFITRION" "$@"
  else
    ssh -i "$LLAVE" -p "$PUERTO" -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$CONOCIDOS" -o ConnectTimeout=6 -o BatchMode=yes "$ANFITRION" "$@"
  fi
}
remoto() { ssh_base "$@"; }
traer() { ssh_base "cat '$1'" > "$2"; }
umask 077
if [ -n "${SALAMI_CAPTURAS:-}" ]; then
  DESTINO=$SALAMI_CAPTURAS; mkdir -p "$DESTINO" || exit 1
else
  DESTINO=$(mktemp -d "${TMPDIR:-/tmp}/salami-probar-XXXXXX") || exit 1
fi
# Temporales remotos por ejecucion en /run (root, 0700), no nombres fijos en /tmp.
REMOTO_TMP=$(remoto 'mktemp -d /run/salami/probar-XXXXXX') || exit 1
limpiar() { remoto "rm -rf -- '$REMOTO_TMP'" >/dev/null 2>&1 || true; }
trap limpiar EXIT INT TERM

echo "== estado"
remoto 'export XDG_RUNTIME_DIR=/run/user/1000; /usr/local/bin/salami-estado'

echo
echo "== procesos duplicados (deberia haber 1 de cada)"
remoto 'for p in sway waybar swaync lisgd wvkbd-mobintl wob; do printf "%-14s %s\n" "$p" "$(pgrep -c "$p" 2>/dev/null || echo 0)"; done'

echo
echo "== capturas de estado (solo lectura + abrir/cerrar capas)"
mkdir -p "$DESTINO"
remoto "export XDG_RUNTIME_DIR=/run/user/1000; export SALAMI_SSH=1
  /usr/local/bin/salami-shot '$REMOTO_TMP/prototipo-00-inicio.png'" >/dev/null 2>&1
remoto "swaync-client --open-panel --skip-wait; sleep 1; /usr/local/bin/salami-shot '$REMOTO_TMP/prototipo-01-panel.png'" >/dev/null 2>&1
remoto "swaync-client --close-panel --skip-wait; sleep 0.5; /usr/local/bin/salami-shot '$REMOTO_TMP/prototipo-02-cerrado.png'" >/dev/null 2>&1
remoto "export XDG_RUNTIME_DIR=/run/user/1000
  setsid /usr/local/bin/salami-lanzador >/dev/null 2>&1 </dev/null &
  sleep 1.5
  /usr/local/bin/salami-shot '$REMOTO_TMP/prototipo-03-apps.png'" >/dev/null 2>&1
remoto 'export XDG_RUNTIME_DIR=/run/user/1000; kill -9 $(cat /run/salami/ui.pid 2>/dev/null) 2>/dev/null; pkill -x wofi 2>/dev/null; pkill -x swaynag 2>/dev/null; true' >/dev/null 2>&1
remoto "export XDG_RUNTIME_DIR=/run/user/1000
  for m in launcher camara ajustes reloj bateria; do
    setsid /usr/local/bin/salami-ui \$m >/dev/null 2>&1 </dev/null &
    sleep 2
    /usr/local/bin/salami-shot '$REMOTO_TMP/prototipo-ui-\$m.png'
    kill -9 \$(cat /run/salami/ui.pid 2>/dev/null) 2>/dev/null
    sleep 0.5
  done" >/dev/null 2>&1
for f in prototipo-00-inicio prototipo-01-panel prototipo-02-cerrado prototipo-03-apps prototipo-ui-launcher prototipo-ui-camara prototipo-ui-ajustes prototipo-ui-reloj prototipo-ui-bateria; do
    [ -f "$DESTINO/$f.png" ] && continue
    traer "$REMOTO_TMP/$f.png" "$DESTINO/$f.png" >/dev/null 2>&1 || echo "  (sin captura $f)"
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
  6. Si un gesto no responde: lisgd -v en /run/salami/lisgd.log y repetir.
  Evidencias: la carpeta local indicada al final (fuera del repo)
FIN
