# Gestures on the touchscreen

The shell maps edge swipes with [lisgd](https://git.sr.ht/~mil/lisgd) 0.4.0. Two device-specific
details matter on the OnePlus 11 (SM8550, mainline):

1. **The touchscreen is not `/dev/input/eventN` for ever.** Event numbers move between boots; on
   this device `event2` can be the PMIC power key. `salami-gestos` finds the panel through
   `/dev/input/by-path/platform-a90000.i2c-event` (or scans `/sys/class/input/event*/device/name` for
   "touch").
2. **libinput reports device units, not pixels.** The Synaptics panel reports
   `ABS_MT_POSITION_X/Y` up to 5759x12863. lisgd needs `-w 5759 -h 12863` (overridable with
   `SALAMI_GESTOS_W/H`), and its stock edge zones (50 units, about one physical pixel here) are
   unusable. The patch in `patches/lisgd-bordes-fraccion.patch` computes the edge zones as 8 % of the
   width and 5 % of the height of that geometry.

## Build and install the patched lisgd

```sh
curl -LO https://git.sr.ht/~mil/lisgd/archive/0.4.0.tar.gz      # or a distribution source
tar xzf 0.4.0.tar.gz && cd lisgd-0.4.0
patch -p0 < /path/to/lisgd-bordes-fraccion.patch
make WITHOUT_X11=1
install -m 755 lisgd /usr/local/bin/lisgd
```

`/usr/local/bin/lisgd` takes precedence over the packaged `/usr/bin/lisgd`; delete it to fall back to
the stock daemon (gestures will then need much larger edge zones or a different map).

## Tuning

- `SALAMI_GESTOS_T` (default 300): minimum swipe distance in device units (~28 physical px).
- `SALAMI_GESTOS_ORIENTACION` (0-3): lisgd `-o` rotation offset.
- `SALAMI_GESTOS_DEBUG=1`: adds `-v` and logs distance/angle to `/tmp/lisgd.log`.

Edge zones are checked at touch-down and touch-up; the first matching gesture in
`/home/salami/.config/salami/lisgd.conf` wins, so specific corners go before edges.
