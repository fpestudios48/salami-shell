# Alert slider (MXM1120)

The OnePlus 11 alert slider is read through two Magnachip MXM1120 hall sensors on i2c-6:
`0x0d` is the "up" sensor and `0x0c` the "down" sensor (the vendor DTS confirms both addresses;
some units use IST8801 at 0x18/0x19 instead). The vendor modules are `oplus_bsp_mxm_up/down.ko`.

## Protocol

- Init: `reg 0x07 = 0x01`, `reg 0x00 = 0xf0`, `reg 0x01 = 0x80`, `reg 0x08 = 0x40`, then `reg 0x08 = 0x41`.
- Data: `reg 0x10` returns 3 bytes; byte0 bit0 is "valid", bytes1-2 hold a signed 9-bit field value.
- IRQ state: bit7 of `reg 0x01`.
- Detection mode: clear bit7 of `reg 0x01` and set bit0 of `reg 0x00`; thresholds in `reg 0x02..0x05`.
- Position is derived from `d = value_up - value_down`.

## Components

- `assets/sensores/salami-slider.c` - daemon source (build on device: `gcc -O2 -o /home/salami-slider`).
  It initialises both sensors, discards invalid samples, debounces 3 samples, writes
  `/run/salami/slider-state` and `/run/salami/slider-pos`, appends changes to `/home/slider.log`
  and, when `/home/salami/.config/salami/slider.conf` has `up_diff`/`down_diff`, maps top/middle/bottom
  and runs `/usr/local/bin/salami-slider-accion`.
- `scripts/salami-slider-supervise` - keeps the daemon alive; started by sway at session start and a singleton (flock), so a restarted session or a manual launch cannot run two daemons.
- `scripts/salami-slider-calibrar` - guided calibration: toast asks to move the slider through the
  three positions for 20 s, then clusters the samples.
- `scripts/salami-slider-cluster.py` - splits the samples on the two largest gaps (>=12, >=5 samples
  per group), writes the thresholds and lets the supervisor relaunch the daemon.
- `scripts/salami-slider-accion` - top = silent (DND on), middle = vibrate, bottom = ring; shows a
  toast each time (DND calls are time-limited).

## UI

Settings shows an "Alert slider" row with the current position ("sin calibrar" until calibrated) and
a "Calibrar alert slider" row that launches the guided calibration. The Panel does not duplicate it.

## Calibration measured (2026-12-07)

Moved through the three positions with the raw logger running (178 samples):

| Position | d = value_up - value_down | samples |
|----------|---------------------------|---------|
| top      | about +82 (53..89)        | 35      |
| middle   | about +6 (-19..32)        | 56      |
| bottom   | about -79 (-81..-78)      | 87      |

Thresholds written to /home/salami/.config/salami/slider.conf: `down_diff=-37`, `up_diff=44`. The daemon
logged the transitions (d=87 top, d=14 middle, d=-79 bottom), the last action was `sonido` with DND
off, and Settings shows the position (`abajo`). The middle samples arrive with the data-valid bit
cleared, which the daemon now accepts.
## Middle-position samples

The MXM1120 can report the middle position with the data-valid bit (byte0 bit0) cleared. The daemon
no longer discards those samples: the three-sample debounce already removes the noise blips, so the
position is derived from d = value_up - value_down for every stable sample.
