# Rotation

The shell keeps its portrait design (432 px column) in both orientations; horizontal uses a
uniformly scaled, centered canvas. Rotation is owned by `salami-rotar` (actuator) and
`salami-autorotate` (policy from the accelerometer); the shell never forces a return to portrait.

## Commands

- `salami-rotar estado`: saved rotation, effective output transform, whether the autorotate is
  present, and the age of the manual override. Format:
  `guardada=N (ANG) efectiva=TRANSFORM auto=si|no manual=no|si Ns`.
- `salami-rotar fijar 0|1|2|3`: set an exact rotation; silent; used by `salami-autorotate`; it
  does not arm the manual override.
- `salami-rotar normal|180|invertir`: manual user actions. They save the rotation in
  `/home/salami/.config/salami/rotacion` (mirrored to `/etc/salami-rotation`), notify, and write
  `/run/salami/rotacion-manual` so the autorotate leaves the user's choice alone for
  `SALAMI_MANUAL_TTL` (600 s).
- `salami-rotar forzar`: cycle 0->1->2->3 for tests (includes horizontal).
- `salami-rotar aplicar`: restore the saved rotation at session start; it never starts in
  landscape (1|3 -> 0).
- `salami-rotar` with no argument: escape from landscape to portrait; in portrait it reports
  that horizontal rotation is not offered.

## Why the shell no longer auto-returns

Leaving portrait is only possible through the automatic rotation in its test mode
(`SALAMI_AUTOROTATE_HORIZONTAL=1` for `salami-autorotate`) or an explicit `forzar`. The shell
therefore must not call `salami-rotar normal` on a timer: when the window was still laid out
landscape after the output had returned to portrait, that call created a manual override and
blocked the autorotate for ten minutes (observed 2026-12-16). The timer, the orientation warning
and the `/run/salami/horizontal-permitido` marker were removed on 2026-12-16; the UI simply shows
its scaled canvas in landscape and stays there.

## Accelerometer and autorotate

The SSC stack (QRTR 0x190, libssc, `salami-ssc-accel`) provides the "up" vector in
`/run/salami/accel`. `salami-autorotate` applies 0/90/180/270 with hysteresis (8 samples, 12 for
180) from the axis map `/etc/salami-ssc-mapa` (`x y z` since 2026-12-16). Flat positions keep the
last orientation. Vertical normal is 0, top edge to the right is 270, top edge to the left is 90,
upside down is 180.
