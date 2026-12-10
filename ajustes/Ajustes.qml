// Ajustes.qml — ajustes planos (ES/EN).
import QtQuick

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property bool btActivo: false
    property bool btOk: false
    property string btMac: ""
    property string btNombre: ""
    property bool audioOk: false
    property string sliderPos: ""
    property string wifi: ""
    property int rotacion: 0
    property string kernel: ""
    property string clave: ""
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#06100c"; opacity: 0.55 }

    function actualizar() {
        var s = puente.leer("/run/salami-estado");
        if (s) { var l = s.split("\n"); for (var i=0;i<l.length;i++){ var p=l[i].split("="); if(p.length<2) continue; if(p[0]==="brillo") brillo.value=Number(p[1])/100; else if(p[0]==="volumen") volumen.value=Number(p[1])/100; else if(p[0]==="bt") btActivo=(p[1]==="yes"); else if(p[0]==="wifi") wifi=p[1]; } }
        // Este kernel no expone .../hci0/address (solo device, power, reset): el
        // adaptador se detecta por la existencia del nodo hci0.
        btOk = puente.existe("/sys/class/bluetooth/hci0");
        // Estado/MAC del adaptador (salami-bt-estado): el kernel no expone
        // /sys/class/bluetooth/hci0/address y la MAC es lo que faltaba en Ajustes.
        puente.cmd("/usr/local/bin/salami-bt-estado");
        btMac = ""; btNombre = "";
        var ba = puente.leer("/run/salami-bt-adaptador") || "";
        if (ba) { var bp = ba.split("|"); if (bp.length > 1 && bp[0] !== "?") { btMac = bp[0]; btNombre = bp[1]; } }
        audioOk = puente.ejecutar("/usr/local/bin/salami-volumen estado") !== "";
        sliderPos = puente.leer("/run/salami-slider-pos") || "";
        kernel = puente.ejecutar("uname -r");
        clave = puente.ejecutar("/usr/local/bin/salami-clave estado");
        rotacion = Number(puente.leer("/root/.config/salami/rotacion") || "0");
    }
    Timer { interval: 4000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizar() }
    Timer { id: refresco; interval: 700; repeat: false; onTriggered: raiz.actualizar() }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Ajustes", "Settings"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Sistema y dispositivo", "System and device"); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    Flickable {
        // En horizontal la lista se centra con un ancho comodo (720 unidades de diseno) en vez de
        // estirarse a 2412 px, que dejaba filas imposibles de leer.
        readonly property real centrado: raiz.horizontal ? Math.max(0, (raiz.width - 720 * raiz.esc) / 2) : 0
        // 64 y no 46: la barra Cerrar mide 44 y es translucida; con 46 la ultima fila quedaba
        // pegada (y visible por debajo) de la barra en 2412x1080 (captura de las 17:40).
        anchors { left: parent.left; right: parent.right; leftMargin: centrado; rightMargin: centrado; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 64 * raiz.esc; topMargin: 14 * raiz.esc }
        contentWidth: width; contentHeight: col.height + 30 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; x: 22 * raiz.esc; width: parent.width - 44 * raiz.esc; spacing: 2 * raiz.esc
            Text { text: raiz.t("PANTALLA", "DISPLAY"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 6 * raiz.esc }
            GlassSlider { id: brillo; width: parent.width; esc: raiz.esc; acento: raiz.acento; onCommitted: function(v) { puente.cmd("/usr/local/bin/salami-brillo " + Math.round(v*100)) } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⟳"; titulo: raiz.t("Rotacion de pantalla", "Screen rotation"); subtitulo: raiz.rotacion === 2 ? raiz.t("Invertida 180 grados; toca para volver a normal", "Flipped 180 degrees; tap to restore") : raiz.t("Normal (la interfaz es vertical)", "Normal (portrait UI)"); onClicked: { puente.cmd("/usr/local/bin/salami-rotar normal"); refresco.start() } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◐"; titulo: raiz.t("Personalización", "Personalisation"); subtitulo: raiz.t("Color de acento y fondo", "Accent colour and wallpaper"); onClicked: puente.mostrar("tema") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⌨"; titulo: raiz.t("Teclado", "Keyboard"); subtitulo: raiz.t("Mostrar u ocultar", "Show or hide"); onClicked: puente.cmd("/usr/local/bin/salami-teclado") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "▣"; titulo: raiz.t("Captura de pantalla", "Screenshot"); onClicked: puente.cmd("/usr/local/bin/salami-shot") }
            Text { text: raiz.t("SONIDO", "SOUND"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            Text { visible: !raiz.audioOk; width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("Sin salida de audio en este kernel (PipeWire no crea sink); usa aplay por ALSA.", "No audio sink in this kernel (PipeWire has no sink); use aplay over ALSA."); color: raiz.suave; font.pixelSize: 10 * raiz.esc; topPadding: 6 * raiz.esc }
            GlassSlider { id: volumen; visible: raiz.audioOk; width: parent.width; esc: raiz.esc; acento: raiz.acento; onCommitted: function(v) { puente.cmd("/usr/local/bin/salami-volumen " + Math.round(v*100)) } }
            SailRow { visible: raiz.audioOk; width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "♪"; titulo: raiz.t("Silenciar", "Mute"); subtitulo: raiz.t("Activar o quitar el mute", "Toggle mute"); onClicked: { puente.cmd("/usr/local/bin/salami-volumen mute"); refresco.start() } }
            Text { text: raiz.t("CONEXIONES", "CONNECTIONS"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⌁"; titulo: "Bluetooth"; subtitulo: raiz.btOk ? (raiz.btMac !== "" ? "MAC " + raiz.btMac : raiz.t("Adaptador Bluetooth", "Bluetooth adapter")) : raiz.t("Sin adaptador", "No adapter"); valor: raiz.btOk ? (raiz.btActivo ? raiz.t("Encendido", "On") : raiz.t("Apagado", "Off")) : raiz.t("No disponible", "Unavailable"); activo: raiz.btOk && raiz.btActivo; onClicked: { if (raiz.btOk) puente.mostrar("bluetooth"); else puente.cmd("/usr/local/bin/salami-avisar \"Bluetooth\" \"Sin adaptador\"") } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⇅"; titulo: raiz.t("Alert slider", "Alert slider"); valor: raiz.sliderPos !== "" ? raiz.sliderPos : raiz.t("sin calibrar", "not calibrated"); subtitulo: raiz.t("Silencio / vibración / sonido", "Silent / vibrate / ring"); onClicked: puente.cmd("/usr/local/bin/salami-avisar \"Alert slider\" \"" + raiz.sliderPos + "\"") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "↕"; titulo: raiz.t("Calibrar alert slider", "Calibrate alert slider"); subtitulo: raiz.t("Mueve arriba/medio/abajo (20 s)", "Move up/mid/down (20 s)"); onClicked: puente.cmd("/usr/local/bin/salami-slider-calibrar") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◈"; titulo: "WiFi"; valor: raiz.wifi !== "" ? raiz.wifi : raiz.t("Sin red", "No network"); subtitulo: raiz.t("Redes, clave y conexión", "Networks, password and connection"); onClicked: puente.mostrar("wifi") }
            Text { text: raiz.t("SEGURIDAD", "SECURITY"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⚿"; titulo: raiz.t("Bloqueo de pantalla", "Screen lock"); valor: raiz.clave === "definida" ? raiz.t("Activado", "On") : raiz.t("Sin clave", "No key"); subtitulo: raiz.clave === "definida" ? "" : raiz.t("Poner una clave", "Set a key"); onClicked: { puente.cmd("/usr/local/bin/salami-terminal -e /usr/local/bin/salami-clave poner"); puente.salir() } }
            SailRow { visible: raiz.clave === "definida"; width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⨯"; titulo: raiz.t("Quitar clave", "Remove key"); subtitulo: raiz.t("Desactiva la pantalla de bloqueo", "Disables the lock screen"); onClicked: { puente.cmd("/usr/local/bin/salami-terminal -e /usr/local/bin/salami-clave quitar"); puente.salir() } }
            Text { text: raiz.t("CAMARA", "CAMERA"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◉"; titulo: raiz.t("Calibrar color", "Calibrate colour"); subtitulo: raiz.t("Opcional: pared blanca 15 s (el color ya se ajusta solo)", "Optional: white wall for 15 s (colour is automatic)"); onClicked: { puente.cmd("/usr/local/bin/salami-awb-calibrar >/tmp/awb-ui.log 2>&1"); puente.salir() } }
            Text { text: raiz.t("SISTEMA", "SYSTEM"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◔"; titulo: raiz.t("Eventos", "Events"); subtitulo: raiz.t("Notificaciones", "Notifications"); onClicked: puente.mostrar("eventos") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⊞"; titulo: raiz.t("Lanzador", "Launcher"); subtitulo: raiz.t("Aplicaciones", "Applications"); onClicked: puente.mostrar("launcher") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◑"; titulo: raiz.t("Idioma", "Language"); valor: raiz.idioma === "en" ? "English" : "Español"; subtitulo: raiz.t("Toca para cambiar (reinicia la interfaz)", "Tap to change (restarts the UI)"); onClicked: puente.cmd("sh -c '/usr/local/bin/salami-idioma toggle; sleep 0.3; /usr/local/bin/salami-recuperar shell'") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⟲"; titulo: raiz.t("Reiniciar interfaz", "Restart interface"); subtitulo: raiz.t("Si la pantalla se queda atascada", "If the screen gets stuck"); onClicked: { puente.cmd("/usr/local/bin/salami-recuperar shell"); puente.salir() } }
            Text { text: raiz.t("AVANZADO", "ADVANCED"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: ">_"; titulo: raiz.t("Terminal", "Terminal"); subtitulo: raiz.t("Shell del sistema", "System shell"); onClicked: puente.cmd("/usr/local/bin/salami-terminal") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⚙"; titulo: raiz.t("Modo desarrollador", "Developer mode"); subtitulo: raiz.t("SSH, kernel e IP", "SSH, kernel and IP"); onClicked: puente.mostrar("dev") }
            Text { text: raiz.kernel; color: raiz.suave; font.pixelSize: 9 * raiz.esc; topPadding: 12 * raiz.esc; bottomPadding: 18 * raiz.esc }
        }
    }
    CloseBar { esc: raiz.esc }
}
