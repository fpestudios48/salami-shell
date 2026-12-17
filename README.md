# SALAMI shell for Sway

A mobile shell for mainline Linux on the OnePlus 11 (salami, SM8550): a resident
Qt/QML shell over Sway with a Sailfish-inspired layout (independent project, no
Sailfish OS code or assets; line-icon launcher, ES/EN, OSD, lock).

<p align="center">
  <img src="capturas/lanzador-2026-12-03.png" width="160" alt="Launcher">
  <img src="capturas/eventos-2026-12-03.png" width="160" alt="Notifications">
  <img src="capturas/topmenu-2026-12-03.png" width="160" alt="Control sheet">
  <img src="capturas/ventanas-2026-12-03.png" width="160" alt="Window switcher">
</p>

## Status

- Resident Qt daemon with a small C socket client and `salami-medir` latency meter.
- Wi-Fi (ath12k) and Bluetooth (wcn7850: scan, pair, connect) pages; battery and network in the panel.
- Audio: PipeWire sink on the TFA9873 speakers; Mic2 via PipeWire, Mic3 only by direct ALSA.
- Power button blank/wake/lock; screen lock; SSH key-only; `salami-recuperar` recovers a stuck UI.
- ES/EN, rotation fallback, line-icon launcher, OSD, camera preview/capture (needs salami-camera-cphy).
- Verified on mainline 7.3-rc5, Sway 1.12-rc3, Alpine 3.24 (boot_b only); limits: camera colour uncalibrated, portrait only, no calls/SMS.
- The session runs as unprivileged user `salami`; Wi-Fi, power, camera module load and lock-key state go through the small root helper `salamid`/`salami-ctl` (external, contract in docs/SALAMID.md).
- Phone (root): Alpine with Qt6 (g++, moc, pkg-config, Qt6Quick/Gui/Qml), Sway, waybar, swaync, PipeWire, brightnessctl, wvkbd (GPL-3.0, see NOTICE/COPYING) and the patched lisgd. Host: python3 and an SSH key (port 2222; SALAMI_SSH_KEY/PORT/HOST override; the host key is verified by default, see docs/SSH.md). Install: `./validar.sh` then `./instalar.sh D --si`. External pieces: camera tools (salami-camera-cphy), `salami-ssc-accel` for `salami-autorotate`, `salami-app-run` for the optional Landlock app sandbox; `salami-vibra` is built from assets/sensores/salami-vibra.c by ajustes/instalar-ui.sh.

Code MIT; generated wallpapers MIT; third-party headers GPL-3.0; see NOTICE. UI bridge and SSH contracts: docs/BRIDGE.md, docs/SSH.md; host tests in pruebas/.
