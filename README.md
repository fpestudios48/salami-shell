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

- Resident Qt daemon with a small C socket client and `salami-medir` latency meter; native Wi-Fi (ath12k) control; Wi-Fi/battery in the panel.
- Power button blank/wake/lock; screen lock; SSH key-only; `salami-recuperar` recovers a stuck UI.
- Spanish/English interface, safe rotation fallback, line-icon launcher and a tiny OSD for brightness/volume.
- Camera preview, snapshot and MJPEG helpers; capture needs salami-camera-cphy.
- Verified on mainline 7.3-rc5, Sway 1.12-rc3, Alpine 3.24 (boot_b only); limits: camera colour uncalibrated, wvkbd, portrait only, no calls/SMS.

## Layout

- `ajustes/`: Qt6/QML shell, bridge, installer; `scripts/`: state, input, camera, network, UI helpers.
- `variantes/`, `capturas/`, `assets/`, `docs/`: session variants, screenshots, generated wallpapers and notes.

## Install

    ./instalar.sh D --si

Needs SSH to the phone (key on port 2222; SALAMI_SSH_KEY/SALAMI_SSH_PORT/SALAMI_SSH_HOST override). Code MIT; generated wallpapers MIT; see NOTICE.