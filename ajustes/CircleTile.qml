// CircleTile.qml — icono circular estilo Sailfish, sin tarjeta.
import QtQuick

Item {
    id: tile
    property real esc: 1
    property string glyph: "○"
    property string label: "Acción"
    property bool active: false
    property bool disponible: true
    property color acento: "#7fe6c0"
    // Paleta derivada que pasa la pagina (Panel.qml); ver Shell.inyectar().
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color borde: "#54ffffff"
    signal clicked()
    width: 84 * esc; height: 94 * esc
    opacity: disponible ? 1 : 0.35

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0; width: 58 * esc; height: 58 * esc; radius: 29 * esc
        color: tile.active ? Qt.rgba(tile.acento.r, tile.acento.g, tile.acento.b, 0.20) : "transparent"
        border.color: tile.active ? tile.acento : tile.borde
        border.width: 1.5 * esc
        Text { anchors.centerIn: parent; text: tile.glyph; color: tile.active ? tile.acento : tile.texto; font.pixelSize: 24 * esc }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 64 * esc }
        text: tile.label; color: tile.suave; font.pixelSize: 10 * esc
    }
    // Retorno haptico al tocar cualquier tile (hardware verificado el 2026-12-09).
    MouseArea { anchors.fill: parent; enabled: tile.disponible;
        onPressed: puente.cmd("/usr/local/bin/salami-vibra 20")
        onClicked: tile.clicked() }
}
