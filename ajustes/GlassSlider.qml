// GlassSlider.qml — deslizador horizontal de vidrio
import QtQuick

Item {
    id: s
    property real esc: 1
    property real value: 0.5
    property color acento: "#a8f5d0"
    signal committed(real v)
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
        width: 22 * esc; height: 22 * esc; radius: 11 * esc; color: "#f4fff9"
        border.color: "#99c8ffe8"; border.width: 1
    }
    MouseArea {
        anchors.fill: parent
        onPositionChanged: {
            if (!pressed) return;
            s.value = Math.max(0, Math.min(1, mouse.x / width));
        }
        onReleased: s.committed(s.value)
        // Un toque tambien fija el valor: en un movil arrastrar el dedo es mas
        // torpe que tocar el punto, y antes el toque no hacia nada.
        onClicked: {
            s.value = Math.max(0, Math.min(1, mouse.x / width));
            s.committed(s.value);
        }
    }
}
