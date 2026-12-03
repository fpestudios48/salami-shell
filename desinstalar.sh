#!/bin/sh
# desinstalar.sh — vuelve a la configuracion anterior al prototipo.
# Uso: ./desinstalar.sh [--si] [--sin-reiniciar]
set -u
CONFIRMAR=${1:-}
SIN_REINICIAR=0
[ "${2:-}" = "--sin-reiniciar" ] && SIN_REINICIAR=1
[ "$CONFIRMAR" = "--si" ] || { echo "uso: $0 --si [--sin-reiniciar]"; exit 2; }
LLAVE=${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}
PUERTO=${SALAMI_SSH_PORT:-2222}
ANFITRION=${SALAMI_SSH_HOST:-root@PHONE_IP}
OPCIONES="-i $LLAVE -p $PUERTO -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=6 -o BatchMode=yes"
remoto() { ssh $OPCIONES "$ANFITRION" "$@"; }

echo "== parar la shell config-only"
remoto 'killall waybar swaync lisgd wob foot 2>/dev/null || true
  pkill -x wvkbd-mobintl 2>/dev/null || true
  [ -s /run/salami-kb-supervise.pid ] && kill "$(cat /run/salami-kb-supervise.pid)" 2>/dev/null || true
  rm -f /run/salami-kb-supervise.pid /run/salami-supervise.pid 2>/dev/null || true
  B=$(cat /root/.config-backup-prototipo.ultima 2>/dev/null)
  if [ -n "$B" ] && [ -d "$B" ]; then
      [ -f "$B/_root_.config_sway_config" ] && cp -a "$B/_root_.config_sway_config" /root/.config/sway/config
      [ -f "$B/_root_.config_wofi_style.css" ] && cp -a "$B/_root_.config_wofi_style.css" /root/.config/wofi/style.css
      [ -f "$B/_usr_local_bin_salami-kb-supervise" ] && cp -a "$B/_usr_local_bin_salami-kb-supervise" /usr/local/bin/salami-kb-supervise
      [ -f "$B/_usr_local_bin_salami-supervise" ] && cp -a "$B/_usr_local_bin_salami-supervise" /usr/local/bin/salami-supervise
      echo "restaurado desde $B"
  else
      echo "AVISO: no hay copia de seguridad; revisa /root/.config/sway/config a mano"
  fi
  killall sway 2>/dev/null || true'
if [ "$SIN_REINICIAR" = "1" ]; then
  echo "aplicar con: killall sway"
else
  sleep 6
  remoto 'ps w | grep -E "[s]way$|[s]alami" | head -8'
fi
echo "Hecho. La shell QML (salami-shell) la relanza su supervisor si estaba activo."
