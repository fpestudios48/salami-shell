// CircleTile.qml — icono circular estilo Sailfish, sin tarjeta.
import QtQuick

Item {
    id: tile
    property real esc: 1
    property string glyph: "○"
    property string label: "Acción"
    property bool active: false
    property bool disponible: true
    signal clicked()
    width: 84 * esc; height: 94 * esc
    opacity: disponible ? 1 : 0.35

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0; width: 58 * esc; height: 58 * esc; radius: 29 * esc
        color: tile.active ? "#33a8f5d0" : "transparent"
        border.color: tile.active ? "#a8f5d0" : "#aae8fff4"
        border.width: 1.5 * esc
        Text { anchors.centerIn: parent; text: tile.glyph; color: tile.active ? "#a8f5d0" : "#f4fff9"; font.pixelSize: 24 * esc }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 64 * esc }
        text: tile.label; color: "#d8e9e0"; font.pixelSize: 10 * esc
    }
    MouseArea { anchors.fill: parent; enabled: tile.disponible; onClicked: tile.clicked() }
}