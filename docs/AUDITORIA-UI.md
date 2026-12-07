# UI audit (2026-12-06)

State of the QML shell after the polish pass done while testing on the OnePlus 11 (SALAMI, Alpine +
sway + Qt6/QML). All items below were checked on the device with screenshots; interactive flows were
driven with a virtual pointer (wlraton) so real touch paths were exercised, not just static pages.

## Pages reviewed

Launcher, Panel, Events, Settings, Personalisation (theme), Developer mode, Wi-Fi, Windows, Clock,
Battery, Gallery, Camera, Lock/rotation banner. Captured in Spanish and English, with turquoise, red
and fuchsia accents.

## Fixed in this pass

- Theme accent reached only some widgets: CircleTile (panel/events circles), Wi-Fi status card,
  network rows, password panel and connect button kept mint. Now all of them take the accent.
- Spacing was inconsistent (14/18/20/22/24/26 px). Headers use 18 px top / 20 px sides, content
  columns 22 px, the bottom bar leaves 46 px and the gallery grid uses the same 22 px.
- Camera and Gallery were missing the t() helper after the translation pass (QML TypeErrors on the
  empty-gallery text and camera warnings).
- English mode was incomplete: battery labels/status/health, camera warnings, empty gallery text,
  gallery counter and "camera (raw)" folder, clock/panel/events dates, launcher app names and the
  orientation banner are translated; switching back to Spanish works.
- Windows: "Close all" stayed visible with no windows; it now hides. The close-all bar was also
  moved so it no longer overlaps the Close bar.
- Settings/Panel honesty: Bluetooth shows "No disponible" (adapter without address because the QCA
  firmware is missing) and Sound shows "Sin salida de audio" when PipeWire has no sink.
- Launcher page icons used to close the window and ask a new daemon for the page (race, desktop
  visible for a moment). Internal pages now switch with puente.mostrar(); keyboard and rotate keep
  the window; external apps still close it.
- Events "Open system notifications" hid the shell first; it now opens the swaync panel over the
  current page and returns to it when the panel closes. Helper capped at 4 s.
- In-shell OSD: salami-avisar writes /run/salami-aviso and the shell shows a themed toast (brightness,
  alert slider actions). swaync-client/gdbus calls are wrapped in timeouts so a hung daemon cannot
  block a key.
- Theme survives a session restart: sway runs "salami-tema aplicar" and Shell.qml validates that the
  versioned wallpaper file exists before using it.
- Keyboard: own wvkbd layout with ntilde and a row of accented vowels in ?123; verified by clicking
  the real keys and reading the UTF-8 bytes in a terminal.

## Interactive flows verified

- Launcher: Settings, Camera, Windows, Panel, Keyboard, Terminal (external app closes the shell),
  and page switching without blackouts.
- Wi-Fi: network list populates, tapping a non-connected network opens the password panel with the
  keyboard, Cancel/Connect work.
- Gallery: thumbnails render (BMPs cached as JPEG), tapping a photo opens the full-screen viewer.
- Events: quick circles (Panel/Settings/Screenshot/Home) and the system-notifications panel.
- Windows: a real foot window was listed, "Cerrar todas" closed it and the page updated to "No hay
  ventanas abiertas" with the button hidden.
- Panel shortcuts: Settings, Screenshot (new PNG), Events, Apps and Camera all open the expected page.
- Settings rows: Rotate screen toggles 180 and back, Keyboard shows/hides the on-screen keyboard,
  Screenshot writes a new PNG to /home/Pictures, Personalisation opens the theme page.
- Theme: red/fuchsia applied live to icons, labels, circles and keyboard specials; persisted across
  a session restart; back to turquoise afterwards.

## Known limitations

- swaync floating notification popups do not render on this compositor/setup (both overlay and top
  layers tried). The control center works, and the shell's own toast covers script feedback.
- PipeWire exposes the ALSA card but no sink (UCM/tplg pending), so volume controls are hidden.
- Alert slider: protocol understood and daemon running, but the three positions are not calibrated
  yet (needs the slider moved through all positions to cluster the values).
- Camera preview needs the camera uncovered to validate exposure/orientation.

## Evidence

