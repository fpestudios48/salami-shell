# Package manifest

- `README.md`, `LICENSE` (MIT), `NOTICE` (license map for the wallpapers)
- `instalar.sh`, `probar.sh`, `desinstalar.sh` - host-side install/verify/rollback over SSH
- `variantes/A..D` - Sway, waybar, swaync and lisgd configurations
- `waybar/`, `swaync/`, `foot/`, `sway.config`, `lisgd.conf` - shared configuration
- `config/` - host clock-sync helper and user systemd units for the phone
- `scripts/` - shell helpers (environment, state, panel, launcher, gestures, keyboard, Wi-Fi,
  battery, camera, UI meter, recovery and tests)
- `ajustes/` - Qt6/QML `salami-ui` sources: resident `Shell.qml`, C++ bridge, C client, installer
- `docs/` - native Wi-Fi notes, UI audit, alert-slider protocol, notifications and the external-review
  note (MiniMax M4 evaluation + prompt template)
- `assets/`, `capturas/` - wallpaper sources/credits and real device screenshots
- `PROTOTIPO-2026-12-02.md` - prototype log kept as history (Spanish)

Validated on the OnePlus 11 mainline Sway session; the camera view needs the C-PHY kernel.
Wallpaper: Moraine Lake by David Zhang, CC BY-SA 2.0 (see `variantes/D-cristal/assets/CREDITOS.md`).