# Package manifest

- `README.md`, `LICENSE` (MIT)
- `instalar.sh`, `probar.sh`, `desinstalar.sh` - host-side install/verify/rollback over SSH
- `variantes/A..D` - Sway, waybar, swaync and lisgd configurations
- `waybar/`, `swaync/`, `foot/`, `sway.config`, `lisgd.conf` - shared configuration
- `scripts/` - shell helpers (environment, launcher, gestures, keyboard, battery, etc.)
- `ajustes/` - Qt6/QML `salami-ui` sources and installer (`instalar-ui.sh`)
- `assets/`, `capturas/` - wallpaper sources/credits and real device screenshots

Validated on the OnePlus 11 mainline Sway session; the camera view needs the C-PHY kernel.
Wallpaper: Moraine Lake by David Zhang, CC BY-SA 2.0 (see `variantes/D-cristal/assets/CREDITOS.md`).
- `config/`: host clock-sync helper and user systemd units for the phone.
