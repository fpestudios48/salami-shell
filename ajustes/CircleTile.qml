// CircleTile.qml — icono circular de vidrio (estilo Sailfish, variante D).
import QtQuick

Item {
    id: tile
    property real esc: 1
    property string glyph: "○"
    property string icono: ""
    property string label: "Acción"
    property bool active: false
    property bool disponible: true
    property color acento: "#7fe6c0"
    // Paleta derivada que pasa la pagina (Panel.qml); ver Shell.inyectar().
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color tinte: "#0b0b0b"
    property color borde: "#33ffffff"
    signal clicked()
    width: 84 * esc; height: 94 * esc
    opacity: disponible ? 1 : 0.35

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0; width: 58 * esc; height: 58 * esc; radius: 29 * esc
        color: tile.active ? Qt.rgba(tile.acento.r, tile.acento.g, tile.acento.b, 0.16)
                           : Qt.rgba(tile.tinte.r, tile.tinte.g, tile.tinte.b, 0.42)
        border.color: tile.active ? Qt.rgba(tile.acento.r, tile.acento.g, tile.acento.b, 0.80)
                                  : Qt.rgba(tile.acento.r, tile.acento.g, tile.acento.b, 0.18)
        border.width: (tile.active ? 1.4 : 1.2) * esc
        // Anillo interior del activo (firma de D)
        Rectangle {
            visible: tile.active
            anchors.centerIn: parent
            width: 48 * esc; height: 48 * esc; radius: 24 * esc
            color: "transparent"
            border.color: Qt.rgba(tile.acento.r, tile.acento.g, tile.acento.b, 0.35)
            border.width: 1 * esc
        }
        LineIcon {
            visible: tile.icono !== ""
            anchors.centerIn: parent
            width: 21 * esc; height: 21 * esc
            tipo: tile.icono
            color: tile.active ? tile.acento : tile.texto
            grosor: 1.6
        }
        Text {
            visible: tile.icono === ""
            anchors.centerIn: parent
            text: tile.glyph; color: tile.active ? tile.acento : tile.texto; font.pixelSize: 24 * esc
        }
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 64 * esc }
        text: tile.label; color: tile.suave; font.pixelSize: 10 * esc
    }
    // Retorno haptico al tocar cualquier tile (hardware verificado el 2026-12-09).
    MouseArea { anchors.fill: parent; enabled: tile.disponible;
        onPressed: puente.orden("vibra", [20])
        onClicked: tile.clicked() }
}