Screenshots: `_artifacts/salami-tema-2026-12-06/auditoria/` in the workshop, plus `capturas/` in
this repository.
## Update 2026-12-07 (owner report)

- Wallpaper: theme colours are real (accent halos, no amber mixing) and choosing a colour also
  switches the wallpaper; reload uses a ?tick query because the old versioned-symlink cleanup could
  delete the newest link and QML kept a cached URL. Sway starts on a solid dark background.
- Notifications: the shell has its own page (blurred theme wallpaper via MultiEffect, cards with
  title/body/time, dismiss on tap, Clear, tap outside returns to Panel). No app/settings buttons.
  The local history is fed by salami-avisar (20 entries) and the Panel badge uses it; our scripts no
  longer push to swaync so its floating toasts cannot cover the page or steal touches.
- Keyboard: four rows (number row removed; numbers remain in ?123), 272 px height and the UI dark
  green palette with accent special keys. Rebuilt with wvkbd 0.19.4.
- Camera: flat dark controls instead of glossy gradients, accent shutter ring and a softer shutter
  flash. Preview streams (raw10preview); a uniform grey frame means the lens is covered.
- Anti-flash: dark GTK preference files, dark foot, dark swaync style and solid dark sway background.
- Alert slider: two real positions measured (up d~+84, down d~-78) with a provisional mapping
  (+/-40); the middle position still needs one pass through Settings > Calibrate alert slider.

## Packaging (2026-12-07)

The installer now ships the swaync style template, the GTK dark settings and the theme wallpapers
into /usr/local/share/salami/fondos; variant swaync configs show notifications only.
## Theme matrix (2026-12-07)

Notifications page and keyboard were captured with the red, fuchsia and turquoise themes: card borders,
section labels, keyboard special keys (Enter, ?123, backspace) and the blurred wallpaper follow the
active accent; text and timestamps stay readable in all three.
## Validation 2026-12-07 (after owner actions)

- Camera: with the lens uncovered the preview shows the real scene (JPEG ~54 KB) and the
  "lens covered" hint disappears.
- Session restart (killall sway): the session, theme (fuchsia), UI, keyboard and wallpaper come back
  automatically; smoke test 19/0.
- White-flash detection across a session restart is not possible with grim (the compositor is down
  while the session restarts); it still needs a real reboot and visual confirmation.
- Alert slider: only two value clusters exist (d~+84 and d~-80). A raw unfiltered logger
  (salami-slider-raw, /home/slider-raw.log) is running to find out whether the middle position
  produces samples the daemon discards as invalid.
## White-flash investigation (2026-12-07)

Captured frames with grim while restarting the shell only (compositor alive) and while opening a GTK
app (mousepad): no bright frame appeared (max mean brightness 39/255 for the shell restart, 47/255 for
the app). The shell window already sets a dark clear colour and sway starts with a solid dark
background, so the flash the owner sees at power-on is not produced by the shell page load or by app
windows: it happens before the session, and it can only be confirmed by rebooting and observing.
## Power-on test (2026-12-07)

A framebuffer watcher (assets/diagnostico/salami-flashwatch.c) starts at the beginning of the session
and logs mean screen brightness every 50 ms for two minutes. The phone was force-rebooted; the log has
540 samples over 71 s with min 7.5, max 13.0 and no frame above 80: the shell/session startup is dark,
with no white flash. If the owner still sees a flash at power-on, it happens before the session starts
(initramfs/kernel/panel/bootloader), outside the shell's control.

After the reboot: theme (fuchsia) and the calibrated slider (down_diff=-37, up_diff=44) persist, UI,
keyboard and sway come back, smoke test 19/0. Camera devices need salami-camara-prep (the camera page
calls it) and the preview streams; with the lens covered the page shows the covered-lens hint.
## App-launch flash and camera capture (2026-12-07)

- mpv launch captured frame by frame: no bright frame (max 39/255), like foot and mousepad earlier.
- Camera still capture verified: salami-snapshot produces /home/Pictures/ultima.bmp (1536x2048, about
  9.4 MB) and keeps 16 RAW frames in /home/cam/raw; the autoshot hook also fired. AWB gains are
  computed per capture and only stored in /root/.config/salami/awb.conf when the scene has a sane
  white patch (blanco >= 200), so a covered lens cannot overwrite the profile.
