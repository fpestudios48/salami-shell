// CloseBar.qml — boton de cierre al alcance del pulgar (ES/EN).
import QtQuick

Rectangle {
    id: barra
    property real esc: 1
    property string idioma: puente.idioma()
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 44 * esc
    color: "#33000000"
    border.color: "#33e8fff4"; border.width: 1
    Text { anchors.centerIn: parent; text: barra.idioma === "en" ? "Close" : "Cerrar"; color: "#f2fbf6"; font.pixelSize: 13 * esc }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }
}
