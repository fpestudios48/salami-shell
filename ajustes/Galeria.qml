// Galeria.qml — fotos tomadas por la camara.
import QtQuick

Item {
    id: raiz
    property real esc: width / 432.0
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property var fotos: []
    property string abierta: ""

    function cargar() {
        var s = puente.leer("/run/salami-fotos"); var a = [];
        if (s) { var l = s.split("\n"); for (var i=0;i<l.length;i++){ var p=l[i].split("|"); if(p.length>=2) a.push({ruta:p[0], nombre:p[1]}); } }
        fotos = a;
    }
    onVisibleChanged: if (visible) { puente.cmd("/usr/local/bin/salami-fotos-list"); carga.start() }
    Timer { id: carga; interval: 500; repeat: false; onTriggered: raiz.cargar() }

    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-ui.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#030b08"; opacity: 0.72 }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "×"; color: raiz.texto; font.pixelSize: 22 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: "Fotos"; color: raiz.texto; font.pixelSize: 26 * raiz.esc; font.weight: Font.Light }
            Text { text: "Toca una foto para verla"; color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    GridView {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 48 * raiz.esc; topMargin: 14 * raiz.esc; leftMargin: 14 * raiz.esc; rightMargin: 14 * raiz.esc }
        cellWidth: width / 3; cellHeight: cellWidth * 1.25; clip: true
        model: raiz.fotos
        delegate: Item { width: GridView.view.cellWidth; height: GridView.view.cellHeight
            Image { anchors.fill: parent; anchors.margins: 3 * raiz.esc; source: "file://" + modelData.ruta; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true }
            Rectangle { anchors.fill: parent; color: "transparent"; border.color: "#44e8fff4"; border.width: 1 }
            MouseArea { anchors.fill: parent; onClicked: raiz.abierta = "file://" + modelData.ruta }
        }
    }
    Text { visible: raiz.fotos.length === 0; anchors.centerIn: parent; text: "Sin fotos"; color: raiz.suave; font.pixelSize: 14 * raiz.esc }

    Rectangle { anchors.fill: parent; visible: raiz.abierta !== ""; color: "#0a0f0c"; z: 20
        Image { anchors.fill: parent; source: raiz.abierta; fillMode: Image.PreserveAspectFit; asynchronous: true }
        MouseArea { anchors.fill: parent; onClicked: raiz.abierta = "" } }

    CloseBar { esc: raiz.esc }
}
