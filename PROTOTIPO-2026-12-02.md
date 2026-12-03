# SALAMI · prototipo de interfaz móvil (2026-12-02)

> **Nota (lead, 2-dic-2026):** las capturas, maquetas y assets PNG de este prototipo se movieron a
> `_artifacts/salami-ui/prototipo-2026-12-02/` (fuera de git, regla de materia prima). Configs,
> scripts, informe y validadores siguen en esta carpeta del repo.

Tres variantes de experiencia para el OnePlus 11 (salami, SM8550) con Alpine Linux
3.24.4 + Sway 1.12-rc3, **listas para copiar y probar pero no aplicadas al móvil**.
Sustituyen (en modo de prueba) las capas actuales por una shell *config-only*:
Sway + waybar + swaync + wofi + wvkbd + swaylock + wob + lisgd. Sin Qt, sin compilar
nada y sin tocar el kernel.

- Estado: **prototipo de estética/UX, no instalado**; el móvil solo se ha leído por SSH.
- Base de diseño: los estudios previos de `interfaz/00`–`11` (ergonomía, umbrales, mapa
  gestual) y el shell QML `salami-shell` que corre hoy.
- Artefacto principal: los ficheros de configuración de esta carpeta; las maquetas de
  `capturas/` son renders del diseño, **no capturas del dispositivo**.

![Comparativa de las tres variantes](capturas/comparativa.png)

---

## 1. Punto de partida medido (solo lectura, 2026-12-02)

Comandos ejecutados por SSH (`ssh -i ~/.ssh/id_ed25519 -p 2222 root@PHONE_IP`),
sin escribir nada en el móvil.

