// Eventos.qml — Notificaciones: historial propio de la shell, fondo difuminado.
import QtQuick
import QtQuick.Effects

Item {
    id: raiz
    property real esc: width / 432.0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#f2fbf6"
    property color suave: "#a9c3b7"
    property string idioma: puente.idioma()
    property var notifs: []

    function t(es, en) { return idioma === "en" ? en : es; }

    function cargar() {
        var s = puente.leer("/run/salami-notifs")
        var a = []
        if (s) {
            var l = s.split("\n")
            for (var i = 0; i < l.length; i++) {
                if (l[i] === "") continue
                var p = l[i].split("|")
                if (p.length < 3) continue
                var d = new Date(Number(p[0]) * 1000)
                a.push({ id: p[0], hora: Qt.formatTime(d, "HH:mm"), titulo: p[1], cuerpo: p[2] })
            }
        }
        notifs = a
    }
    onVisibleChanged: if (visible) cargar()
    Timer { interval: 1500; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.cargar() }

    function fechaCorta(d) {
        var esDias = ["domingo","lunes","martes","miércoles","jueves","viernes","sábado"]
        var enDias = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
        var esMeses = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"]
        var enMeses = ["January","February","March","April","May","June","July","August","September","October","November","December"]
        if (raiz.idioma === "en") return enDias[d.getDay()] + ", " + d.getDate() + " " + enMeses[d.getMonth()] + " " + d.getFullYear()
        return esDias[d.getDay()] + ", " + d.getDate() + " de " + esMeses[d.getMonth()] + " de " + d.getFullYear()
    }

    // Fondo difuminado con la imagen del tema.
    Image { id: fondoImg; anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false }
    MultiEffect { anchors.fill: parent; source: fondoImg; blurEnabled: true; blur: 1.0; blurMax: 48; saturation: 0.55; brightness: -0.28 }
    Rectangle { anchors.fill: parent; color: "#03100c"; opacity: 0.60 }
    MouseArea { anchors.fill: parent; onClicked: puente.mostrar("panel") }

    Row {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        Column { spacing: 1 * raiz.esc
            Text { id: hora; text: "--:--"; color: raiz.texto; font.pixelSize: 34 * raiz.esc; font.weight: Font.Light }
            Text { id: fecha; text: ""; color: raiz.suave; font.pixelSize: 11 * raiz.esc } }
        Item { width: parent.width - 250 * raiz.esc; height: 1 }
        Rectangle { width: 42 * raiz.esc; height: 42 * raiz.esc; radius: 21 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "×"; color: raiz.texto; font.pixelSize: 24 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
    }
    Timer { interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: { var d = new Date(); hora.text = Qt.formatTime(d, "HH:mm"); fecha.text = raiz.fechaCorta(d) } }

    Text {
        anchors { left: parent.left; top: parent.top; topMargin: 110 * raiz.esc; leftMargin: 22 * raiz.esc }
        text: raiz.t("NOTIFICACIONES", "NOTIFICATIONS"); color: raiz.acento; font.pixelSize: 13 * raiz.esc; font.letterSpacing: 4 * raiz.esc
    }
    Text {
        anchors { left: parent.left; top: parent.top; topMargin: 138 * raiz.esc; leftMargin: 22 * raiz.esc }
        text: raiz.notifs.length === 0 ? raiz.t("Sin notificaciones", "No notifications") : (raiz.notifs.length + raiz.t(raiz.notifs.length === 1 ? " notificacion" : " notificaciones", raiz.notifs.length === 1 ? " notification" : " notifications"))
        color: raiz.texto; font.pixelSize: 22 * raiz.esc; font.weight: Font.Light
    }
    Text {
        visible: raiz.notifs.length > 0
        anchors { right: parent.right; top: parent.top; topMargin: 146 * raiz.esc; rightMargin: 22 * raiz.esc }
        text: raiz.t("Limpiar", "Clear"); color: raiz.acento; font.pixelSize: 12 * raiz.esc
        MouseArea { anchors.fill: parent; anchors.margins: -10 * raiz.esc; onClicked: { puente.cmd("/usr/local/bin/salami-notifs-limpiar"); raiz.cargar() } }
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 178 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
        height: Math.min(parent.height - 178 * raiz.esc - 46 * raiz.esc, lista.height)
        contentWidth: width; contentHeight: lista.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        // Salir tocando el fondo (solo cuando la lista no llena la pantalla, para no romper el scroll).
        MouseArea { anchors.fill: parent; enabled: lista.height <= parent.height; onClicked: puente.mostrar("panel") }
        Column {
            id: lista; width: parent.width; spacing: 10 * raiz.esc
            Repeater {
                model: raiz.notifs
                delegate: Rectangle {
                    width: lista.width; height: 78 * raiz.esc; radius: 16 * raiz.esc
                    color: Qt.rgba(0.04, 0.07, 0.06, 0.78)
                    border.color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.35); border.width: 1
                    Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom; leftMargin: 0 } width: 3 * raiz.esc; radius: 2 * raiz.esc; color: raiz.acento }
                    Text { anchors { left: parent.left; top: parent.top; leftMargin: 16 * raiz.esc; topMargin: 10 * raiz.esc } text: modelData.titulo; color: raiz.texto; font.pixelSize: 14 * raiz.esc; font.weight: Font.Medium }
                    Text {
                        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 30 * raiz.esc; leftMargin: 16 * raiz.esc; rightMargin: 52 * raiz.esc }
                        text: modelData.cuerpo; color: raiz.suave; font.pixelSize: 11 * raiz.esc; elide: Text.ElideRight; wrapMode: Text.WordWrap; maximumLineCount: 2
                    }
                    Text { anchors { right: parent.right; top: parent.top; rightMargin: 14 * raiz.esc; topMargin: 11 * raiz.esc } text: modelData.hora; color: raiz.suave; font.pixelSize: 10 * raiz.esc }
                    MouseArea { anchors.fill: parent; onClicked: { puente.cmd("/usr/local/bin/salami-notifs-quitar " + modelData.id); raiz.cargar() } }
                }
            }
        }
    }

    Text {
        visible: raiz.notifs.length === 0
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 300 * raiz.esc }
        text: raiz.t("Aqui aparecen los avisos de la shell", "Shell notifications appear here"); color: raiz.suave; font.pixelSize: 12 * raiz.esc
    }

    CloseBar { esc: raiz.esc }
}