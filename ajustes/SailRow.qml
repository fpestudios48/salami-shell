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
    // Paleta derivada: la pagina se las pasa atadas a su propio texto/suave/borde
    // (este componente no lo carga Shell, asi que no recibe inyectar()).
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color borde: "#54ffffff"
    signal clicked()
    height: 56 * esc

    Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: 30 * esc; height: 30 * esc; radius: 15 * esc; color: "transparent"; border.color: fila.activo ? fila.acento : fila.borde; border.width: 1
        Text { anchors.centerIn: parent; text: fila.glyph; color: fila.activo ? fila.acento : fila.texto; font.pixelSize: 16 * esc } }
    Column { anchors { left: parent.left; leftMargin: 44 * esc; right: parent.right; rightMargin: 64 * esc; verticalCenter: parent.verticalCenter } spacing: 0
        Text { text: fila.titulo; color: fila.texto; font.pixelSize: 14 * esc }
        Text { text: fila.subtitulo; color: fila.suave; font.pixelSize: 10 * esc; visible: fila.subtitulo.length > 0 } }
    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.valor.length > 0 ? fila.valor : "›"; color: fila.suave; font.pixelSize: fila.valor.length > 0 ? 11 * esc : 20 * esc }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: "#22ffffff" }
    MouseArea { anchors.fill: parent; onClicked: fila.clicked() }
}
