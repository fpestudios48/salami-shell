# Keyboard

The shell uses wvkbd 0.19.4, rebuilt with a SALAMI layout instead of the stock mobintl one.

## Differences from mobintl

- No Esc/Ctrl/arrow/Tab row: the top row is the number row.
- Bottom row: ?123, comma, space, period, Enter (no Cmp key).
- The asdf row has ntilde as a direct key; the ?123 layer starts with a row of accented
  vowels (a-acute, e-acute, i-acute, o-acute, u-acute, u-diaeresis) and inverted question and
  exclamation marks. They are mapped with keysyms aacute..udiaeresis, questiondown, exclamdown on
  the FK14..FK22 keycodes.
- Special keys take the accent colour from /run/salami-tema (keyboard supervisor).

## Rebuilding

    scripts/build-wvkbd.sh

runs on the phone: it installs the build dependencies (wayland, xkbcommon, pango/cairo), downloads
wvkbd 0.19.4, copies assets/wvkbd/layout.salami.h and config.salami.h, reuses keymap.mobintl.h as
keymap.salami.h and installs /usr/local/bin/wvkbd-salami. The keyboard supervisor prefers
wvkbd-salami and falls back to wvkbd-mobintl.

## Files

- assets/wvkbd/layout.salami.h: key rows and layers (derived from mobintl).
- assets/wvkbd/config.salami.h: schemes and layer order (Full, Special).
- assets/wvkbd/keymap.salami.h: mobintl keymap with FK13..FK22 mapped to ntilde and the accented vowels.
- scripts/salami-kb-supervise: keeps the keyboard alive and applies theme colours.

## Verification

The accents were tested on the device by clicking the real on-screen keys with a virtual pointer
(wlraton) while a terminal logged the bytes: the ?123 row produced UTF-8 for a-acute, e-acute,
i-acute, o-acute, u-acute, u-diaeresis, inverted question and exclamation marks, and the asdf row
produced ntilde. Evidence in _artifacts/salami-tema-2026-12-06/auditoria/teclado-capa-acentos.png.
