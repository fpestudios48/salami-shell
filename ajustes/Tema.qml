// Tema.qml — personalizacion: color de acento y fondo (turquesa, rojo, fucsia).
import QtQuick

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property color acento: "#7fe6c0"
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color tinte: "#0b0b0b"
    property color borde: "#54ffffff"
    property color bordeSuave: "#33ffffff"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property string colorActivo: "turquesa"
    property string idioma: puente.idioma()
    property string fondoActivo: "turquesa"
    property var colores: [
        { id: "turquesa", nombre: "Turquesa", hex: "#7fe6c0" },
        { id: "rojo", nombre: "Rojo", hex: "#ff8a8a" },
        { id: "fucsia", nombre: "Fucsia", hex: "#e9a6ff" }
    ]

    function t(es, en) { return idioma === "en" ? en : es; }

    function actualizar() {
        var s = puente.leer("/run/salami/tema-estado");
        var c = "turquesa", f = "turquesa";
        if (s) {
            var l = s.split("\n");
            for (var i = 0; i < l.length; i++) {
                var p = l[i].split("=");
                if (p.length === 2 && p[0] === "color") c = p[1];
                if (p.length === 2 && p[0] === "fondo") f = p[1];
            }
        }
        colorActivo = c; fondoActivo = f;
    }
    Timer { interval: 900; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizar() }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.50 }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: raiz.borde; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Personalización", "Personalisation"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Color y fondo", "Colour and wallpaper"); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 46 * raiz.esc; topMargin: 16 * raiz.esc }
        contentWidth: width; contentHeight: col.height + 30 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            x: 22 * raiz.esc; width: parent.width - 44 * raiz.esc; spacing: 14 * raiz.esc
            Text { text: raiz.t("COLOR DE ACENTO", "ACCENT COLOUR"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 4 * raiz.esc }
            Row {
                spacing: 20 * raiz.esc
                Repeater {
                    model: raiz.colores
                    delegate: Column {
                        spacing: 6 * raiz.esc
                        Rectangle {
                            width: 62 * raiz.esc; height: 62 * raiz.esc; radius: 31 * raiz.esc
                            color: modelData.hex
                            border.color: raiz.colorActivo === modelData.id ? raiz.texto : "#33ffffff"
                            border.width: raiz.colorActivo === modelData.id ? 2 : 1
                            MouseArea { anchors.fill: parent; onClicked: { puente.orden("tema", ["color", modelData.id]); raiz.actualizar() } }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.nombre; color: raiz.colorActivo === modelData.id ? raiz.texto : raiz.suave; font.pixelSize: 10 * raiz.esc }
                    }
                }
            }
            Text { text: raiz.t("FONDO", "WALLPAPER"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 10 * raiz.esc }
            Row {
                spacing: 14 * raiz.esc
                Repeater {
                    model: raiz.colores
                    delegate: Rectangle {
                        width: 112 * raiz.esc; height: 196 * raiz.esc; radius: 14 * raiz.esc; clip: true
                        color: raiz.tinte
                        border.color: raiz.fondoActivo === modelData.id ? raiz.acento : "#33ffffff"
                        border.width: raiz.fondoActivo === modelData.id ? 2 : 1
                        Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondos/fondo-" + modelData.id + ".png"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Text { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 7 * raiz.esc } horizontalAlignment: Text.AlignHCenter; text: modelData.nombre; color: raiz.texto; font.pixelSize: 10 * raiz.esc }
                        MouseArea { anchors.fill: parent; onClicked: { puente.orden("tema", ["fondo", modelData.id]); raiz.actualizar() } }
                    }
                }
            }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("El color cambia iconos, bordes, teclado y fondo a la vez; el fondo también se puede elegir por separado.", "The colour changes icons, borders, keyboard and wallpaper together; the wallpaper can also be chosen separately."); color: raiz.suave; font.pixelSize: 10 * raiz.esc }
        }
    }
    CloseBar { esc: raiz.esc; tinte: raiz.tinte; bordeSuave: raiz.bordeSuave }
}
