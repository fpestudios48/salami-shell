#!/bin/sh
# salami-timesync.sh: fija la hora del movil desde el host por SSH.
set -eu
LLAVE=${SALAMI_SSH_KEY:-$HOME/.ssh/id_ed25519}
PUERTO=${SALAMI_SSH_PORT:-2222}
ANFITRION=${SALAMI_SSH_HOST:-root@PHONE_IP}
SSH="ssh -i $LLAVE -p $PUERTO -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o BatchMode=yes $ANFITRION"
FECHA=$(date "+%Y-%m-%d %H:%M:%S")
$SSH "date -s '$FECHA' >/dev/null 2>&1 && echo synchronized" 2>/dev/null | tail -1
