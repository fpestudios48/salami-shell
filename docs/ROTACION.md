# Manual rotation

The shell is portrait-only on purpose: all pages are laid out for a 432 px wide column, and
the camera pipeline and touch gestures assume that orientation.

## What works

- Settings -> Rotate screen toggles the output between **normal** and **flipped 180 degrees**.
  It stores the choice in `/root/.config/salami/rotacion`; `salami-rotar aplicar` (run by
  Sway at login) restores it, and it never starts in landscape.
- The launcher entry `Rotar` does the same (`salami-rotar invertir`).
- With the panel in DPMS off the transform is accepted but not applied, so `salami-rotar`
  wakes the output first and verifies the resulting transform.
- If the display ends up in landscape (90/270), one `salami-rotar` call returns to portrait;
  `Shell.qml` also rotates back on its own instead of trapping the user.
- In landscape the portrait design is scaled uniformly and centred (no stretching, no overlapping
  widgets) and the warning is a non-blocking banner, so the shell stays usable while it returns to
  portrait. `salami-rotar forzar` keeps landscape on purpose (marker
  `/run/salami-horizontal-permitido`) to inspect that scaled layout.

## Why there is no automatic rotation

Automatic rotation needs an accelerometer. On this device the IMU is managed by the Qualcomm
Sensor Core (SSC) and mainline does not boot that subsystem: the kernel exposes no IIO device
and the QMI service `SSC` (0x190) is not present on the QRTR bus. `salami-rotar` therefore
stays manual until the sensor core is brought up.
