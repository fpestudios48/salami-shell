# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.54.13] - 2026-12-09

### Changed

- Panels: one gesture opens its panel and the next gesture closes it. Notifications and the
  control sheet never stack or replace each other, and closing the shell (Cerrar) resets the
  open page. The resident UI now takes a startup `flock` before listening on the socket, so
  concurrent gestures can no longer spawn a second window with mixed contents.

### Fixed

- Camera: preview and photo rotation now come from the effective output transform
  (`salami-rotacion-foto`), not from the accelerometer bucket. The bucket classified the
  horizontal camera (pitch ~0) as a side pose, so two of the four owner test photos came out
  rotated 90/180 while the preview stayed at -90. Both paths share the new helper.
- AWB: `salami-awb-calibrar` measures with `raw10pipe --black 64 --awb` on the neutral scene
  and `raw10jpg` now applies the calibrated profile (it was ignored: only the preview and the
  BMP converter read it). Without a profile the previous photo behaviour is unchanged.

### Changed

## [2.54.12] - 2026-12-07

### Changed

- Stills are saved as a rotated JPEG (`ultima.jpg`, about 1.9 MB at 1536x2048) instead of a 37 MB
  BMP. Qt decodes it directly, so the gallery no longer needs to build thumbnails for camera shots.
  `SALAMI_KEEP_BMP=1` keeps the calibrated BMP as well, for editing.

### Fixed

- The camera page shows the JPEG when it exists and falls back to the BMP.
## [2.54.11] - 2026-12-07

### Added

- Camera: manual focus slider over the preview (0x00 near, 0x60 far). The sensor has no
  autofocus in the preview pipeline, but the VCM answers over I2C while it is streaming; the page
  now writes the position with `salami-foco`, which also leaves actuator standby first.
- GlassSlider: a tap now sets the value too, so every slider works with a finger without dragging.

### Fixed

- `scripts/salami-foco` was only on the phone; it is in the repository now.
## [2.54.10] - 2026-12-07

### Added

- `salami-foto` runs a contrast autofocus sweep (`afavg`) and applies the chosen VCM position
  inside the capture stream; without scene contrast it warns and shoots as before.

### Changed

- `salami-foto` converts with the calibrated `raw10pipe` pipeline instead of `raw10bmp`.
- Measured on the same scene: centre Laplacian variance 1.07 -> 1.66.
## [2.54.9] - 2026-12-07

### Added

- Bluetooth page: adapter state, a scan button that lists the devices around (name and MAC) and
  one tap to pair, trust and connect (`salami-bt-dispositivos`, `salami-bt-conectar`).

### Fixed

- Settings and the Panel showed "Bluetooth unavailable" although the wcn7850 adapter was working:
  they checked `/sys/class/bluetooth/hci0/address`, a file this kernel does not expose. They now
  check that `/sys/class/bluetooth/hci0` exists.
## [2.54.8] - 2026-12-07

### Fixed

- Audio: PipeWire listed the ALSA card but created no sink, so Settings said "no audio output"
  and nothing could play. WirePlumber was starting before the card and the WCD938x codec were
  ready and kept the device without a profile. `salami-audio asegurar` runs five seconds after
  the session starts and relaunches WirePlumber until a sink exists; volume and mute work again.

## [2.54.7] - 2026-12-07

### Fixed

- `/tmp` (512 MB tmpfs) filled up and the display controller stalled (`msm_dpu: preemption
  timed out`), which froze the whole session. `salami-snapshot` now refuses to capture below
  64 MB free and raises a notice; `salami-limpieza` sweeps the camera temporaries by name.

## [2.54.6] - 2026-12-07

### Changed

- Camera stills use the calibrated `raw10pipe` pipeline by default (white balance, auto exposure,
  denoise and the module tone curve). The binary was missing from `/usr/local/bin`, so every still
  fell back to `raw10bmp` and came out green (G/R 1.55 -> 1.19 on the same RAW).
- `gtk-single-click=true` in the GTK settings, matching libfm: one tap opens items.

## [2.54.5] - 2026-12-07

### Fixed

- Desktop wallpaper: `sway.config` painted a flat `#030b08` instead of the theme wallpaper since
  ce0e324. It follows the theme again (`salami-tema` reloads swaybg on colour change).
- Window switcher: one finger swiping up from the bottom edge (was two), distance M so in-app
  scrolling still works. Applied to the root gesture map and to variants B, C and D.
