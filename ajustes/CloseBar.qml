// CloseBar.qml — boton de cierre al alcance del pulgar.
import QtQuick

Rectangle {
    id: barra
    property real esc: 1
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 44 * esc
    color: "#33000000"
    border.color: "#33e8fff4"; border.width: 1
    Text { anchors.centerIn: parent; text: "Cerrar"; color: "#f2fbf6"; font.pixelSize: 13 * esc }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }
}
