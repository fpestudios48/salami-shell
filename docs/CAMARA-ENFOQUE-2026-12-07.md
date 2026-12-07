# Autofocus and colour on the still path, 2026-12-07

## What changed

`salami-foto` (the path used when there is no preview) now:

1. Runs a contrast autofocus sweep with `afavg` over the VCM (0x08..0x58, step 0x08, three
   averaged frames per position) and keeps the position with the highest gradient metric.
2. Releases the actuator standby (`0x02=0x00`) and writes the chosen position from inside the
   capture stream, which is the only moment the actuator is powered.
3. Captures the RAW as before and converts it with the calibrated `raw10pipe` pipeline
   (`--awb --ae --denoise 10` plus the module tone curve) instead of the green `raw10bmp`.

If the scene has no contrast the sweep reports `sin_contraste`, no position is applied and the
still is taken exactly as before: a photo never fails because of the autofocus.

## Measured

- Actuator reachable at I2C address 0x0c on bus 0: `0x02` reads 0x00 after leaving standby and
  `0x84` returns the DAC code (0x30), so the lens reacts.
- Sweep on a low-contrast scene (bright window): stability 0.52-0.81, prominence 1.01,
  `aviso=sin_contraste`; the script correctly falls back.
- Same scene, same light: Laplacian variance in the centre crop went from **1.07 to 1.66**
  (+55%) with the new path.
- Cost: a still takes about 39 s with the sweep and 5 s without it (`SALAMI_AF=0`).

## Still open

- Colour: the white-balance calibration needs a matte white wall; the CCM and LSC files from
  `datos-camara` do not fit this binning mode and stay out.
- Quality: the sensor runs in 2x2 binning with a compressed response, so detail is limited by the
  pipeline and the reconstructed mode table, not by the JPEG/BMP step.

## Exposure experiment (2026-12-07, negative result)

The still RAW arrives very dark: `raw10pipe --stats` reports p99.9 = 67/1023 with the exposure
control already at its 3430 maximum, so the pipeline has to amplify about 15x and everything
looks noisy and flat.

Raising `vertical_blanking` to 15000 moves the exposure ceiling to 18050 and lifts the signal to
p99.9 = 92/1023 (+37%). `analogue_gain` does nothing (92.8 -> 93.6 with gain 256 -> 978), which
confirms the reconstructed mode table.

Measured on a flat scene, same framing, with the final BMP:

| Setting | mean | noise (std) | p1-p99 |
|---|---|---|---|
| exposure 3430, vblank 380 | 176.0 | **1.41** | 175-178 |
| exposure 18050, vblank 15000 | 178.6 | **3.57** | 176-189 |

More exposure gives a little more range but clearly more noise in the output, so it stays off by
default (`SALAMI_VBLANK=15000` enables it for experiments). The ceiling is the sensor mode, not a
setting: a real fix needs the vendor's binned mode table.


## Preview rate (measured)

The preview writes a 1024x768 JPEG to /tmp/salami-preview.jpg and keeps a steady 12 fps
(60 frame changes in 5 s, measured with nanosecond mtimes), twice in a row. Changing the divisor
passed to raw10preview does not help (1 and 4 give 12 fps, 2 gives 4), so the ceiling is the
RAW10 to JPEG conversion, not the argument. Not worth touching without the vendor mode table.

## Does the manual white-balance profile still matter? (measured 2026-12-07)

An `awb.conf` used to override the automatic balance in `raw10bmp`. With the calibrated
`raw10pipe` pipeline in place the profile is **not read at all**:

```
$ rm awb.conf; raw10pipe raw out.bmp --awb --ae   -> md5 1a1973905d0a88caca16354844d6245d
$ echo kr=2.341 kb=1.617 > awb.conf; (same)      -> md5 1a1973905d0a88caca16354844d6245d
$ raw10bmp raw out.bmp (fallback) without profile -> md5 55aa06708778896db5684fbc0aec5cda
$ raw10bmp raw out.bmp (fallback) with profile    -> md5 d443560865ed123b09dcb776f156f901
```

So a still does **not** need a manual calibration any more: `--awb` estimates the balance per
capture. The profile only touches the fallback path and stays as an optional corrective, labelled
as such in Settings.
