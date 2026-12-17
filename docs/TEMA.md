# Theme and wallpaper

The shell ships three colour themes: turquoise (default), red and fuchsia. Each one changes the
accent used by icons, sliders, section labels, active rows and the on-screen keyboard, and swaps
the wallpaper for the same composition generated in that colour.

## How it works

- Settings -> Personalisation (ajustes/Tema.qml) shows three accent swatches and three wallpaper
  thumbnails.
- Tapping one calls "salami-tema color <id>" or "salami-tema fondo <id>".
- salami-tema stores color= and fondo= in /home/salami/.config/salami/tema, writes the accent hex to
  /run/salami/tema, points fondo-ui.png at the chosen wallpaper and creates a versioned symlink
  fondo-ui-<tick>.png so QML reloads the image without a restart.
- Shell.qml polls /run/salami/tema and /run/salami/fondo-tick and injects the accent and the
  wallpaper URL into every page through shell.inyectar().
- salami-tema regenerates the swaync stylesheet, the waybar stylesheet (from
  `waybar-style.css.in`, reloaded with SIGUSR2) and the brightness/volume OSD (wob) with the
  active accent and its derived dark tint, so no surface keeps the previous colour.
- The keyboard supervisor reads /run/salami/tema and tints its special-key text with the accent;
  salami-tema restarts wvkbd so the change is visible immediately.
- At session start sway runs "salami-tema aplicar": it recreates the versioned wallpaper symlink
  and /run/salami/tema so a stale /run after a session restart never leaves pages pointing at a
  missing image. Shell.qml also checks that the versioned file exists and falls back to fondo-ui.png.

## Regenerating the wallpapers

    python3 assets/generar-fondo-tema.py variantes/D-cristal/assets/tema

writes fondo-turquesa.png, fondo-rojo.png and fondo-fucsia.png (1080x2412, same gradient, halos
and arc as the original). All three light spots and the arc use the accent colour of the theme
(the bottom-left spot used to be fixed amber and looked greenish on the cool themes).
