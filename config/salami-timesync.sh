#!/bin/sh
# salami-timesync.sh: fija la hora del movil desde el host por SSH.
set -u
SSH="ssh -i /home/user/.ssh/id_ed25519 -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o BatchMode=yes root@PHONE_IP"
FECHA=$(date "+%Y-%m-%d %H:%M:%S")
$SSH "date -s '$FECHA' >/dev/null 2>&1 && echo synchronized" 2>/dev/null | tail -1
