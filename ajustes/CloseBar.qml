// CloseBar.qml — boton de cierre al alcance del pulgar (ES/EN).
import QtQuick

Rectangle {
    id: barra
    property real esc: 1
    property string idioma: puente.idioma()
    // Paleta derivada que pasa la pagina; la barra no pasa por inyectar().
    property color texto: "#ffffff"
    property color bordeSuave: "#33ffffff"
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 44 * esc
    color: "#33000000"
    border.color: barra.bordeSuave; border.width: 1
    Text { anchors.centerIn: parent; text: barra.idioma === "en" ? "Close" : "Cerrar"; color: barra.texto; font.pixelSize: 13 * esc }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }
}
