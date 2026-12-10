#!/bin/sh
# instalar.sh — copia una variante del prototipo al movil (NO se ejecuta solo).
# Uso:  ./instalar.sh A|B|C|D --si [--sin-reiniciar]
#   A = Canto (capsula)   B = Pulgar (dock)   C = Lienzo (cero cromo)   D = Cristal (vidrio)
# Requiere: ssh/scp con la clave del proyecto y el movil en PHONE_IP:2222.
# Hace copia de seguridad de la config actual en /root/config-backup-prototipo-*.
set -u
AQUI=$(cd "$(dirname "$0")" && pwd) || exit 1
VARIANTE=${1:-}
CONFIRMAR=${2:-}
SIN_REINICIAR=0
[ "${3:-}" = "--sin-reiniciar" ] && SIN_REINICIAR=1

case "$VARIANTE" in A|B|C|D) ;; *) echo "uso: $0 A|B|C|D --si [--sin-reiniciar]"; exit 2 ;; esac
[ "$CONFIRMAR" = "--si" ] || { echo "falta --si (confirmacion explicita)"; exit 2; }

LLAVE=${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}
PUERTO=${SALAMI_SSH_PORT:-2222}
ANFITRION=${SALAMI_SSH_HOST:-root@PHONE_IP}
OPCIONES="-i $LLAVE -p $PUERTO -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=6 -o BatchMode=yes"
remoto() { ssh $OPCIONES "$ANFITRION" "$@"; }
# El rootfs no trae sftp-server: subir con "cat | ssh" (sin scp ni sftp).
copiar() {
  local dstdir= src base
  for src in "$@"; do dstdir="$src"; done
  for src in "$@"; do
    [ "$src" = "$dstdir" ] && continue
    base=$(basename "$src")
    case "$dstdir" in
      */) cat "$src" | ssh $OPCIONES "$ANFITRION" "cat > '${dstdir#*:}/$base'" || return 1 ;;
      *)  cat "$src" | ssh $OPCIONES "$ANFITRION" "cat > '${dstdir#*:}'" || return 1 ;;
    esac
  done
}
subir_a() { cat "$1" | ssh $OPCIONES "$ANFITRION" "cat > '$2'"; }

echo "== 1/6 conexion"
remoto 'echo conectado' || { echo "no hay conexion SSH con el movil"; exit 1; }

echo "== 2/6 copia de seguridad y parada de la shell QML"
remoto 'set -e
  B=/root/config-backup-prototipo-$(date +%Y%m%d-%H%M%S)
  mkdir -p "$B"
  for f in /root/.config/sway/config /root/.config/wofi/style.css /usr/local/bin/salami-kb-supervise /usr/local/bin/salami-supervise; do
      [ -e "$f" ] && cp -a "$f" "$B/$(echo "$f" | tr / _)"
  done
  # si el supervisor ya es el no-op de una instalacion previa, recuperar el original de un backup viejo
  if grep -q "desactivado por el prototipo" /usr/local/bin/salami-supervise 2>/dev/null; then
      ORIG=$(grep -l "salami-shell" /root/config-backup-prototipo-*/_usr_local_bin_salami-supervise 2>/dev/null | head -1)
      [ -n "$ORIG" ] && cp -a "$ORIG" "$B/_usr_local_bin_salami-supervise"
  fi
  echo "$B" > /root/.config-backup-prototipo.ultima
  killall salami-shell 2>/dev/null || true
  [ -s /run/salami-supervise.pid ] && kill "$(cat /run/salami-supervise.pid)" 2>/dev/null || true
  rm -f /run/salami-supervise.pid /tmp/salami-shell.lock 2>/dev/null || true
  mkdir -p /root/.config/waybar /root/.config/swaync /root/.config/wofi /root/.config/foot /root/.config/swaylock /root/.config/salami /usr/local/share/salami
  echo "backup en $B"'

echo "== 2b/6 desactivar el supervisor QML (config-only)"
subir_a "$AQUI/scripts/salami-supervise-off" /usr/local/bin/salami-supervise || { echo "no se pudo desactivar el supervisor QML"; exit 1; }
remoto 'chmod 755 /usr/local/bin/salami-supervise; killall salami-supervise 2>/dev/null || true'

 echo "== 3/6 ficheros comunes"
copiar "$AQUI/sway.config" "$ANFITRION:/root/.config/sway/config"
copiar "$AQUI/foot/foot.ini" "$ANFITRION:/root/.config/foot/foot.ini"
copiar "$AQUI/swaylock/config" "$ANFITRION:/root/.config/swaylock/config"
copiar "$AQUI/wofi/config" "$AQUI/wofi/config-busqueda" "$AQUI/wofi/style.css" "$ANFITRION:/root/.config/wofi/"
copiar "$AQUI/assets/fondo-salami.png" "$AQUI/assets/fondo-bloqueo.png" "$ANFITRION:/usr/local/share/salami/"
copiar "$AQUI"/scripts/salami-* "$ANFITRION:/usr/local/bin/"

echo "== 4/6 variante $VARIANTE"
if [ "$VARIANTE" = "A" ]; then
  copiar "$AQUI/lisgd.conf" "$ANFITRION:/root/.config/salami/lisgd.conf"
  copiar "$AQUI/waybar/config" "$AQUI/waybar/style.css" "$ANFITRION:/root/.config/waybar/"
  copiar "$AQUI/swaync/config.json" "$AQUI/swaync/style.css" "$ANFITRION:/root/.config/swaync/"
  remoto 'mkdir -p /etc/xdg/swaync'
  copiar "$AQUI/swaync/config.json" "$AQUI/swaync/style.css" "$ANFITRION:/etc/xdg/swaync/"
