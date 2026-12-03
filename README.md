# SALAMI shell for Sway

A Sailfish-inspired mobile shell for the OnePlus 11 (salami, SM8550) on mainline Linux.
It provides a resident Qt/QML shell over Sway, a real application launcher, a window switcher,
a photo gallery and camera capture helpers.

## Status

- Resident Qt daemon with Top Menu, Events, Settings, Launcher, Windows and Gallery pages.
- Terminal/browser keyboard wrappers, brightness/volume/Bluetooth helpers and a smoke test.
- Camera preview and snapshot capture depend on `salami-camera-cphy` and its daily kernel.
- Known limits: camera colour/white balance is not calibrated; Squeekboard layouts are absent and
  wvkbd is used; native Wi-Fi works with `salami-red`/`salami-wifi`, calls/SMS are not provided.
  The screen lock needs a root password, set from Settings (swaylock/PAM).

## Layout

- `ajustes/`: Qt6/QML shell, C++ bridge and installer scripts.
- `scripts/`: state, panel, input, camera, network and test helpers.
- `variantes/`, `waybar/`, `swaync/`, `foot/`: Sway session configuration.
- `capturas/`: device screenshots; `assets/`: wallpapers.

## Install

```sh
./instalar.sh D --si
```

Camera capture needs the daily kernel and the tools from `salami-camera-cphy`. Wallpaper: Moraine Lake by
David Zhang, CC BY-SA 2.0; code MIT. See `NOTICE` for the full license map.
