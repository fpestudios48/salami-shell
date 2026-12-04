# SALAMI shell for Sway

A Sailfish-inspired mobile shell for the OnePlus 11 (salami, SM8550) on mainline Linux:
a resident Qt/QML shell over Sway with launcher, window switcher, gallery, camera helpers,
control sheet, events, settings and a screen lock.

## Status

- Resident Qt daemon: one window keeps the QML pages loaded (no reload on switch).
- Native Wi-Fi control (ath12k) with scan/connect/autostart; Wi-Fi and battery in the panel.
- Power button blank/wake/lock; screen lock via swaylock; SSH password logins disabled.
- UI commands over a small C client; `salami-medir` measures fluidity and page-load time.
- `salami-recuperar` recovers the UI from a stuck state; rotation falls back to normal safely.
- Camera preview, snapshot and MJPEG video helpers; capture needs salami-camera-cphy.
- Verified on mainline 7.3-rc5, Sway 1.12-rc3 and Alpine 3.24 (boot_b only).
- Known limits: camera colour uncalibrated; wvkbd instead of Squeekboard; portrait only;
  no calls/SMS.

## Layout

- `ajustes/`: Qt6/QML shell, C++/C bridge and installer.
- `scripts/`: state, panel, input, camera, network, battery, UI meter and test helpers.
- `variantes/`, `waybar/`, `swaync/`, `foot/`, `config/`: Sway session and phone services.
- `capturas/`: screenshots; `assets/`: wallpapers; `docs/`: notes.

## Install

    ./instalar.sh D --si

Needs SSH to the phone (key on port 2222; SALAMI_SSH_KEY/SALAMI_SSH_PORT/SALAMI_SSH_HOST override). Code MIT, wallpaper CC BY-SA 2.0; see NOTICE.
