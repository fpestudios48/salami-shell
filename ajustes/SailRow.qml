// SailRow.qml — fila plana estilo Sailfish (icono, título, valor, separador).
// Variante D: con `icono` (tipo de LineIcon) la fila va sin anillo y con icono de
// trazo limpio; sin `icono` conserva el glifo en circulo de las paginas antiguas.
import QtQuick

Item {
    id: fila
    property real esc: 1
    property string glyph: "○"
    property string icono: ""
    property string titulo: "Ajuste"
    property string subtitulo: ""
    property string valor: ""
    property bool activo: false
    property color acento: "#7fe6c0"
    // Paleta derivada: la pagina se las pasa atadas a su propio texto/suave/borde
    // (este componente no lo carga Shell, asi que no recibe inyectar()).
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color borde: "#33ffffff"
    signal clicked()
    height: 56 * esc

    // Icono de trazo limpio (variante D, sin anillo)
    LineIcon {
        visible: fila.icono !== ""
        anchors { left: parent.left; leftMargin: 1.5 * esc; verticalCenter: parent.verticalCenter }
        width: 19 * esc; height: 19 * esc
        tipo: fila.icono
        color: fila.activo ? fila.acento : fila.texto
        grosor: 1.8
    }
    // Variante clasica (paginas sin icono): anillo + glifo
    Rectangle {
        visible: fila.icono === ""
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: 30 * esc; height: 30 * esc; radius: 15 * esc; color: "transparent"
        border.color: fila.activo ? fila.acento : fila.borde; border.width: 1
        Text { anchors.centerIn: parent; text: fila.glyph; color: fila.activo ? fila.acento : fila.texto; font.pixelSize: 16 * esc }
    }
    Column {
        anchors { left: parent.left; leftMargin: (fila.icono !== "" ? 32 : 44) * esc; right: parent.right;
                  rightMargin: fila.valor.length > 0 ? 120 * esc : 64 * esc; verticalCenter: parent.verticalCenter }
        spacing: 0
        Text { text: fila.titulo; color: fila.texto; font.pixelSize: 14 * esc; width: parent.width; elide: Text.ElideRight }
        Text { text: fila.subtitulo; color: fila.suave; font.pixelSize: 10 * esc; visible: fila.subtitulo.length > 0; width: parent.width; elide: Text.ElideRight }
    }
    Text {
        visible: fila.valor.length > 0
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: fila.valor
        color: fila.suave
        font.pixelSize: 11 * esc
    }
    LineIcon {
        visible: fila.icono !== "" && fila.valor.length === 0
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 14 * esc; height: 18 * esc
        tipo: "next"; color: fila.suave; grosor: 1.8
    }
    Text {
        visible: fila.icono === "" && fila.valor.length === 0
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: "›"; color: fila.suave; font.pixelSize: 20 * esc
    }
    // Separador con fundido a la derecha (variante D)
    Rectangle {
        visible: fila.icono !== ""
        anchors { left: parent.left; leftMargin: 32 * esc; right: parent.right; bottom: parent.bottom }
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#29ffffff" }
            GradientStop { position: 0.75; color: "#1affffff" }
            GradientStop { position: 1; color: "#00ffffff" }
        }
    }
    Rectangle { visible: fila.icono === ""; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: "#22ffffff" }
    MouseArea { anchors.fill: parent; onClicked: fila.clicked() }
}
