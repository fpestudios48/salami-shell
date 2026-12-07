# Notifications in the SALAMI shell

The shell has its own notifications page instead of the swaync control center. The reasons: the
swaync window covered the screen and stole every touch (so tapping outside could not close it), it
mixed quick-action buttons that belong to Settings/Panel, its timestamps were hard to read on the
dark theme, and swaync 0.12 has no API to list notifications (only counts and state).

## Data

- `salami-avisar "title" "body"` appends to `/run/salami-notifs` (one line per notification:
  `epoch|title|body`, newest first, max 20; `|` and newlines are replaced by spaces). It also writes
  `/run/salami-aviso` for the in-shell toast (title|body|nanoseconds). It no longer sends anything to
  swaync, so its floating toasts cannot cover the page or intercept touches.
- `salami-notifs-quitar <epoch>` removes one entry; `salami-notifs-limpiar` clears the list.
- The Panel badge reads `wc -l < /run/salami-notifs` instead of the swaync count.

## Page

`Eventos.qml` (shell mode `eventos`) renders the list:

- Background: the active wallpaper blurred with QtQuick `MultiEffect` (blur 1.0, saturation 0.55,
  brightness -0.28) plus a dark veil.
- Header: clock and localised date, close button.
- Cards: title, body, time (HH:mm), accent left bar; tapping a card removes it.
- `Limpiar` clears everything; the list refreshes every 1.5 s while visible.
- Tapping outside the cards returns to the Panel; the CloseBar/close button hides the shell.
- Empty state: `Sin notificaciones` with a short explanation.

`salami-notifs-abrir` now just switches the shell to this page (it used to open swaync).

## Tests

- Smoke test checks the page file and the avisar/shot scripts (19 checks).
- Manual flow verified with a virtual pointer: dismiss a card (6→5), Clear (→0), tap outside returns
  to Panel, screenshot toast shows the saved file.
