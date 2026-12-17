// Ajustes.qml — ajustes limpios y cristalinos (estilo Sailfish, ES/EN), con estado tecnico.
import QtQuick
import QtQuick.Effects

Item {
    id: raiz
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color tinte: "#0b0b0b"
    property color tinteOpa: "#800b0b0b"
    property color borde: "#54ffffff"
    property color bordeSuave: "#33ffffff"
    property bool btActivo: false
    property bool btOk: false
    property string btMac: ""
    property string btNombre: ""
    property bool audioOk: false
    property string sliderPos: ""
    property string wifi: ""
    property int rotacion: 0
    property bool autoRot: false
    property string kernel: ""
    property string alpine: ""
    property string clave: ""
    property string idioma: puente.idioma()
    property string batCap: "?"
    property string batEst: ""
    property string batTemp: ""
    property string batSalud: ""
    property string temaActual: "Turquesa"

    function t(es, en) { return idioma === "en" ? en : es; }
    function estadoBateria(s) {
        if (s === "Charging") return t("Cargando", "Charging");
        if (s === "Discharging") return t("Descargando", "Discharging");
        if (s === "Full") return t("Llena", "Full");
        if (s === "Not charging") return t("En espera", "Not charging");
        return s;
    }
    function estadoSalud(s) {
        if (s === "Good") return t("Buena", "Good");
        if (s === "Fair") return t("Regular", "Fair");
        if (s === "Poor") return t("Mala", "Poor");
        return s;
    }
    function nombreColor(c) {
        if (c === "rojo") return "Rojo";
        if (c === "fucsia") return "Fucsia";
        return "Turquesa";
    }

    function actualizar() {
        var s = puente.leer("/run/salami/estado");
        if (s) {
            var l = s.split("\n");
            for (var i = 0; i < l.length; i++) {
                var p = l[i].split("=");
                if (p.length < 2) continue;
                if (p[0] === "brillo") brillo.value = Number(p[1]) / 100;
                else if (p[0] === "volumen") volumen.value = Number(p[1]) / 100;
                else if (p[0] === "bt") btActivo = (p[1] === "yes");
                else if (p[0] === "wifi") wifi = p[1];
            }
        }
        btOk = puente.existe("/sys/class/bluetooth/hci0");
        puente.ordenSync("bt-estado", []);
        btMac = ""; btNombre = "";
        var ba = puente.leer("/run/salami/bt-adaptador") || "";
        if (ba) { var bp = ba.split("|"); if (bp.length > 1 && bp[0] !== "?") { btMac = bp[0]; btNombre = bp[1]; } }
        puente.ordenAsync("volumen-estado", [], function(s) { raiz.audioOk = s !== "" });
        sliderPos = puente.leer("/run/salami/slider-pos") || "";
        kernel = puente.kernel();
        alpine = (puente.leer("/etc/alpine-release") || "?").trim();
        clave = puente.claveEstado();
        rotacion = Number(puente.leer("/home/salami/.config/salami/rotacion") || "0");
        autoRot = puente.existe("/run/salami/autorotate.pid") && !puente.existe("/etc/salami-autorotate-off");
        var B = "/sys/class/power_supply/qcom-battmgr-bat/";
        batCap = puente.leer(B + "capacity") || "?";
        batEst = estadoBateria(puente.leer(B + "status") || "");
        var tt = puente.leer(B + "temp") || "";
        batTemp = tt !== "" ? (parseInt(tt) / 10).toFixed(1) + " °C" : "";
        batSalud = estadoSalud(puente.leer(B + "health") || "");
        var te = puente.leer("/run/salami/tema-estado") || "";
        var c = "";
        if (te) {
            var tl = te.split("\n");
            for (var j = 0; j < tl.length; j++) {
                var tp = tl[j].split("=");
                if (tp.length === 2 && tp[0] === "color") c = tp[1];
            }
        }
        temaActual = nombreColor(c);
    }
    Timer { interval: 10000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizar() }
    Timer { id: refresco; interval: 700; repeat: false; onTriggered: raiz.actualizar() }

    // Fondo real del tema desenfocado + velo del color del tema (D "vidrio humo")
    Image { id: fondoImg; anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false }
    MultiEffect { anchors.fill: parent; source: fondoImg; blurEnabled: true; blur: 1.0; blurMax: 48 }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.36 }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc
            color: Qt.rgba(raiz.tinte.r, raiz.tinte.g, raiz.tinte.b, 0.42)
            border.color: raiz.bordeSuave; border.width: 1.2 * raiz.esc
            Rectangle { anchors.centerIn: parent; width: 32 * raiz.esc; height: 32 * raiz.esc; radius: 16 * raiz.esc; color: "transparent"
                border.color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.28); border.width: 0.8 * raiz.esc }
            LineIcon { anchors.centerIn: parent; width: 18 * raiz.esc; height: 18 * raiz.esc; tipo: "back"; color: raiz.texto; grosor: 1.8 }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Ajustes", "Settings"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Sistema y dispositivo", "System and device"); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    Flickable {
        readonly property real centrado: raiz.horizontal ? Math.max(0, (raiz.width - 720 * raiz.esc) / 2) : 0
        anchors { left: parent.left; right: parent.right; leftMargin: centrado; rightMargin: centrado; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 64 * raiz.esc; topMargin: 32 * raiz.esc }
        contentWidth: width; contentHeight: col.height + 30 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            x: 22 * raiz.esc; width: parent.width - 44 * raiz.esc; spacing: 2 * raiz.esc

            // Resumen tecnico sin tarjetas: Sailfish limpio, sin vidrio liquido.
            Grid {
                width: parent.width; columns: 2; columnSpacing: 12 * raiz.esc; rowSpacing: 8 * raiz.esc
                Item { width: (parent.width - 12 * raiz.esc) / 2; height: 50 * raiz.esc
                    Text { text: raiz.t("BATERÍA", "BATTERY"); color: raiz.acento; font.pixelSize: 9 * raiz.esc; font.letterSpacing: 1.5 * raiz.esc }
                    Text { anchors { left: parent.left; top: parent.top; topMargin: 13 * raiz.esc } text: raiz.batCap + " % · " + raiz.batEst; color: raiz.texto; font.family: "Noto Sans Mono"; font.pixelSize: 11 * raiz.esc }
                    Text { anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 30 * raiz.esc } text: raiz.batTemp + (raiz.batSalud !== "" ? (raiz.batTemp !== "" ? " · " : "") + raiz.t("Salud: ", "Health: ") + raiz.batSalud : ""); color: raiz.suave; font.pixelSize: 9 * raiz.esc; elide: Text.ElideRight }
                }
                Item { width: (parent.width - 12 * raiz.esc) / 2; height: 50 * raiz.esc
                    Text { text: raiz.t("RED", "NETWORK"); color: raiz.acento; font.pixelSize: 9 * raiz.esc; font.letterSpacing: 1.5 * raiz.esc }
                    Text { anchors { left: parent.left; top: parent.top; topMargin: 13 * raiz.esc } text: raiz.wifi !== "" ? raiz.wifi : raiz.t("Sin red", "No network"); color: raiz.texto; font.family: "Noto Sans Mono"; font.pixelSize: 11 * raiz.esc }
                    Text { anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 30 * raiz.esc } text: raiz.btOk ? (raiz.btActivo ? raiz.t("Bluetooth encendido", "Bluetooth on") : raiz.t("Bluetooth apagado", "Bluetooth off")) : raiz.t("Sin adaptador", "No adapter"); color: raiz.suave; font.pixelSize: 9 * raiz.esc; elide: Text.ElideRight }
                }
                Item { width: (parent.width - 12 * raiz.esc) / 2; height: 50 * raiz.esc
                    Text { text: raiz.t("SISTEMA", "SYSTEM"); color: raiz.acento; font.pixelSize: 9 * raiz.esc; font.letterSpacing: 1.5 * raiz.esc }
                    Text { anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 13 * raiz.esc } text: raiz.kernel; color: raiz.texto; font.family: "Noto Sans Mono"; font.pixelSize: 10.5 * raiz.esc; elide: Text.ElideRight }
                    Text { anchors { left: parent.left; top: parent.top; topMargin: 30 * raiz.esc } text: raiz.alpine !== "" ? "Alpine " + raiz.alpine : ""; color: raiz.suave; font.pixelSize: 9 * raiz.esc }
                }
                Item { width: (parent.width - 12 * raiz.esc) / 2; height: 50 * raiz.esc
                    Text { text: raiz.t("ENLACE", "LINK"); color: raiz.acento; font.pixelSize: 9 * raiz.esc; font.letterSpacing: 1.5 * raiz.esc }
                    Text { anchors { left: parent.left; top: parent.top; topMargin: 13 * raiz.esc } text: raiz.t("USB NCM", "USB NCM"); color: raiz.texto; font.family: "Noto Sans Mono"; font.pixelSize: 11 * raiz.esc }
                    Text { anchors { left: parent.left; top: parent.top; topMargin: 30 * raiz.esc } text: raiz.t("control + SSH 2222", "control + SSH 2222"); color: raiz.suave; font.pixelSize: 9 * raiz.esc }
                }
            }
            Rectangle { width: parent.width; height: 1; color: "#1effffff" }

            Text { text: raiz.t("PANTALLA", "DISPLAY"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 12 * raiz.esc }
            Item { width: parent.width; height: 52 * raiz.esc
                Text { anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 4 * raiz.esc; text: raiz.t("Brillo", "Brightness"); color: raiz.texto; font.pixelSize: 14 * raiz.esc }
                Text { anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 4 * raiz.esc; text: Math.round(brillo.value * 100) + " %"; color: raiz.suave; font.family: "Noto Sans Mono"; font.pixelSize: 11 * raiz.esc }
                GlassSlider { id: brillo; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 2 * raiz.esc } esc: raiz.esc; acento: raiz.acento; onCommitted: function(v) { puente.orden("brillo", [Math.round(v * 100)]) } }
            }
            Item {
                id: refrescoFila
                width: parent.width; height: 62 * raiz.esc
                property var tasas: []
                property string actualHz: ""
                function actualizarRefresco() {
                    var e = puente.ordenSync("refresco-estado", []) || "";
                    var m = e.match(/disponibles=([0-9,]+)/);
                    tasas = (m && m[1] !== "") ? m[1].split(",") : [];
                    var f = e.match(/efectiva=([0-9]+)/);
                    actualHz = f ? f[1] : "";
                }
                Component.onCompleted: actualizarRefresco()
                Text { anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 4 * raiz.esc; text: raiz.t("Refresco de pantalla", "Screen refresh rate"); color: raiz.texto; font.pixelSize: 14 * raiz.esc }
                Text { anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 4 * raiz.esc; text: refrescoFila.actualHz !== "" ? refrescoFila.actualHz + " Hz" : raiz.t("—", "—"); color: raiz.suave; font.family: "Noto Sans Mono"; font.pixelSize: 11 * raiz.esc }
                Row {
                    anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 2 * raiz.esc }
                    spacing: 8 * raiz.esc
                    Repeater {
                        model: refrescoFila.tasas
                        delegate: Rectangle {
                            id: chip
                            readonly property bool activo: refrescoFila.actualHz === modelData
                            width: 62 * raiz.esc; height: 28 * raiz.esc; radius: 14 * raiz.esc
                            // Mismo vidrio del tema que el resto de la pagina: inactivo transparente
                            // con el borde del acento; activo con el acento del tema y texto oscuro.
                            color: chip.activo ? raiz.acento
                                               : Qt.rgba(raiz.tinte.r, raiz.tinte.g, raiz.tinte.b, 0.42)
                            border.color: chip.activo ? raiz.acento : raiz.borde
                            border.width: 1
                            scale: area.pressed ? 0.96 : 1.0
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Text {
                                anchors.centerIn: parent
                                text: modelData + " Hz"
                                color: chip.activo ? raiz.tinte : raiz.texto
                                font.pixelSize: 11 * raiz.esc
                                font.weight: chip.activo ? Font.Medium : Font.Normal
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                onClicked: { puente.orden("refresco-aplicar", [modelData]); refrescoFila.actualizarRefresco() }
                            }
                        }
                    }
                }
            }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "theme"; titulo: raiz.t("Tema y fondo", "Theme and wallpaper"); subtitulo: raiz.t("Color de acento y fondo", "Accent colour and wallpaper"); valor: raiz.temaActual; onClicked: puente.mostrar("tema") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "rotate"; titulo: raiz.t("Rotación de pantalla", "Screen rotation"); subtitulo: raiz.rotacion !== 0 ? raiz.t("Toca para volver a normal", "Tap to restore") : raiz.t("Orientación actual", "Current orientation"); valor: raiz.rotacion === 2 ? raiz.t("Invertida", "Inverted") : raiz.rotacion === 1 ? "90°" : raiz.rotacion === 3 ? "270°" : raiz.t("Normal", "Normal"); onClicked: { if (raiz.rotacion !== 0) { puente.orden("rotar", ["normal"]); refresco.start() } } }
            // Interruptor Manual/Auto, como el giro automático de Android: en
            // Automatica giran las cuatro orientaciones; en Manual manda el usuario.
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "rotate"; activo: raiz.autoRot; titulo: raiz.t("Autorrotación", "Auto-rotate"); subtitulo: raiz.autoRot ? raiz.t("Gira con los sensores; toca para fijarla", "Rotates with the sensors; tap to lock") : raiz.t("Manual; toca para girar con los sensores", "Manual; tap to rotate with the sensors"); valor: raiz.autoRot ? raiz.t("Automática", "Automatic") : raiz.t("Manual", "Manual"); onClicked: { puente.orden("autorrotar", ["toggle"]); refresco.start() } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "keyboard"; titulo: raiz.t("Teclado", "Keyboard"); subtitulo: raiz.t("Mostrar u ocultar", "Show or hide"); onClicked: puente.orden("teclado", []) }

            Text { text: raiz.t("CONEXIONES", "CONNECTIONS"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 14 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "wifi"; titulo: "WiFi"; valor: raiz.wifi !== "" ? raiz.wifi : raiz.t("Sin red", "No network"); subtitulo: raiz.t("Redes, clave y conexión", "Networks, password and connection"); onClicked: puente.mostrar("wifi") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "bluetooth"; titulo: "Bluetooth"; subtitulo: raiz.btOk ? (raiz.btMac !== "" ? "MAC " + raiz.btMac : raiz.t("Adaptador Bluetooth", "Bluetooth adapter")) : raiz.t("Sin adaptador", "No adapter"); valor: raiz.btOk ? (raiz.btActivo ? raiz.t("Encendido", "On") : raiz.t("Apagado", "Off")) : raiz.t("No disponible", "Unavailable"); activo: raiz.btOk && raiz.btActivo; onClicked: { if (raiz.btOk) puente.mostrar("bluetooth"); else puente.orden("avisar", ["Bluetooth", "Sin adaptador"]) } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "slider"; titulo: "Alert slider"; valor: raiz.sliderPos !== "" ? raiz.sliderPos : raiz.t("Sin calibrar", "Not calibrated"); subtitulo: raiz.t("Silencio / vibración / sonido", "Silent / vibrate / ring"); onClicked: puente.orden("avisar", ["Alert slider", raiz.sliderPos]) }

            Text { text: raiz.t("SONIDO Y ENERGÍA", "AUDIO AND POWER"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 14 * raiz.esc }
            Item { visible: raiz.audioOk; width: parent.width; height: raiz.audioOk ? 52 * raiz.esc : 0
                Text { anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 4 * raiz.esc; text: raiz.t("Volumen", "Volume"); color: raiz.texto; font.pixelSize: 14 * raiz.esc }
                Text { anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 4 * raiz.esc; text: Math.round(volumen.value * 100) + " %"; color: raiz.suave; font.family: "Noto Sans Mono"; font.pixelSize: 11 * raiz.esc }
                GlassSlider { id: volumen; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 2 * raiz.esc } esc: raiz.esc; acento: raiz.acento; onCommitted: function(v) { puente.orden("volumen", [Math.round(v * 100)]) } }
            }
            Text { visible: !raiz.audioOk; width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("Sin salida de audio en este kernel (PipeWire no crea sink); usa aplay por ALSA.", "No audio sink in this kernel (PipeWire has no sink); use aplay over ALSA."); color: raiz.suave; font.pixelSize: 10 * raiz.esc; topPadding: 6 * raiz.esc }
            SailRow { visible: raiz.audioOk; width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "bell"; titulo: raiz.t("Silenciar", "Mute"); subtitulo: raiz.t("Activar o quitar el mute", "Toggle mute"); onClicked: { puente.orden("volumen", ["mute"]); refresco.start() } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "battery"; titulo: raiz.t("Batería", "Battery"); subtitulo: raiz.batEst + (raiz.batTemp !== "" ? " · " + raiz.batTemp : "") + (raiz.batSalud !== "" ? " · " + raiz.t("Salud: ", "Health: ") + raiz.batSalud : ""); valor: raiz.batCap + " %"; onClicked: puente.mostrar("bateria") }

            Text { text: raiz.t("SEGURIDAD", "SECURITY"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 14 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "lock"; titulo: raiz.t("Bloqueo de pantalla", "Screen lock"); valor: raiz.clave === "definida" ? raiz.t("Activado", "On") : raiz.t("Sin clave", "No key"); subtitulo: raiz.clave === "definida" ? "" : raiz.t("Poner una clave", "Set a key"); onClicked: { puente.orden("clave-poner", []); puente.salir() } }
            SailRow { visible: raiz.clave === "definida"; width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "close"; titulo: raiz.t("Quitar clave", "Remove key"); subtitulo: raiz.t("Desactiva la pantalla de bloqueo", "Disables the lock screen"); onClicked: { puente.orden("clave-quitar", []); puente.salir() } }

            Text { text: raiz.t("SISTEMA", "SYSTEM"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 14 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "lang"; titulo: raiz.t("Idioma", "Language"); valor: raiz.idioma === "en" ? "English" : "Español"; subtitulo: raiz.t("Toca para cambiar (reinicia la interfaz)", "Tap to change (restarts the UI)"); onClicked: puente.orden("idioma-reiniciar", []) }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "rotate"; titulo: raiz.t("Reiniciar interfaz", "Restart interface"); subtitulo: raiz.t("Si la pantalla se queda atascada", "If the screen gets stuck"); onClicked: { puente.orden("recuperar", ["shell"]); puente.salir() } }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "gear"; titulo: raiz.t("Modo desarrollador", "Developer mode"); subtitulo: raiz.t("SSH, kernel e IP", "SSH, kernel and IP"); onClicked: puente.mostrar("dev") }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "terminal"; titulo: raiz.t("Terminal", "Terminal"); subtitulo: raiz.t("Shell del sistema", "System shell"); onClicked: puente.orden("terminal", []) }

            Text { text: raiz.t("AVANZADO", "ADVANCED"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 14 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "capture"; titulo: raiz.t("Captura de pantalla", "Screenshot"); subtitulo: raiz.t("Guardar una captura en /home", "Save a screenshot in /home"); onClicked: puente.orden("shot", []) }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "slider"; titulo: raiz.t("Calibrar alert slider", "Calibrate alert slider"); subtitulo: raiz.t("Mueve arriba/medio/abajo (20 s)", "Move up/mid/down (20 s)"); onClicked: puente.orden("slider-calibrar", []) }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; icono: "theme"; titulo: raiz.t("Calibrar color", "Calibrate colour"); subtitulo: raiz.t("Opcional: pared blanca 15 s", "Optional: white wall for 15 s"); onClicked: { puente.orden("awb-calibrar", []); puente.salir() } }
            Item { width: 1; height: 18 * raiz.esc }
        }
    }
    CloseBar { esc: raiz.esc; texto: raiz.texto; tinte: raiz.tinte; bordeSuave: raiz.bordeSuave }
}