- File manager: libfm `single_click=1` ships in `config/libfm/libfm.conf` so one tap opens folders.

## [2.54.4] - 2026-12-07

### Added

- `docs/TANDA-2026-12-07.md`: status of the seven owner issues with the on-device evidence.

## [2.54.3] - 2026-12-07

### Changed

- Validated mpv launching without a bright frame and the camera still capture (BMP plus RAW).

## [2.54.2] - 2026-12-07

### Added

- `salami-flashwatch`: framebuffer watcher at session start that logs mean brightness every 50 ms
  for two minutes, to settle the power-on white flash question.

## [2.54.1] - 2026-12-07

### Changed

- Recorded the white-flash investigation: no bright frame in the shell, foot, mousepad or mpv.

## [2.54.0] - 2026-12-07

### Changed

- Alert slider calibrated from 178 raw samples: top d=+82, middle d=+6, bottom d=-79; thresholds
  `down_diff=-37` / `up_diff=44`.

## [2.53.7] - 2026-12-07

### Fixed

- The slider accepts middle-position samples when the valid bit is clear.

## [2.53.6] - 2026-12-07

### Changed

- Recorded the post-owner validation: camera, session restart and the raw slider capture.

## [2.53.5] - 2026-12-07

### Changed

- Verified notifications and the keyboard across the three themes.

## [2.53.4] - 2026-12-07

### Added

- `docs/NOTIFICACIONES.md` and `docs/REVISION-EXTERNA.md` (notification pipeline, MiniMax M4 review).

## [2.53.3] - 2026-12-07

### Added

- The camera page warns when the lens looks covered; the smoke test is extended.

## [2.53.2] - 2026-12-07

### Added

- A toast with the file name when a screenshot is saved from Panel or Settings.

## [2.53.1] - 2026-12-07

### Changed

- Packaged the new theme, notifications and dark defaults for deployment.

## [2.53.0] - 2026-12-07

### Changed

- Four-row themed keyboard (numbers in ?123, 272 px), flat camera controls without glossy
  gradients and dark defaults for the bundled applications.

## [2.52.0] - 2026-12-07

### Added

- Real theme wallpapers (accent halos, one image per colour) and a native notifications page with
  blurred wallpaper, cards, dismiss and Clear.

## [2.51.2] - 2026-12-07

### Changed

- The smoke test covers the alert slider and the theme.

## [2.51.1] - 2026-12-07

### Fixed

- The slider supervisor is a singleton: no duplicated daemons after a session restart.

## [2.51.0] - 2026-12-07

### Added

- Alert slider supervised with a guided calibration page.

## [2.50.0] - 2026-12-07

### Fixed

- Spanish accents across the UI and the stale toast shown when the UI starts.

## [2.49.0] - 2026-12-07

### Added

- `docs/AUDITORIA-UI.md` with the UI audit notes; "Close all" hides when there are no windows.

## [2.48.0] - 2026-12-07

### Changed

- The Panel Bluetooth circle is dimmed when the controller is unusable and the missing audio sink
  is stated honestly instead of pretending to work.

## [2.47.0] - 2026-12-07

### Changed

- System notifications open over the shell and DND is reset at session start.

## [2.46.0] - 2026-12-07

### Changed

- Internal launcher pages open inside the window instead of closing and reopening it.

## [2.45.0] - 2026-12-07

### Added

- In-shell OSD for brightness, volume and the slider; slider actions no longer block.

## [2.44.0] - 2026-12-07

### Fixed

- Unified page margins and a missing translation call in the camera and gallery pages.

## [2.43.0] - 2026-12-07

### Added

- Alert slider mapping to silence, vibration and sound.

## [2.42.0] - 2026-12-07

### Added

- Complete English translation of the shell.

## [2.41.0] - 2026-12-07

### Changed

- Every widget follows the theme accent colour.

## [2.40.1] - 2026-12-07

### Fixed

- The Wi-Fi list became reliable and the sound section stopped claiming an output that did not exist.

## [2.40.0] - 2026-12-07

### Fixed

- Gallery thumbnails, wallpaper restore and the Bluetooth row.

## [2.39.0] - 2026-12-06

### Added

- Colour themes with generated wallpapers, a developer page and a native Wi-Fi settings page
  replacing the wofi selector; launcher favourites with long-press; a notifications panel;
  manual 180 degree rotation; a rebuilt wvkbd with accented keys and a number row; camera pipeline
  options (vendor CCM, LSC and tone curve) and a DNG next to every kept RAW.