else
  V="$AQUI/variantes/$(echo "$VARIANTE" | sed 's/^B$/B-pulgar/; s/^C$/C-lienzo/; s/^D$/D-cristal/')"
  copiar "$V/lisgd.conf" "$ANFITRION:/root/.config/salami/lisgd.conf"
  copiar "$V/waybar/config" "$V/waybar/style.css" "$ANFITRION:/root/.config/waybar/"
  [ -f "$V/waybar/rail.json" ] && copiar "$V/waybar/rail.json" "$V/waybar/rail.css" "$ANFITRION:/root/.config/waybar/"
  copiar "$V/swaync/config.json" "$V/swaync/style.css" "$ANFITRION:/root/.config/swaync/"
  remoto 'mkdir -p /etc/xdg/swaync'
  copiar "$V/swaync/config.json" "$V/swaync/style.css" "$ANFITRION:/etc/xdg/swaync/"
  copiar "$V/wofi/style.css" "$ANFITRION:/root/.config/wofi/style.css"
  [ -f "$V/sway.config" ] && copiar "$V/sway.config" "$ANFITRION:/root/.config/sway/config"
  if [ -d "$V/assets" ]; then for f in "$V"/assets/*.png "$V"/assets/*.jpg; do [ -f "$f" ] && copiar "$f" "$ANFITRION:/usr/local/share/salami/"; done; fi
  if [ -f "$V/lanzador.conf" ]; then copiar "$V/lanzador.conf" "$ANFITRION:/root/.config/salami/lanzador.conf"; else remoto 'rm -f /root/.config/salami/lanzador.conf'; fi
  if [ -f "$V/teclado.conf" ]; then copiar "$V/teclado.conf" "$ANFITRION:/root/.config/salami/teclado.conf"; else remoto 'rm -f /root/.config/salami/teclado.conf'; fi
fi

echo "== 5/6 permisos y rotacion"
remoto 'chmod 755 /usr/local/bin/salami-* /usr/local/share/salami 2>/dev/null || true
  remoto 'mkdir -p /usr/local/share/salami/fondos /root/.config/gtk-3.0 /root/.config/gtk-4.0'
  copiar "$AQUI/swaync/style.css.in" "$ANFITRION:/usr/local/share/salami/swaync-style.css.in"
  copiar "$AQUI/config/gtk-3.0/settings.ini" "$ANFITRION:/root/.config/gtk-3.0/settings.ini"
  copiar "$AQUI/config/gtk-4.0/settings.ini" "$ANFITRION:/root/.config/gtk-4.0/settings.ini"
  for f in "$AQUI"/variantes/D-cristal/assets/tema/fondo-*.png; do [ -f "$f" ] && copiar "$f" "$ANFITRION:/usr/local/share/salami/fondos/"; done
  chmod 644 /usr/local/share/salami/*.png /usr/local/share/salami/*.jpg /root/.config/waybar/* /root/.config/swaync/* /root/.config/wofi/* /root/.config/salami/* 2>/dev/null || true
  chmod 755 /root/.config/salami 2>/dev/null || true
  [ -s /root/.config/salami/rotacion ] || echo 0 > /root/.config/salami/rotacion
  echo "rotacion: $(cat /root/.config/salami/rotacion)"
  pkill -x wvkbd-mobintl 2>/dev/null || true
  [ -s /run/salami-kb-supervise.pid ] && kill "$(cat /run/salami-kb-supervise.pid)" 2>/dev/null || true
  rm -f /run/salami-kb-supervise.pid 2>/dev/null || true
  setsid /usr/local/bin/salami-kb-supervise >/tmp/salami-kb-supervise.log 2>&1 </dev/null &'

remoto 'killall waybar swaync lisgd wob foot 2>/dev/null; pkill -x wvkbd-mobintl 2>/dev/null; true' || true

if [ "$SIN_REINICIAR" = "1" ]; then
  echo "== 6/6 reinicio OMITIDO (--sin-reiniciar); aplica con: killall sway"
else
  echo "== 6/6 reinicio de la sesion (el bucle de init2 la relanza)"
  remoto 'killall sway 2>/dev/null || true'
  sleep 6
  remoto 'ps w | grep -E "[s]way$|[w]aybar|[s]waync|[l]isgd|[w]vkbd" | head -12'
fi

if [ "$VARIANTE" = "D" ] && [ -x "$AQUI/ajustes/instalar-ui.sh" ]; then
  echo "== 6b/6 compilar e instalar salami-ui (launcher, ajustes, camara, reloj, bateria)"
  "$AQUI/ajustes/instalar-ui.sh" 2>&1 | tail -8
fi

echo
echo "Instalada variante $VARIANTE. Recordatorios:"
echo "  - El bloqueo con swaylock requiere clave: en el movil, 'passwd' (hoy root no tiene)."
echo "  - El launcher es salami-ui (QML); swaynag queda solo como respaldo."
echo "  - Probar: ./probar.sh $VARIANTE"
echo "  - Volver atras: ./desinstalar.sh"
