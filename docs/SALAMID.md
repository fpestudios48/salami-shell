# salamid helper contract

The Wi-Fi, power/reboot, camera-module and lock-key scripts in `scripts/` are
thin clients of a small root helper (`salamid`; client `salami-ctl`). The
helper lives in the workshop rootfs, not in this repository; this note records
the interface the shell depends on.

- Transport: `AF_UNIX` `SOCK_SEQPACKET` at `/run/salami/salamid.sock`, mode
  `0660 root:salami`; the daemon checks `SO_PEERCRED` for uid 1000 (`salami`).
- Messages are one strict JSON object per packet: request
  `{"v":1,"verb":"...","args":{...}}` (max 4096 bytes); response
  `{"v":1,"ok":true|false,"rc":N,"out":"...","error":"..."}` (max 64 KiB
  output). Unknown keys, unknown verbs and bad argument types are rejected.
- No shell, file paths, module names or arbitrary commands are accepted. The
  daemon runs fixed argument vectors and writes an audit line per request to
  `/var/log/salami/priv.log` (0600). Wi-Fi PSK and lock keys are passed as
  data, never in `argv` or logs.
- Verbs: `power.reboot`, `power.poweroff`; `wifi.status`, `wifi.redes`,
  `wifi.scan`, `wifi.disconnect`, `wifi.autostart`, `wifi.off`,
  `wifi.connect {ssid,psk}`, `wifi.connect-open {ssid}`; `camera.prep`,
  `camera.stop`; `clave.estado`, `clave.poner {clave}`, `clave.quitar`.
- `salami-ctl` reads the Wi-Fi PSK or lock key from stdin (no echo on a tty),
  prints the verb's `out` to stdout and exits with its `rc`.

The wrapper scripts (`salami-wifi`, `salami-energia`, `salami-clave`,
`salami-bloqueo`, `salami-camara-prep`, `salami-power`, `salami-foto`,
`salami-autorotar`) are the only places that call the helper.
