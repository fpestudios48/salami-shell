// GlassSlider.qml — deslizador horizontal de vidrio
import QtQuick

Item {
    id: s
    property real esc: 1
    property real value: 0.5
    property color acento: "#7fe6c0"
    // Paleta derivada que pasa la pagina; el componente no pasa por inyectar().
    property color texto: "#ffffff"
    property color borde: "#54ffffff"
    signal committed(real v)
    property bool arrastrando: false
    height: 30 * esc
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 7 * esc; radius: 4 * esc; color: "#33ffffff"
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * s.value; height: 7 * esc; radius: 4 * esc; color: s.acento
    }
    Rectangle {
        x: parent.width * s.value - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 22 * esc; height: 22 * esc; radius: 11 * esc; color: s.texto
        border.color: s.borde; border.width: 1
    }
    MouseArea {
        anchors.fill: parent
        onPressed: s.arrastrando = true
        onPositionChanged: {
            if (!pressed) return;
            s.value = Math.max(0, Math.min(1, mouse.x / width));
        }
        onReleased: { s.arrastrando = false; s.committed(s.value) }
        onCanceled: s.arrastrando = false
        // Un toque tambien fija el valor: en un movil arrastrar el dedo es mas
        // torpe que tocar el punto, y antes el toque no hacia nada.
        onClicked: {
            s.value = Math.max(0, Math.min(1, mouse.x / width));
            s.committed(s.value);
        }
    }
}
