# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.4.0] - 2026-12-04

### Changed

- Wallpaper: rendered at native resolution with float math, 4x-supersampled arc, +-0.5 LSB
  dithering and lossless PNG for the QML background; no grain or colour banding blocks. The QML
  pages now use `fondo-ui.png` (1080x2412) instead of the half-resolution JPEG.

## [2.3.0] - 2026-12-04

### Added

- Launcher with linear stroke icons drawn in QML (no icon assets, no third-party art) instead of
  large squares with initials.
- Spanish/English interface: `Ajustes` → `Idioma / Language`, stored in
  `/root/.config/salami/idioma`; the UI restarts to apply it.
- Power-key daemon (`salami-encendido`) independent from Sway bindings, with debounce in
  `salami-power`, so the button wakes the panel even if the compositor binding fails.
- Styled wob OSD (small dark bar with the mint accent) and longer idle timeouts (dim 3 min,
  panel off 5 min, lock 10 min).

### Fixed

- Duplicate/stale wob readers produced delayed, full-width white OSD bars; the session now starts a
  single reader with `wob -c /root/.config/wob/wob.ini`.
- Writing to the OSD FIFO with no reader could block the brightness/volume keys.

## [2.2.0] - 2026-12-04

### Fixed

- Wake from idle could leave the screen black: the idle handler saved the already-dimmed
  brightness (as low as 20/2047) and the power button turned the panel on without restoring it.
  Brightness save/restore now keeps a 25% floor, relative changes stop at 5%, and the power button
  restores brightness when waking.

## [2.1.0] - 2026-12-04

### Changed

- Original minimalist wallpaper, generated procedurally (`assets/generar-fondo-minimal.py`); no
  third-party images. The old CC BY-SA lake crop is only in revisions up to v0.2.0.

### Fixed

- Gestures after the wallpaper refresh keep working; no code change needed.

## [2.0.0] - 2026-12-04

### Fixed

- Gestures: lisgd listened to a fixed `/dev/input/eventN` that can be the power key on some boots,
  and used 50-unit edge zones in a coordinate space of 5759x12863 device units. It now finds the
  touchscreen by `by-path`, passes the real geometry and uses a patched lisgd with proportional edge
  zones (`patches/lisgd-bordes-fraccion.patch`, see `docs/GESTOS.md`).

## [0.2.0] - 2026-12-04

### Added

- Resident Qt shell: a single window keeps the QML pages loaded (new `Shell.qml`) instead of
  reloading them on every switch.
- `salami-medir`: repeatable UI fluidity meter with page-load timing.
- Small C client (`ajustes/cliente.c`) that sends UI commands over the shell socket.
- `salami-recuperar`: a way out of a stuck UI; safe rotation that falls back to normal.
- Native Wi-Fi control (ath12k): `salami-wifi` scan/connect/disconnect/autostart, wired into
  the shell.
- Wi-Fi and battery status in the control panel.
- Resident shell supervisor, session-start launcher and a persistent state service.
- Screen lock (swaylock) with a root-password step in Settings; SSH password logins disabled.
- Power-button handling: blank, wake and lock when a key is set.
- Battery soak tool and suspend-risk documentation.
- License map for the CC BY-SA wallpapers (`NOTICE`).
- `docs/WIFI.md`: native Wi-Fi path validated on hardware.

### Changed

- Shell socket moved to `XDG_RUNTIME_DIR`.
- Environment preamble compacted; the installer and OSD are safer and idempotent.
- Smoke test refreshed for the current system.

### Fixed

- `salami-rotar` used an invalid Sway `transform 0`; rotation now applies `normal` safely and
  warns when landscape is not supported.

## [0.1.0] - 2026-12-03

### Added

- Initial public release: Qt/QML shell, Sway/waybar/swaync/foot/wofi/lisgd variants, launcher,
  window switcher, gallery, camera helpers, screenshots and the SSH installer.

[0.2.0]: https://github.com/fpestudios48/salami-shell/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/fpestudios48/salami-shell/releases/tag/v0.1.0