## [2.38.0] - 2026-12-06

### Added

- Own wvkbd build (wvkbd-salami) with a SALAMI layout: numbers row, qwerty, asdf, shift row and a
  bottom row with ?123 / comma / space / period / Enter. The Esc/Ctrl/arrow/Tab row and the Cmp
  key are gone; special keys follow the accent colour. Built from upstream wvkbd 0.19.4 with
  assets/wvkbd/layout.salami.h and config.salami.h (scripts/build-wvkbd.sh).
- Keyboard scripts (toggle, gestures, panel, events, state) now target wvkbd-salami.

## [2.37.0] - 2026-12-06

### Added

- Settings -> Personalisation: accent colour (turquoise, red, fuchsia) and wallpaper. The accent
  is polled from /run/salami-tema and injected into every resident page, so icons, sliders,
  section labels and the keyboard follow the chosen colour without restarting the UI. Wallpapers
  are generated with the same composition in each colour (assets/generar-fondo-tema.py) and
  swapped with a versioned symlink so QML reloads them.
- salami-tema helper (estado, color, fondo) stores the choice in /root/.config/salami/tema.
- Developer mode page (Settings -> Advanced): SSH address, USB/Wi-Fi IPs, kernel, uptime,
  terminal and interface restart. This kernel has no adb (USB is NCM + SSH), and the page says so.

### Changed

- Settings now has a Personalisation entry under Display and an Advanced section with Terminal
  and Developer mode.

## [2.36.0] - 2026-12-06

### Fixed

- The camera page no longer flashes white when it is opened: the shutter overlay animated its
  opacity from 0.55 to 0 on creation. It is now an explicit animation that only runs when the
  shutter button is pressed.
- Wi-Fi failures are reported honestly. The connect helper retries DHCP for up to 10 more seconds
  when the station associates without an IP and prints a `sin-ip` marker; the page then says the
  network is associated but still waiting for DHCP (the password looks correct) instead of
  blaming the password.

## [2.35.1] - 2026-12-06

### Fixed

- The orientation warning no longer overlaps the shell content: the banner reserves its height and
  the scaled portrait canvas is laid out below it, so the close button, the clock and the first row
  of icons stay fully visible while the shell returns to portrait.

## [2.35.0] - 2026-12-06

### Fixed

- Landscape no longer breaks the shell layout. Pages derive their scale from the surface width
  (`esc = width / 432`), so at 90/270 every page was magnified and widgets overlapped or fell off
  the screen. The shell now keeps the portrait design (432x964) at a uniform scale, centred in the
  panel, whenever the output is landscape.
- The unsupported-orientation warning is a non-blocking top banner instead of a full-screen modal
  that swallowed input; taps keep working and the shell returns to portrait after 1.6 s.

## [2.34.0] - 2026-12-05

### Added

- Manual rotation: Settings -> Rotate screen and the launcher entry `Rotar` toggle between
  normal and flipped 180 degrees (`salami-rotar invertir`). The choice is stored in
  `/root/.config/salami/rotacion` and restored at login; landscape keeps the existing
  one-step escape.
- `docs/ROTACION.md`: what works and why automatic rotation is not possible yet (the IMU is
  behind the Qualcomm Sensor Core, which mainline does not boot).

## [2.33.0] - 2026-12-05

### Added

- Native Wi-Fi page (`ajustes/WiFi.qml`, tag v2.33): resident page inside the shell with the
  network list sorted by signal (security, band and dBm per row), on-screen password field and
  the connection result in the same page. Settings -> Connections -> WiFi opens it.
- `salami-wifi redes` (one line per network: signal, SSID, security, band) and
  `salami-wifi connect-open` for networks without a passphrase.
- `salami-wifi-redes`: scans outside the UI thread and writes `/run/salami-redes` atomically;
  `WiFi.qml` polls that file instead of blocking on `iw scan`.
- Wi-Fi autostart at session login when `/root/.config/wpa_supplicant.conf` has saved networks.

### Fixed

- Reconnecting to the same SSID replaces its stored `network={}` block, so a mistyped
  passphrase can be corrected; previously the first (wrong) PSK was kept forever.
- `salami-red`: real pixel sizes for wofi (it rejects percentages: `92%` was read as 92 px, so
  the window came out 92x70 px), and a correct `flock` single instance (the old guard fell
  through when another instance was alive).

### Changed

- The Ajustes WiFi row shows the current SSID and no longer hides the shell to launch a
  separate selector.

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
