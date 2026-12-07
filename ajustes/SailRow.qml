// SailRow.qml — fila plana estilo Sailfish (icono, título, valor, separador).
import QtQuick

Item {
    id: fila
    property real esc: 1
    property string glyph: "○"
    property string titulo: "Ajuste"
    property string subtitulo: ""
    property string valor: ""
    property bool activo: false
    property color acento: "#7fe6c0"
    signal clicked()
    height: 56 * esc

    Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: 30 * esc; height: 30 * esc; radius: 15 * esc; color: "transparent"; border.color: fila.activo ? fila.acento : "#88e8fff4"; border.width: 1
        Text { anchors.centerIn: parent; text: fila.glyph; color: fila.activo ? fila.acento : "#e8f5ee"; font.pixelSize: 16 * esc } }
    Column { anchors { left: parent.left; leftMargin: 44 * esc; right: parent.right; rightMargin: 64 * esc; verticalCenter: parent.verticalCenter } spacing: 0
        Text { text: fila.titulo; color: "#f2fbf6"; font.pixelSize: 14 * esc }
        Text { text: fila.subtitulo; color: "#9fb9ad"; font.pixelSize: 10 * esc; visible: fila.subtitulo.length > 0 } }
    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.valor.length > 0 ? fila.valor : "›"; color: "#9fb9ad"; font.pixelSize: fila.valor.length > 0 ? 11 * esc : 20 * esc }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: "#22ffffff" }
    MouseArea { anchors.fill: parent; onClicked: fila.clicked() }
}
