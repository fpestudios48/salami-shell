# salami-ui bridge contract

`ajustes/main.cpp` no longer runs `/bin/sh -c`. QML calls a fixed order id with
typed arguments; `ajustes/ordenes.h` validates the id and every argument and
returns a program plus an argv list. `QProcess` receives the list already
separated, so no QML value becomes shell text.

## QML API

    puente.orden(id, [args])          // detached; false if rejected/missing
    puente.ordenSync(id, [args])      // stdout, hard 750 ms cap
    puente.ordenAsync(id, [args], fn) // stdout through callback, 5 s cap
    puente.leer(path)                 // allowlisted, regular file, <= 256 KiB
    puente.existe(path)               // allowlisted stat only
    puente.wifiConectar(ssid, key)    // key by stdin; never in argv or a shell

Order ids cover the whole UI: `brillo`, `volumen`, `volumen-estado`, `wifi-estado`,
`wifi-redes`, `refresco-*`, `rotar`, `autorrotar`, `teclado`, `avisar`, `clave-*`,
`idioma-reiniciar`, `recuperar`, `terminal`, `shot`, `slider-calibrar`,
`awb-calibrar`, `tema`, `bt*`, `foco`, `cam-preview`, `camara-prep`, `snapshot`,
`rotacion-foto`, `cam-dev`, `video-info`, `video-grabar`, `fotos-list`,
`video-play`, `apps`, `app`, `favorito`, `ventanas-list`, `ventana-*`,
`notifs-*`, `foto-rotar`, `cerrar-swaync` and `vibra`. Free-form ids, extra
arguments and invalid values (non-integer brightness, a bad MAC, a `.desktop`
name with `;`, a window id that is not a positive integer, a path outside
`/home` or `/run/media`, ...) are rejected before `QProcess` starts.

`app` is the launcher path: `/run/salami/apps` stores `argv0<TAB>argv1...` in its
fourth field and `Launcher.qml` calls `orden("app", argv)`. The only allowed
programs are `salami-ui`, `salami-terminal`, `salami-ventanas`, `salami-panel`,
`salami-teclado`, `salami-navegador`, `salami-rotar` and `gtk-launch` (with a
validated `*.desktop` basename). Anything else in `/run/salami/apps` is ignored.

## Socket contract

`/run/user/<uid>/salami-ui` (0700 runtime directory, socket created with
`QLocalServer::UserAccessOption`):

- the daemon checks `SO_PEERCRED` on every connection and only accepts the same
  uid (`root` in the current session); other uids are closed without reading;
- reads are event-driven (`readyRead`), never `waitForReadyRead`;
- the message is at most 4096 bytes; the mode is at most 32 bytes and must be
  one of `ajustes`, `launcher`, `camara`, `reloj`, `bateria`, `panel`, `eventos`,
  `ventanas`, `galeria`, `wifi`, `bluetooth`, `tema`, `dev`;
- a client that connects and sends nothing is disconnected after 1 s.

`puente.leer` only accepts `/run/salami/*` (flat names), `/home/salami/.config/salami/*`,
the battery attributes under `/sys/class/power_supply/qcom-battmgr-bat/` and
`/etc/alpine-release`, rejects `..`/symlinks and returns empty above 256 KiB.

## Host tests

    g++ -std=c++17 -fPIC -Iajustes pruebas/test-router.cpp -o /tmp/salami-test-router \
        $(pkg-config --cflags --libs Qt6Core) && /tmp/salami-test-router
    sh pruebas/test-scripts.sh

They cover valid order/argv pairs, shell metacharacters and traversal in every
data path, malicious `/run/salami/apps` lines, malformed window ids, forbidden
`leer` paths and SSID/MAC validation without executing a shell or touching the
phone.
