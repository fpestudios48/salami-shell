# Package manifest

- `README.md`, `LICENSE` (MIT), `NOTICE` (license map), `COPYING` (GPL-3.0, wvkbd headers)
- `instalar.sh`, `probar.sh`, `desinstalar.sh` — host-side install/verify/rollback over SSH
- `sway.config`, `waybar/`, `swaync/`, `wofi/`, `foot/`, `wob/`, `swaylock/`, `lisgd.conf` — session config
- `variantes/` — B/C/D session variants; D is the approved look and its `sway.config` mirrors the root one
- `config/` — GTK/libfm helpers
- `scripts/` — shell helpers (environment, state, panel, launcher, gestures, keyboard, Wi-Fi,
  Bluetooth, battery, audio, camera, video, UI meter, recovery, autorotation, photo retention and tests)
- `ajustes/` — Qt6/QML `salami-ui` sources: resident `Shell.qml`, C++ bridge + `ordenes.h` allowlist router, C client, installer
- `docs/` — notes (audio, camera, Wi-Fi, UI, notifications, gestures, rotation, theme, keyboard, slider, bridge and SSH contracts)
- `assets/`, `capturas/` — wallpapers and credits, wvkbd-derived headers (GPL-3.0), sensor sources, device screenshots
- `pruebas/` — host-only router and script negative tests
