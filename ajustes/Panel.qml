// Panel.qml — Top Menu estilo Sailfish: pantalla completa desde el borde superior.
import QtQuick
import QtQuick.Effects

Item {
    id: raiz
    property real esc: width / 432.0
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
    property bool audioOk: false
    property int notifs: 0
    property string wifi: ""
    property string bat: "?"
    property string idioma: puente.idioma()
    // Raiz de Shell.qml, inyectada al cargar. Un toque en "Eventos" es una
    // navegacion explicita: sustituye este panel, no lo cierra.
    property Item shellRaiz
    function irPanel(m) { if (shellRaiz) shellRaiz.abrirPanel(m); else puente.mostrar(m) }

    function fechaCorta(d) {
        var esDias = ["domingo","lunes","martes","miércoles","jueves","viernes","sábado"];
        var enDias = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"];
        var esMeses = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"];
        var enMeses = ["January","February","March","April","May","June","July","August","September","October","November","December"];
        if (raiz.idioma === "en")
            return enDias[d.getDay()] + ", " + d.getDate() + " " + enMeses[d.getMonth()] + " " + d.getFullYear();
        return esDias[d.getDay()] + ", " + d.getDate() + " de " + esMeses[d.getMonth()] + " de " + d.getFullYear();
    }

    function t(es, en) { return idioma === "en" ? en : es; }

    // La pagina es residente: al mostrarse entra deslizando desde arriba.
    onVisibleChanged: if (visible) { contenido.y = -contenido.height; Qt.callLater(function() { contenido.y = 0 }) }

    // Fondo real del tema desenfocado + velo del color del tema (D "vidrio humo")
    Image { id: fondoImg; anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false }
    MultiEffect { anchors.fill: parent; source: fondoImg; blurEnabled: true; blur: 1.0; blurMax: 48 }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.36 }

    function actualizar() {
        // F12: las consultas al shell van en segundo plano; el valor llega al
        // callback sin bloquear el hilo de la GUI.
        puente.ordenAsync("volumen-estado", [], function(s) {
            raiz.audioOk = s !== "";
        })
        btOk = puente.existe("/sys/class/bluetooth/hci0");
        // Contador propio de la shell (pagina de Notificaciones): una consulta
        // por refresco, no una por linea del estado. El else-if de wifi/bat
        // colgaba del if del contador y no se ejecutaba nunca.
        var ns = puente.leer("/run/salami/notifs");
        raiz.notifs = ns === "" ? 0 : ns.split("\n").length
        var s = puente.leer("/run/salami/estado");
        if (!s) return;
        var lineas = s.split("\n");
        for (var i = 0; i < lineas.length; i++) {
            var p = lineas[i].split("=");
            if (p.length < 2) continue;
            if (p[0] === "brillo" && !brillo.arrastrando) brillo.value = Number(p[1]) / 100.0;
            else if (p[0] === "volumen" && !volumen.arrastrando) volumen.value = Number(p[1]) / 100.0;
            else if (p[0] === "bt") btActivo = (p[1] === "yes");
            else if (p[0] === "notifs") notifs = Number(p[1]);
            else if (p[0] === "wifi") wifi = p[1];
            else if (p[0] === "bat") bat = p[1];
        }
    }
    Timer { interval: 3000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizar() }
    Timer { id: refresco; interval: 700; repeat: false; onTriggered: raiz.actualizar() }

    Item {
        id: contenido
        anchors.fill: parent
        y: -height
        Behavior on y { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

        Row {
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
            Column { spacing: 1 * raiz.esc
                Text { id: hora; text: "--:--"; color: raiz.texto; font.pixelSize: 34 * raiz.esc; font.weight: Font.Light }
                Text { id: fecha; text: ""; color: raiz.suave; font.pixelSize: 11 * raiz.esc } }
            Item { width: parent.width - 250 * raiz.esc; height: 1 }
            Rectangle { width: 42 * raiz.esc; height: 42 * raiz.esc; radius: 21 * raiz.esc
                color: Qt.rgba(raiz.tinte.r, raiz.tinte.g, raiz.tinte.b, 0.42)
                border.color: raiz.bordeSuave; border.width: 1.2 * raiz.esc
                LineIcon { anchors.centerIn: parent; width: 20 * raiz.esc; height: 20 * raiz.esc; tipo: "close"; color: raiz.texto; grosor: 1.8 }
                // (2026-12-10) Aqui habia un toque a pantalla completa que ocultaba la shell; un
                // deslizamiento contaba como toque y la cerraba. Para cerrar esta el boton Cerrar.
            }
        }
        Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { var d = new Date(); hora.text = Qt.formatTime(d, "HH:mm"); var dias = ["domingo","lunes","martes","miércoles","jueves","viernes","sábado"]; var meses = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"]; fecha.text = raiz.fechaCorta(d) } }

        Text {
            anchors { left: parent.left; top: parent.top; topMargin: 108 * raiz.esc; leftMargin: 22 * raiz.esc }
            text: "SALAMI"; color: raiz.acento; font.pixelSize: 13 * raiz.esc; font.letterSpacing: 4 * raiz.esc
        }

        Text {
            anchors { right: parent.right; top: parent.top; topMargin: 110 * raiz.esc; rightMargin: 22 * raiz.esc }
            text: (raiz.wifi !== "" ? "WiFi " + raiz.wifi : raiz.t("Sin red", "No network")) + "  ·  " + raiz.bat + "%"
            color: raiz.suave; font.pixelSize: 11 * raiz.esc
        }

        Grid {
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 138 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
            columns: 4; rowSpacing: 10 * raiz.esc
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "bluetooth"; label: "Bluetooth"; active: raiz.btActivo; disponible: raiz.btOk; onClicked: { puente.orden("bt", []); refresco.start() } }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "rotate"; label: raiz.t("Girar foto", "Rotate photo"); onClicked: puente.orden("foto-rotar", []) }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "capture"; label: raiz.t("Captura", "Shot"); onClicked: puente.orden("shot", []) }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "gear"; label: raiz.t("Ajustes", "Settings"); onClicked: puente.mostrar("ajustes") }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "camera"; label: raiz.t("Cámara", "Camera"); onClicked: puente.mostrar("camara") }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "terminal"; label: "Terminal"; onClicked: { puente.salir(); puente.orden("terminal", []) } }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "grid"; label: "Apps"; onClicked: puente.mostrar("launcher") }
            CircleTile { esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; suave: raiz.suave; tinte: raiz.tinte; borde: raiz.borde; icono: "bell"; label: raiz.t("Notificaciones", "Notifications"); onClicked: raiz.irPanel("eventos") }
        }

        Column {
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 360 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
            spacing: 2 * raiz.esc
            Text { text: raiz.t("Brillo", "Brightness"); color: raiz.suave; font.pixelSize: 11 * raiz.esc }
            GlassSlider { id: brillo; width: parent.width; esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; borde: raiz.borde;
                onCommitted: function(v) { puente.orden("brillo", [Math.round(v * 100)]) } }
            Text { visible: raiz.audioOk; text: raiz.t("Volumen", "Volume"); color: raiz.suave; font.pixelSize: 11 * raiz.esc; topPadding: 8 * raiz.esc }
            Text { visible: !raiz.audioOk; text: raiz.t("Sin salida de audio", "No audio output"); color: raiz.suave; font.pixelSize: 10 * raiz.esc; topPadding: 6 * raiz.esc }
            GlassSlider { id: volumen; visible: raiz.audioOk; width: parent.width; esc: raiz.esc; acento: raiz.acento; texto: raiz.texto; borde: raiz.borde;
                onCommitted: function(v) { puente.orden("volumen", [Math.round(v * 100)]) } }
        }

        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 500 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc } height: 1; color: "#33ffffff" }

        Row {
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 526 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
            spacing: 18 * raiz.esc
            Text { text: raiz.t("Notificaciones", "Notifications"); color: raiz.texto; font.pixelSize: 16 * raiz.esc; MouseArea { anchors.fill: parent; onClicked: raiz.irPanel("eventos") } }
            Item { width: parent.width - 210 * raiz.esc; height: 1 }
            Text { text: raiz.notifs > 0 ? (raiz.notifs + raiz.t(" notificaciones", " notifications")) : raiz.t("Sin notificaciones", "No notifications"); color: raiz.suave; font.pixelSize: 11 * raiz.esc }
        }
    }
    CloseBar { esc: raiz.esc; texto: raiz.texto; tinte: raiz.tinte; bordeSuave: raiz.bordeSuave }
}