| Dato | Valor observado |
|---|---|
| Kernel | 7.3.0-rc5-salami-dirty (#106, aarch64) |
| Alpine | 3.24.4 |
| Sway | 1.12-rc3 |
| Panel | `DSI-1` 1080x2412, escala 2.5 → **432x964 lógicos**, 120 Hz |
| Táctil | `Synaptics TouchComm Touchscreen`, `/dev/input/event2`, multitáctil directo |
| Brillo | `/sys/class/backlight/ae94000.dsi.0`, máximo 2047 |
| Batería | `qcom-battmgr-bat` (100 %, cargando en la lectura) |
| Red | `wlan0` + `usb0`; sin NetworkManager (wpa_supplicant/iw) |
| Shell actual | `salami-shell` (QML/Qt, PID vivo) + `salami-supervise`; `lisgd`, `swayidle`, `wob`, `foot`, `wvkbd` |
| Waybar / swaync | **instalados** (0.15.0 / 0.12.6) pero **no arrancados** en esta sesión |
| wofi | 1.5.3, con `/root/.config/wofi/style.css` propio |
| lisgd | 0.4.0, 3 gestos discretos en la config actual |
| wvkbd | 0.19.4 (`wvkbd-mobintl`), supervisado por `salami-kb-supervise` |
| Bloqueo | PAM con `/etc/pam.d/swaylock`; **root sin clave** (`/etc/shadow` = `*`) |
| Sesión | root, `XDG_RUNTIME_DIR=/run/user/0`, dbus de sesión activo, `XDG_CURRENT_DESKTOP=sway` |

Config actual relevante (`/root/.config/sway/config`, 17 líneas): escala 2.5, táctil mapeado,
todo a pantalla completa, `exec foot`, `wob`, tres gestos lisgd (arriba: wofi; abajo: fullscreen;
izquierda: foot) y `swayidle` (120 s apaga panel, 300 s `salami-lock`).

**Lo que no hay** (heredado de `00-decisiones.md`, no re-medido): acelerómetro ni proximidad,
así que **no hay rotación automática**; la rotación es manual y se guarda en fichero.

**Conflictos detectados con la config actual**: waybar/swaync/wofi no están en uso y el shell
QML ocupa la pantalla con sus propias capas y tiras de gesto. Por eso el prototipo define un
modo *config-only* que **para el supervisor del shell QML** antes de probar y se puede
revertir con `desinstalar.sh`.

---

## 2. Las tres variantes

Todas comparten paleta, tipografía, lanzador y panel. Cambia **cuánto cromo permanente hay**
y **de dónde se llega a cada acción**, que es la decisión de UX de fondo.

### A · «Canto» — gesto primero, cápsula de estado (recomendada para empezar)

- Cromo permanente: **una cápsula** de ~30 dp de alto y 200 dp de ancho en el centro del borde
  inferior (hora, batería, menú). Acento ámbar `#E8B64C` (continuidad con el shell actual).
- Modelo mental: el borde derecho vuelve atrás; la esquina inferior derecha va al inicio; el
  borde superior abre el panel. Es el mapa más cercano a lo que ya conoce el usuario de Android/iOS.
- Ventaja: máxima superficie útil y cero barras de escritorio. Riesgo: descubribilidad; la
  cápsula es la pista permanente y el botón `···` abre el panel.

![Variante A, inicio](capturas/A-inicio.png)
![Variante A, panel](capturas/A-panel.png)

### B · «Pulgar» — dock de cinco destinos

- Cromo permanente: **estante inferior de 64 dp** con hora y batería a los lados y cinco
  botones: Atrás, Inicio, Apps, Panel, Ventanas (blancos ≥ 58x46 dp). Acento salvia `#A8D8B9`.
- Modelo mental: ninguna acción esencial depende de un gesto; los gestos quedan como atajos.
  Es la variante que mejor responde al problema de descubribilidad de `02-principios-y-ergonomia.md` §2.6.
- Ventaja: usable el primer minuto y con una mano; coste: 64 dp de pantalla y más ruido visual.

![Variante B, inicio](capturas/B-inicio.png)
![Variante B, apps](capturas/B-apps.png)

### C · «Lienzo» — cero cromo, todo al pulgar

- Cromo permanente: **un pulso de 3 px** (56x3 dp) en el centro del borde inferior. Acento
  cobalto `#9BB8FF`. Nada más: ni reloj, ni batería, ni barra.
- Modelo mental: todo el mapa vive en la mitad inferior derecha (zona verde del estudio de
  alcance): esquina inferior derecha diagonal = inicio; esquina derecha hacia la izquierda =
  panel; borde derecho = atrás; dos dedos desde abajo = ventanas.
- Ventaja: es la propuesta más diferencial y la que más pantalla deja a la app. Coste: hay que
  aprender cuatro gestos y el estado solo se ve al abrir el panel. Es la candidata a
  *segunda iteración*, no al primer día.

![Variante C, inicio](capturas/C-inicio.png)
![Variante C, panel](capturas/C-panel.png)

### Mapa de gestos (lisgd 0.4.0)

Formato: `dedos,dirección,borde,distancia,modo,comando`. Dirección: `LR` izquierda→derecha,
`RL` derecha→izquierda, `UD` arriba→abajo (deslizar hacia abajo), `DU` abajo→arriba (deslizar
hacia arriba), diagonales `DRUL` (abajo-derecha→arriba-izquierda), etc. En lisgd la
*distancia* es una **cota mínima** (`S` coincide siempre). Las esquinas se evalúan antes que
los bordes y solo dispara el primer gesto que coincide.

| Acción | A · Canto | B · Pulgar | C · Lienzo |
|---|---|---|---|
| Atrás | borde derecho ← | borde derecho ← | borde derecho ← |
| Inicio (apps) | esquina inf. dcha. ↖ | Gestos + botón | esquina inf. dcha. ↖ |
| Panel + ajustes | borde superior ↓ | Gestos + botón | esquina dcha. ← (corta) |
| Multitarea | 2 dedos borde inf. ↑ | Gestos + botón | 2 dedos borde inf. ↑ |
| Bloqueo | 2 dedos borde sup. ↓ | 2 dedos borde sup. ↓ | 2 dedos borde sup. ↓ |
| Atajos visibles | cápsula `···` | 5 botones del dock | pulso |

Ajustes de lisgd comunes: `-d /dev/input/event2 -s 2.0 -t 200 -m 900 -r 20`. Con `-s 2.0` la
franja de borde pasa de 50 a 100 unidades (40 dp); `-t 200` exige ~80 dp de recorrido, por
encima del umbral de 96 dp/25 % que propone `02` §2.7 y lejos de un roce. El modo `R` dispara
al soltar, que es lo que se quiere para acciones sin peek.

Rotación: `salami-rotar` aplica `swaymsg output DSI-1 transform 90/180/270` y reinicia lisgd
con `-o N` (0–3). La correspondencia exacta de `-o` con cada transform **está pendiente de
calibrar en el móvil** (ver riesgos); si al rotar los gestos salen cambiados, basta con ajustar
`SALAMI_GESTOS_ORIENTACION` (0–3) sin tocar el mapa.

---

## 3. Sistema de diseño

Tokens compartidos por las tres variantes (y por las maquetas):

| Token | Valor | Uso |
|---|---|---|
| Fondo | `#0B0C10` / `#0C0E13` | OLED, contraste alto |
| Superficie | `#161922` | tarjetas, botones, teclas |
| Superficie 2 | `#202432` | hover / pulsado |
| Texto | `#ECE9E2` (cálido) | primario |
| Texto 2 / 3 | `#B9B6AE` / `#8F8F9A` | secundario / metadatos |
| Línea | `#262932` | separadores de 1 dp |
| Acento A / B / C | `#E8B64C` ámbar / `#A8D8B9` salvia / `#9BB8FF` cobalto | estado, foco |
| Peligro / éxito | `#E06C5A` / `#7BD1A8` | batería crítica, verificación |
| Tipografía | **Noto Sans** (UI) y **Noto Sans Mono** (terminal) | ya instaladas; sin Nerd Font |
| Escala | 2.5 (1 dp = 2,5 px) | 432x964 dp lógicos |
| Radios | 26 dp hojas, 18 dp tarjetas, 999 dp pastillas | |
| Alturas | cápsula 44, dock 64, pulso 20, panel 620–700 | |

Decisiones de lenguaje visual:

1. **Sin iconos propietarios ni Nerd Font**: el móvil solo tiene Adwaita, Noto Symbols y DejaVu.
   Waybar usa texto y glifos de DejaVu/Noto (`···`, `↯`, `:)`); wofi usa los iconos reales de
   `.desktop` a través del tema Adwaita.
2. **Tipografía como jerarquía**: hora grande y numerales limpios; etiquetas cortas en
   minúsculas con peso medio; sin mayúsculas gritadas.
3. **Un solo acento por variante**: el color no decora, marca estado y foco.
4. **Cero sombras**: en Sway/GTK3 no hay blur real y las sombras ensucian; se usan bordes de
   1 dp con alfa y superficies escalonadas.
5. **Presupuesto de animación honesto**: este stack (GTK3) no anima ventanas. Solo animan los
   toasts/panel de swaync (`transition-time: 200`) y la aparición del teclado. Las maquetas no
   prometen transiciones que el stack no puede dar; el shell QML actual sí las tiene (180 ms de
   panel, 120 ms de peek) y es el argumento a favor de mantenerlo a medio plazo.

---

## 4. Qué hay en esta carpeta

La raíz es la **variante A** (recomendada) y lo común; B y C solo llevan lo que cambia.

```
prototipo-2026-12-02/
├── PROTOTIPO-2026-12-02.md   este documento
├── sway.config               config de sway común (A; B y C usan la misma)
├── lisgd.conf                mapa de gestos de A
├── waybar/{config,style.css} barra de A (cápsula)
├── swaync/{config.json,style.css}  panel inferior de A (común salvo altura/tema)
├── wofi/{config,config-busqueda,style.css}  lanzador en cuadrícula
├── foot/foot.ini             terminal
├── swaylock/config           pantalla de bloqueo (requiere clave de root)
├── variantes/B-pulgar/       lisgd.conf, waybar, swaync y wofi propios
├── variantes/C-lienzo/       idem
├── scripts/                  helpers que van a /usr/local/bin (16)
├── assets/                   fondos 1080x2412 + generadores reproducibles
├── capturas/                 maquetas 1080x2412 y comparativa
├── pruebas/                  esquema real de swaync y config de ejemplo de waybar
├── instalar.sh               instala una variante con copia de seguridad
├── probar.sh                 comprueba la instalación y captura evidencias reales
├── desinstalar.sh            restaura la config anterior
├── validar.py / validar.sh   validación local sin tocar el móvil
```

Scripts que se instalan en `/usr/local/bin`: `salami-gestos`, `salami-atras`, `salami-inicio`,
`salami-panel`, `salami-lanzador`, `salami-ventanas`, `salami-bloqueo`, `salami-teclado`,
`salami-rotar`, `salami-brillo`, `salami-volumen`, `salami-red`, `salami-bt`, `salami-energia`,
`salami-avisar`, `salami-estado` y `salami-kb-supervise` (sustituye al actual para dar tema y
`--auto` al teclado, con copia del original).

Comportamiento de los helpers principales:

- `salami-atras`: oculta teclado, cierra panel/wofi; si hay 2+ ventanas hace `swaymsg focus prev`
  (sway no tiene historial MRU ni "back" de app: es una aproximación, ver riesgos) y si no, abre
  el inicio.
- `salami-ventanas`: lee `swaymsg -t get_tree` con python3, lista ventanas de todas las áreas y
  permite enfocar o cerrar desde wofi.
- `salami-bloqueo`: **comprueba la clave de root en /etc/shadow antes de lanzar swaylock**; si no
  hay clave avisa por notificación y no bloquea (nunca deja el móvil sin salida).
- `salami-red`: escanea WiFi, elige red con wofi y abre `foot` para la contraseña con
  `salami-wifi` (script existente).
- `salami-gestos`: lee `lisgd.conf`, aplica la rotación guardada y lanza lisgd.

---

## 5. Cómo probarlo

### 5.1 Sin tocar el móvil

```sh
cd /path/to/salami/proyecto-salami/interfaz/prototipo-2026-12-02
./validar.sh          # JSON de waybar/swaync contra el esquema real, lisgd, CSS, sway, sh -n
```

Abre las maquetas de `capturas/` para decidir variante. No requiere conexión.

### 5.2 Instalación en el móvil (la hace el usuario, no el agente)

Requisitos: el móvil encendido, SSH en `PHONE_IP:2222` y la clave `id_ed25519`.
El script copia, hace copia de seguridad y reinicia la sesión (`killall sway`; el bucle de
`/sbin/init2` la relanza). **No usa `swaymsg reload`** porque duplicaría los `exec`.

```sh
./instalar.sh A --si          # A, B o C; pide confirmación explícita
./probar.sh A                 # estado, duplicados y capturas reales en capturas/real-*/
./desinstalar.sh --si         # vuelta atrás
```

Copia manual equivalente (si se prefiere paso a paso), **desde esta carpeta**:

```sh
SSH="ssh -i ~/.ssh/id_ed25519 -p 2222 root@PHONE_IP"
SCP="scp -i ~/.ssh/id_ed25519 -P 2222"
$SSH 'mkdir -p /root/.config/{waybar,swaync,wofi,foot,swaylock,salami} /usr/local/share/salami'
$SCP sway.config          root@PHONE_IP:/root/.config/sway/config
$SCP lisgd.conf           root@PHONE_IP:/root/.config/salami/lisgd.conf
$SCP waybar/config waybar/style.css root@PHONE_IP:/root/.config/waybar/
$SCP swaync/config.json swaync/style.css root@PHONE_IP:/root/.config/swaync/
$SCP wofi/config wofi/config-busqueda wofi/style.css root@PHONE_IP:/root/.config/wofi/
$SCP foot/foot.ini root@PHONE_IP:/root/.config/foot/foot.ini
$SCP swaylock/config root@PHONE_IP:/root/.config/swaylock/config
$SCP assets/fondo-salami.png assets/fondo-bloqueo.png root@PHONE_IP:/usr/local/share/salami/
$SCP scripts/salami-* root@PHONE_IP:/usr/local/bin/
$SSH 'chmod 755 /usr/local/bin/salami-*; killall salami-supervise salami-shell 2>/dev/null; killall sway'
```

Para la variante B o C, sustituir `lisgd.conf`, `waybar/{config,style.css}`,
`swaync/{config.json,style.css}` y `wofi/style.css` por los de `variantes/`.

**Comprobaciones posteriores** (en el móvil o por SSH):

```sh
swaymsg -t get_outputs | head            # sigue 432x964 a escala 2.5
ps w | grep -E 'waybar|swaync|lisgd|wvkbd'   # 1 de cada, sin duplicados
/usr/local/bin/salami-estado             # batería, brillo, volumen, topología
/usr/local/bin/salami-lanzador           # cuadrícula de apps
swaync-client --open-panel               # panel inferior
```

Si wofi no dibuja su superficie (fallo ya visto en la fase 5: proceso vivo sin capa visible):

```sh
SALAMI_WOFI_NORMAL=1 salami-lanzador     # ventana normal a pantalla completa como plan B
```

### 5.3 Prueba manual de los gestos

En el móvil, con el mapa de la variante:

1. **Atrás**: deslizar desde el borde derecho hacia dentro, 80 dp o más.
2. **Inicio**: desde la esquina inferior derecha, diagonal arriba-izquierda.
3. **Panel**: un dedo desde arriba hacia abajo (A/B) o desde la esquina derecha hacia la
   izquierda (C).
4. **Multitarea**: dos dedos desde el borde inferior hacia arriba.
5. **Bloqueo**: dos dedos desde arriba; sin clave de root avisa y no bloquea.

Para depurar: `lisgd -v` a mano y leer `/tmp/lisgd.log`; cada gesto imprime configuración y
evento. Para calibrar el umbral: subir `-t` a 260 si hay disparos al hacer scroll.

---

## 6. Qué está verificado y qué no

Verificado por SSH (solo lectura) el 2026-12-02:

- versiones de sway, waybar, swaync, wofi, lisgd, wvkbd, foot, swaylock, wob;
- panel, escala, táctil, backlight, batería, interfaz WiFi, bus de sesión y entorno de sway;
- sintaxis exacta de lisgd 0.4.0 (código fuente y man), opciones de waybar 0.15, claves del
  esquema de swaync 0.12.6, opciones de wofi 1.5.3, señales de wvkbd (SIGUSR1 oculta,
  SIGUSR2 muestra, SIGRTMIN alterna) y ausencia de clave de root;
- validación local de todos los ficheros (`validar.py`: 0 errores).

**No verificado en el dispositivo** (marcado a propósito, no se presenta como hecho):

- que waybar muestre la batería de `qcom-battmgr-bat` (módulo con nombre explícito; si no,
  `battery` cae a "No battery named" y se corrige en la prueba);
- que wofi renderice la cuadrícula en esta sesión (fallo documentado en `09-fase5`; plan B
  `--normal-window`);
- que swaync pinte bien su hoja inferior a escala 2.5 y con `positionY: bottom`;
- que `wvkbd --auto` muestre/oculte el teclado en todas las apps (depende de input-method-v2;
  plan B: `salami-teclado` con SIGRTMIN);
- la orientación de lisgd (`-o`) para cada rotación;
- el aspecto final de las maquetas frente al render real de GTK (fuentes y métricas pueden
  variar unos dp).

---

## 7. Riesgos y límites

| # | Riesgo | Impacto | Mitigación incluida |
|---|---|---|---|
| R1 | wofi no dibuja su capa (visto en F5) | lanzador invisible | `SALAMI_WOFI_NORMAL=1`; plan B: mantener el grid del shell QML |
| R2 | **swaylock sin clave de root dejaría el móvil bloqueado sin salida** | alto | `salami-bloqueo` no bloquea si `/etc/shadow` no tiene hash; avisa y sale; para usarlo: `passwd` en el móvil |
| R3 | swaync necesita dbus de sesión y apps que notifiquen; `libnotify` no está instalado | panel vacío | `salami-avisar` usa `gdbus`; las apps que notifican por DBus funcionan; probar con `gdbus call` |
| R4 | choque con `salami-shell` y su supervisor (dos UIs a la vez) | pantalla duplicada | `instalar.sh` para `salami-supervise`/`salami-shell`; `desinstalar.sh` restaura |
| R5 | rotación: lisgd `-o` sin calibrar | gestos cambiados en horizontal | variable `SALAMI_GESTOS_ORIENTACION` y reinicio de `salami-gestos` |
| R6 | sustituir `salami-kb-supervise` | se pierde el teclado si falla | copia del original en `/root/config-backup-prototipo-*`; `desinstalar.sh` la restaura |
| R7 | la barra ocupa una franja táctil inferior | toques en apps cerca del borde | lisgd lee el dispositivo crudo y sigue detectando gestos; en C la franja es de 20 dp; valorar autohide en la siguiente iteración |
| R8 | sin animaciones reales en GTK3/layer-shell | sensación menos "móvil" que el shell QML | asumido; el shell QML conserva las animaciones y gana como candidato a UI definitiva |
| R9 | batería y CPU: waybar + swaync + wofi añaden procesos | consumo mayor que la shell QML | medir con `salami-estado` y `top`; waybar con `interval` 20 s en batería y sin módulos de CPU |
| R10 | `killall sway` reinicia la sesión y puede perder estado de apps | pérdida de ventanas abiertas | por diseño el móvil no guarda apps; hacerlo con el móvil en la mano y nada abierto |
| R11 | reglas duras del proyecto | brick o pérdida de datos | este prototipo **no flashea, no toca fastboot/slot A/super/userdata, no hace commit ni push**; todo lo escribe en `/root/.config` y `/usr/local` del sistema Alpine |

Riesgo específico de seguridad: el prototipo no tiene bloqueo real hasta que exista clave de
root (o un locker propio sin PAM). Mientras tanto, la opción honesta es mantener el bloqueo PIN
del shell QML actual y probar estas variantes solo con el móvil en casa.

---

## 8. Relación con el shell QML actual y criterio de elección

El shell QML `salami-shell` ya resuelve panel, grid, conmutador, ajustes, bloqueo PIN y
animaciones, y está integrado con `salami-ctl`. Lo que no tiene es la simplicidad de
configuración ni la posibilidad de cambiar el mapa de gestos sin recompilar.

Este prototipo no pretende sustituirlo hoy: sirve para **probar tres modelos de UX con coste
cero** y decidir qué se integra después. Recomendación de orden:

1. Probar **A** una tarde como única UI: mide si la cápsula basta y si los gestos se descubren.
2. Probar **B** una tarde: mide si el dock compensa los 64 dp y si los botones son cómodos.
3. Probar **C** solo después: es la más arriesgada y la que más enseña sobre el alcance del pulgar.
4. Con esos datos, mover a `salami-shell` el modelo ganador (el shell QML puede implementar la
   cápsula y el dock sin renunciar a animaciones) o quedarse en config-only si el rendimiento
   manda.

Criterio de aceptación del prototipo (para cerrar esta tanda): las trece maquetas existen, los
ficheros pasan `validar.sh` sin errores, `instalar.sh`/\`desinstalar.sh` dejan la sesión
recuperable y una persona que no haya visto el proyecto entiende el mapa de gestos y los riesgos
en este documento.

---

## 9. Bitácora de prueba (rellenar en el móvil)

| Fecha | Variante | Batería en waybar | wofi dibuja | lisgd al rotar | Notas |
|---|---|---|---|---|---|
| | | sí / no | sí / no / --normal-window | ok / girado | |

## 10. Siguiente paso concreto

Con el móvil en la mano y sin flashear nada: elegir variante, ejecutar
`./instalar.sh <A|B|C> --si`, pasar `./probar.sh` y anotar en
`interfaz/prototipo-2026-12-02/PROTOTIPO-2026-12-02.md` (sección 9, bitácora) los tres datos
que faltan: batería en waybar, render de wofi y orientación de lisgd al rotar. Si algo falla,
`./desinstalar.sh --si` y se vuelve al shell QML sin dejar rastro.
