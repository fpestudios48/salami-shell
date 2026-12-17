// Reloj.qml — pantalla de reloj/estado de vidrio (variante D)
import QtQuick
import QtQuick.Window

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }

    function fechaCorta(d) {
        var esDias = ["domingo","lunes","martes","miércoles","jueves","viernes","sábado"];
        var enDias = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"];
        var esMeses = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"];
        var enMeses = ["January","February","March","April","May","June","July","August","September","October","November","December"];
        if (raiz.idioma === "en")
            return enDias[d.getDay()] + ", " + d.getDate() + " " + enMeses[d.getMonth()] + " " + d.getFullYear();
        return esDias[d.getDay()] + ", " + d.getDate() + " de " + esMeses[d.getMonth()] + " de " + d.getFullYear();
    }

    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color borde: "#54ffffff"
    property color tinte: "#0b0b0b"
    opacity: 0
    onVisibleChanged: if (visible) { raiz.opacity = 0; entrada.start() }
    NumberAnimation { id: entrada; target: raiz; property: "opacity"; to: 1; duration: 180 }

    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-foto.jpg"; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.38 }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }

    Rectangle {
        anchors { right: parent.right; top: parent.top; rightMargin: 20 * raiz.esc; topMargin: 20 * raiz.esc }
        width: 46 * raiz.esc; height: 46 * raiz.esc; radius: 15 * raiz.esc
        color: "#2effffff"; border.color: raiz.borde; border.width: 1
        Text { anchors.centerIn: parent; text: "\u00d7"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
        MouseArea { anchors.fill: parent; onClicked: puente.salir() }
    }

    Column {
        anchors.centerIn: parent
        spacing: 6 * raiz.esc
        Text { id: hora; anchors.horizontalCenter: parent.horizontalCenter; text: "--:--"; color: "#ffffff"; font.pixelSize: 96 * raiz.esc; font.weight: Font.Light }
        Text { id: seg; anchors.horizontalCenter: parent.horizontalCenter; text: "--"; color: raiz.suave; font.pixelSize: 20 * raiz.esc; font.letterSpacing: 4 * raiz.esc }
        Text { id: fecha; anchors.horizontalCenter: parent.horizontalCenter; text: ""; color: raiz.suave; font.pixelSize: 16 * raiz.esc }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 96 * raiz.esc; height: 1; color: "#66ffffff"; }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.t("Batería ", "Battery ") + (puente.leer("/sys/class/power_supply/qcom-battmgr-bat/capacity") || "?") + " %"; color: raiz.suave; font.pixelSize: 14 * raiz.esc }
    }

    Timer {
        interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: {
            var d = new Date();
            hora.text = Qt.formatTime(d, "HH:mm");
            seg.text = Qt.formatTime(d, "ss");
            var dias = ["domingo","lunes","martes","miércoles","jueves","viernes","sábado"];
            var meses = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"];
            fecha.text = raiz.fechaCorta(d);
        }
    }
}
