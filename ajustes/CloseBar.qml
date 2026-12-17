// CloseBar.qml — boton de cierre al alcance del pulgar (ES/EN), vidrio teal de D.
import QtQuick

Rectangle {
    id: barra
    property real esc: 1
    property string idioma: puente.idioma()
    // Paleta derivada que pasa la pagina; la barra no pasa por inyectar().
    property color texto: "#ffffff"
    property color tinte: "#0b0b0b"
    property color bordeSuave: "#33ffffff"
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 44 * esc
    color: Qt.rgba(barra.tinte.r, barra.tinte.g, barra.tinte.b, 0.60)
    border.width: 0
    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: barra.bordeSuave }
    Text { anchors.centerIn: parent; text: barra.idioma === "en" ? "Close" : "Cerrar"; color: barra.texto; font.pixelSize: 13 * esc }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }
}
