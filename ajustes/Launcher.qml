// Launcher.qml — lanzador Sailfish: acciones utiles + aplicaciones .desktop reales.
import QtQuick

Item {
    id: raiz
    property real esc: width / 432.0
    property color acento: "#7fe6c0"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property var apps: []

    function cargar() {
        var s = puente.leer("/run/salami-apps");
        var arr = [];
        if (s) { var ls = s.split("\n"); for (var i=0;i<ls.length;i++){ var p=ls[i].split("|"); if(p.length>=4 && p[0]==="A") arr.push({name:p[1], glyph:p[2], cmd:p[3]}); } }
        apps = arr;
    }
    // Pagina residente: al mostrarse se refresca la lista, no al cargarse.
    onVisibleChanged: if (visible) { puente.cmd("/usr/local/bin/salami-apps"); carga.start() }

    opacity: 1
    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-ui.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#030b08"; opacity: 0.70 }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "×"; color: raiz.texto; font.pixelSize: 22 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { id: hora; text: "--:--"; color: raiz.texto; font.pixelSize: 26 * raiz.esc; font.weight: Font.Light }
            Text { text: "Aplicaciones"; color: raiz.suave; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc } }
    }
    Timer { interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: hora.text = Qt.formatTime(new Date(), "HH:mm") }
    Timer { id: carga; interval: 700; repeat: false; onTriggered: raiz.cargar() }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; topMargin: 18 * raiz.esc }
        contentWidth: width; contentHeight: rejilla.height + 70 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Grid {
            id: rejilla; width: parent.width - 36 * raiz.esc; x: 18 * raiz.esc; columns: 3; spacing: 14 * raiz.esc
            Repeater { model: raiz.apps
                Item { width: (rejilla.width - 28 * raiz.esc) / 3; height: 96 * raiz.esc
                    Rectangle { anchors.fill: parent; color: "#22000000"; border.color: "#44e8fff4"; border.width: 1; radius: 4 * raiz.esc }
                    Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 14 * raiz.esc } text: modelData.glyph; color: raiz.acento; font.pixelSize: 28 * raiz.esc }
                    Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 * raiz.esc } width: parent.width - 8 * raiz.esc; text: modelData.name; color: raiz.texto; font.pixelSize: 10 * raiz.esc; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                    MouseArea { anchors.fill: parent; onClicked: { puente.salir(); puente.cmd(modelData.cmd) } }
                }
            }
        }
    }
    CloseBar { esc: raiz.esc }
}
