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
- Audio: PipeWire gets a sink at session start (volume, mute); the card only exposes the headphone profile.
- Power button blank/wake/lock; screen lock; SSH key-only; `salami-recuperar` recovers a stuck UI.
- ES/EN, safe rotation fallback, line-icon launcher, OSD for brightness/volume, camera preview and capture (needs salami-camera-cphy).
- Verified on mainline 7.3-rc5, Sway 1.12-rc3, Alpine 3.24 (boot_b only); limits: camera colour uncalibrated, portrait only, no calls/SMS.

## Layout

- `ajustes/` Qt6/QML shell and bridge; `scripts/` state, input, camera, network and UI helpers; `variantes/`, `capturas/`, `assets/`, `docs/` session variants, screenshots, wallpapers and notes.

## Install

    ./instalar.sh D --si

Needs SSH to the phone (key on port 2222; SALAMI_SSH_KEY/SALAMI_SSH_PORT/SALAMI_SSH_HOST override). Code MIT; generated wallpapers MIT; see NOTICE.