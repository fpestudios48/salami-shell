// WiFi.qml — pagina WiFi nativa: redes, clave y conexion (2026-12-05).
//
// Sustituye al selector wofi (salami-red): wofi 1.5.3 no admite porcentajes en
// --width/--height (92% se lee como 92 px y la ventana sale diminuta arriba a la
// izquierda), apilaba una ventana por intento y pedia la clave en otro cuadro.
// Aqui todo vive en la shell: lista con seguridad/banda/senal, campo de clave con
// el teclado de pantalla y el resultado de la conexion en la misma pagina.
//
// Datos: /usr/local/bin/salami-wifi-redes deja /run/salami-redes
// (<senal>\t<ssid>\t<seguridad>\t<banda>). La conexion se lanza con
// salami-wifi connect|connect-open y el resultado queda en /run/salami-red-res.
import QtQuick

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    // En horizontal la pagina se centra con un ancho comodo en vez de estirarse a 2412 px.
    readonly property real margenLateral: horizontal ? Math.max(0, (width - 720 * esc) / 2) : 0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property string idioma: puente.idioma()

    property var redes: []
    property bool buscando: false
    property bool asociado: false
    property bool conectado: false
    property string redActiva: ""
    property string ipActiva: ""
    property string senalActiva: ""
    property string aviso: ""

    property string elegida: ""
    property string segElegida: ""
    property string bandaElegida: ""
    property bool panelClave: false
    property string panelError: ""
    property bool conectando: false
    property int tics: 0
    property string mtimeRedes: ""

    function t(es, en) { return idioma === "en" ? en : es; }

    // Cita para /bin/sh: comilla simple y escapado de la comilla simple.
    function cita(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    function nivel(senal) {
        var s = Number(senal);
        if (s >= -50) return 4;
        if (s >= -65) return 3;
        if (s >= -78) return 2;
        return 1;
    }

    function cargarEstado() {
        var s = puente.ejecutar("/usr/local/bin/salami-wifi status");
        var ssid = "", ip = "", senal = "";
        var ls = s.split("\n");
        for (var i = 0; i < ls.length; i++) {
            var j = ls[i].indexOf("=");
            if (j < 1) continue;
            var k = ls[i].substring(0, j);
            var v = ls[i].substring(j + 1);
            if (k === "ssid") ssid = v;
            else if (k === "ip") ip = v === "sin-ip" ? "" : v;
            else if (k === "signal") senal = v;
        }
        // Asociado sin IP es media conexion: se distingue para no dar por buena
        // una clave incorrecta (el 4-way handshake falla tras asociar).
        raiz.asociado = ssid !== "";
        raiz.conectado = ssid !== "" && ip !== "";
        raiz.redActiva = ssid;
        raiz.ipActiva = ip;
        raiz.senalActiva = senal;
    }

    function leerRedes() {
        var s = puente.leer("/run/salami-redes");
        var ls = s.split("\n");
        var a = [];
        for (var i = 0; i < ls.length; i++) {
            if (ls[i] === "") continue;
            var p = ls[i].split("\t");
            if (p.length < 3) continue;
            a.push({ senal: Number(p[0]), ssid: p[1], seg: p[2], banda: p.length > 3 ? p[3] : "" });
        }
        raiz.redes = a;
        raiz.buscando = false;
    }

    function refrescar() {
        raiz.aviso = "";
        raiz.buscando = true;
        raiz.tics = 0;
        raiz.mtimeRedes = puente.ejecutar("stat -c %Y /run/salami-redes 2>/dev/null");
        if (raiz.mtimeRedes !== "") raiz.leerRedes();
        puente.cmd("/usr/local/bin/salami-wifi-redes");
        busqueda.restart();
    }

    function elegir(red) {
        if (raiz.conectando) return;
        raiz.elegida = red.ssid;
        raiz.segElegida = red.seg;
        raiz.bandaElegida = red.banda;
        raiz.panelError = "";
        if (red.seg === "abierta") { raiz.panelClave = false; raiz.conectar(); return; }
        campoClave.text = "";
        raiz.panelClave = true;
        Qt.callLater(function() { campoClave.forceActiveFocus(); puente.cmd("/usr/local/bin/salami-teclado mostrar") })
    }

    function cerrarPanel() {
        raiz.panelClave = false;
        raiz.panelError = "";
        puente.cmd("/usr/local/bin/salami-teclado ocultar");
    }

    function conectar() {
        if (raiz.conectando) return;
        var clave = campoClave.text;
        if (raiz.segElegida !== "abierta" && clave.length === 0) {
            raiz.panelError = raiz.t("Escribe la clave de la red", "Enter the network password");
            return;
        }
        raiz.panelClave = false;
        puente.cmd("/usr/local/bin/salami-teclado ocultar");
        raiz.conectando = true;
        raiz.aviso = raiz.t("Conectando a ", "Connecting to ") + raiz.elegida + "…";
        puente.ejecutar("rm -f /run/salami-red-res");
        if (raiz.segElegida === "abierta") {
            puente.cmd("/usr/local/bin/salami-wifi connect-open " + raiz.cita(raiz.elegida) + " > /run/salami-red-res 2>&1");
        } else {
            puente.cmd("printf '%s' " + raiz.cita(clave) + " | /usr/local/bin/salami-wifi connect " + raiz.cita(raiz.elegida) + " > /run/salami-red-res 2>&1");
        }
        raiz.tics = 0;
        espera.restart();
    }

    onVisibleChanged: {
        if (visible) {
            raiz.aviso = "";
            raiz.cargarEstado();
            raiz.refrescar();
        } else {
            raiz.panelClave = false;
            puente.cmd("/usr/local/bin/salami-teclado ocultar");
        }
    }

    Timer {
        id: vigilaRedes
        interval: 1200; repeat: true; running: raiz.visible
        onTriggered: {
            var m = puente.ejecutar("stat -c %Y /run/salami-redes 2>/dev/null")
            if (m !== "" && m !== raiz.mtimeRedes) { raiz.mtimeRedes = m; raiz.leerRedes() }
        }
    }
    Timer {
        id: busqueda
        interval: 500
        repeat: true
        onTriggered: {
            if (puente.existe("/run/salami-redes")) { busqueda.stop(); raiz.leerRedes(); return; }
            raiz.tics = raiz.tics + 1;
            if (raiz.tics > 60) { busqueda.stop(); raiz.buscando = false; raiz.aviso = raiz.t("No se ven redes", "No networks found"); }
        }
    }
    Timer {
        id: espera
        interval: 700
        repeat: true
        onTriggered: {
            if (!puente.existe("/run/salami-red-res")) {
                raiz.tics = raiz.tics + 1;
                if (raiz.tics > 35) { espera.stop(); raiz.conectando = false; raiz.aviso = raiz.t("Sin respuesta al conectar", "No response while connecting"); }
                return;
            }
            var r = puente.leer("/run/salami-red-res");
            if (r === "") {
                raiz.tics = raiz.tics + 1;
                if (raiz.tics > 35) { espera.stop(); raiz.conectando = false; raiz.aviso = raiz.t("Sin respuesta al conectar", "No response while connecting"); }
                return;
            }
            espera.stop();
            raiz.conectando = false;
            raiz.cargarEstado();
            var msg = "";
            if (r.indexOf("ssid=") >= 0 && raiz.ipActiva !== "") msg = raiz.t("Conectado a ", "Connected to ") + raiz.redActiva;
            else if (r.indexOf("sin-ip") >= 0 || r.indexOf("ssid=") >= 0) msg = raiz.t("Asociado a ", "Associated to ") + raiz.elegida + raiz.t(", sin IP todavia (DHCP). La clave parece correcta: espera y reintenta.", ", no IP yet (DHCP). The password looks correct: wait and retry.");
            else if (r.indexOf("clave-incorrecta") >= 0) msg = raiz.t("Clave incorrecta para ", "Wrong password for ") + raiz.elegida;
            else msg = raiz.t("No se pudo conectar a ", "Could not connect to ") + raiz.elegida + raiz.t(". Comprueba la clave y la senal.", ". Check the password and the signal.");
            raiz.refrescar();
            raiz.aviso = msg;
        }
    }
    Timer {
        interval: 4000
        running: raiz.visible && !raiz.conectando
        repeat: true
        onTriggered: raiz.cargarEstado()
    }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#06100c"; opacity: 0.68 }

    // Cabecera: volver, titulo y volver a buscar.
    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc + raiz.margenLateral; rightMargin: 20 * raiz.esc + raiz.margenLateral }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.mostrar("ajustes") } }
        Column { width: cabecera.width - 104 * raiz.esc; anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: "WiFi"; color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { width: parent.width; text: raiz.conectado ? raiz.t("Conectado a " + raiz.redActiva, "Connected to " + raiz.redActiva) : (raiz.asociado ? raiz.t("Asociado sin IP", "Associated, no IP") : raiz.t("Redes y clave", "Networks and password")); color: raiz.suave; font.pixelSize: 10 * raiz.esc; elide: Text.ElideRight } }
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "⟳"; color: raiz.buscando ? raiz.acento : raiz.texto; font.pixelSize: 20 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: raiz.refrescar() } }
    }

    // Estado actual (red, IP y senal) o invitacion a tocar una red.
    Rectangle {
        id: tarjeta
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; topMargin: 16 * raiz.esc; leftMargin: 22 * raiz.esc + raiz.margenLateral; rightMargin: 22 * raiz.esc + raiz.margenLateral }
        height: 64 * raiz.esc; radius: 10 * raiz.esc
        color: "#22000000"; border.color: raiz.conectado ? Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.33) : "#33e8fff4"; border.width: 1
        Column { anchors { left: parent.left; leftMargin: 14 * raiz.esc; right: parent.right; rightMargin: 14 * raiz.esc; verticalCenter: parent.verticalCenter } spacing: 2 * raiz.esc
            Text { width: parent.width; text: raiz.asociado ? raiz.redActiva : raiz.t("Sin conexión", "Not connected"); color: raiz.texto; font.pixelSize: 16 * raiz.esc; elide: Text.ElideRight }
            Text { width: parent.width; text: raiz.conectado ? (raiz.ipActiva + (raiz.senalActiva !== "" ? "  ·  " + Math.round(Number(raiz.senalActiva)) + " dBm" : "")) : (raiz.asociado ? raiz.t("asociado, sin IP; comprueba la clave", "associated, no IP; check the password") : raiz.t("Toca una red para conectar", "Tap a network to connect")); color: raiz.suave; font.pixelSize: 10 * raiz.esc; elide: Text.ElideRight } }
    }

    Text {
        id: textoAviso
        anchors { left: parent.left; right: parent.right; top: tarjeta.bottom; topMargin: 8 * raiz.esc; leftMargin: 24 * raiz.esc + raiz.margenLateral; rightMargin: 24 * raiz.esc + raiz.margenLateral }
        text: raiz.aviso; color: raiz.conectando ? raiz.acento : "#bfe9d6"
        font.pixelSize: 11 * raiz.esc; wrapMode: Text.WordWrap; visible: raiz.aviso !== ""
    }

    Text {
        id: etiquetaRedes
        anchors { left: parent.left; top: textoAviso.visible ? textoAviso.bottom : tarjeta.bottom; topMargin: 12 * raiz.esc; leftMargin: 22 * raiz.esc + raiz.margenLateral }
        text: raiz.t("REDES", "NETWORKS") + (raiz.buscando ? "  ·  " + raiz.t("buscando…", "scanning…") : "")
        color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: etiquetaRedes.bottom; bottom: parent.bottom; bottomMargin: 46 * raiz.esc; topMargin: 8 * raiz.esc; leftMargin: 22 * raiz.esc + raiz.margenLateral; rightMargin: 22 * raiz.esc + raiz.margenLateral }
        contentWidth: width; contentHeight: col.height + 20 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            width: parent.width
            spacing: 6 * raiz.esc
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 24 * raiz.esc
                visible: !raiz.buscando && raiz.redes.length === 0
                text: raiz.t("No se ven redes. Comprueba que el WiFi este encendido y pulsa ⟳ para buscar otra vez.", "No networks found. Check that WiFi is on and press ⟳ to scan again.")
                color: raiz.suave; font.pixelSize: 12 * raiz.esc; wrapMode: Text.WordWrap
            }
            Repeater {
                model: raiz.redes
                Rectangle {
                    id: filaRed
                    property int nivel: raiz.nivel(modelData.senal)
                    width: col.width; height: 58 * raiz.esc; radius: 8 * raiz.esc
                    color: "#1a000000"; border.width: 1
                    border.color: raiz.conectado && raiz.redActiva === modelData.ssid ? Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.53) : "#2ee8fff4"
                    Item {
                        width: 16 * raiz.esc; height: 16 * raiz.esc
                        anchors { left: parent.left; leftMargin: 12 * raiz.esc; verticalCenter: parent.verticalCenter }
                        Rectangle { x: 0; y: parent.height - 5 * raiz.esc; width: 2.5 * raiz.esc; height: 5 * raiz.esc; radius: 1; color: filaRed.nivel >= 1 ? raiz.acento : "#33ffffff" }
                        Rectangle { x: 4 * raiz.esc; y: parent.height - 8 * raiz.esc; width: 2.5 * raiz.esc; height: 8 * raiz.esc; radius: 1; color: filaRed.nivel >= 2 ? raiz.acento : "#33ffffff" }
                        Rectangle { x: 8 * raiz.esc; y: parent.height - 11 * raiz.esc; width: 2.5 * raiz.esc; height: 11 * raiz.esc; radius: 1; color: filaRed.nivel >= 3 ? raiz.acento : "#33ffffff" }
                        Rectangle { x: 12 * raiz.esc; y: parent.height - 14 * raiz.esc; width: 2.5 * raiz.esc; height: 14 * raiz.esc; radius: 1; color: filaRed.nivel >= 4 ? raiz.acento : "#33ffffff" }
                    }
                    Column {
                        anchors { left: parent.left; leftMargin: 36 * raiz.esc; right: parent.right; rightMargin: 40 * raiz.esc; verticalCenter: parent.verticalCenter }
                        spacing: 1 * raiz.esc
                        Text { width: parent.width; text: modelData.ssid; color: raiz.texto; font.pixelSize: 15 * raiz.esc; elide: Text.ElideRight }
                        Text { width: parent.width; text: modelData.seg.toUpperCase() + (modelData.banda !== "" ? "  ·  " + modelData.banda : "") + "  ·  " + Math.round(modelData.senal) + " dBm"; color: raiz.suave; font.pixelSize: 10 * raiz.esc; elide: Text.ElideRight }
                    }
                    Text { anchors { right: parent.right; rightMargin: 14 * raiz.esc; verticalCenter: parent.verticalCenter } text: modelData.seg === "abierta" ? "›" : "⚿"; color: raiz.suave; font.pixelSize: 16 * raiz.esc }
                    MouseArea { anchors.fill: parent; onClicked: raiz.elegir(modelData) }
                }
            }
        }
    }

    CloseBar { esc: raiz.esc }

    // Panel de clave sobre la pagina; el teclado de pantalla queda debajo.
    Rectangle {
        id: panel
        anchors.fill: parent; color: "#e6030806"; visible: raiz.panelClave; z: 50
        MouseArea { anchors.fill: parent; onClicked: raiz.cerrarPanel() }
        Rectangle {
            id: tarjetaClave
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 44 * raiz.esc }
            width: parent.width - 44 * raiz.esc; height: 196 * raiz.esc; radius: 14 * raiz.esc
            color: "#0d1a14"; border.color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.53); border.width: 1
            MouseArea { anchors.fill: parent }
            Column {
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 22 * raiz.esc + raiz.margenLateral; rightMargin: 22 * raiz.esc + raiz.margenLateral; topMargin: 16 * raiz.esc }
                spacing: 8 * raiz.esc
                Text { width: parent.width; text: raiz.t("Clave de ", "Password for ") + raiz.elegida; color: raiz.texto; font.pixelSize: 15 * raiz.esc; elide: Text.ElideRight }
                Text { width: parent.width; text: raiz.segElegida.toUpperCase() + (raiz.bandaElegida !== "" ? "  ·  " + raiz.bandaElegida : ""); color: raiz.suave; font.pixelSize: 10 * raiz.esc; elide: Text.ElideRight }
                Rectangle {
                    width: parent.width; height: 46 * raiz.esc; radius: 9 * raiz.esc; color: "#16241d"
                    border.color: campoClave.activeFocus ? raiz.acento : "#335f7a6d"; border.width: 1
                    TextInput {
                        id: campoClave
                        anchors.fill: parent; anchors.leftMargin: 12 * raiz.esc; anchors.rightMargin: 12 * raiz.esc
                        verticalAlignment: TextInput.AlignVCenter
                        color: raiz.texto; font.pixelSize: 16 * raiz.esc
                        echoMode: TextInput.Password; passwordCharacter: "•"
                        selectByMouse: true
                        onAccepted: raiz.conectar()
                    }
                }
                Text { width: parent.width; text: raiz.panelError; color: "#ff9b8f"; font.pixelSize: 10 * raiz.esc; visible: raiz.panelError !== "" }
                Row {
                    width: parent.width; spacing: 10 * raiz.esc
                    Rectangle { width: (parent.width - 10 * raiz.esc) * 0.36; height: 42 * raiz.esc; radius: 21 * raiz.esc; color: "transparent"; border.color: "#66e8fff4"; border.width: 1
                        Text { anchors.centerIn: parent; text: raiz.t("Cancelar", "Cancel"); color: raiz.texto; font.pixelSize: 13 * raiz.esc }
                        MouseArea { anchors.fill: parent; onClicked: raiz.cerrarPanel() } }
                    Rectangle { width: (parent.width - 10 * raiz.esc) * 0.64; height: 42 * raiz.esc; radius: 21 * raiz.esc; color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.17); border.color: raiz.acento; border.width: 1
                        Text { anchors.centerIn: parent; text: raiz.t("Conectar", "Connect"); color: raiz.texto; font.pixelSize: 13 * raiz.esc }
                        MouseArea { anchors.fill: parent; onClicked: raiz.conectar() } }
                }
            }
        }
    }
}
