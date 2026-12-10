// Ventanas.qml — conmutador de ventanas con botones de enfocar/cerrar.
import QtQuick

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property var ventanas: []
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }

    function cargar() {
        var s = puente.leer("/run/salami-ventanas"); var a = [];
        if (s) { var ls = s.split("\n"); for (var i=0;i<ls.length;i++){ var p=ls[i].split("|"); if(p.length>=3) a.push({id:p[0], app:p[1], titulo:p[2]}); } }
        ventanas = a;
    }
    onVisibleChanged: if (visible) { puente.cmd("/usr/local/bin/salami-ventanas-list"); carga.start() }
    Timer { id: carga; interval: 500; repeat: false; onTriggered: raiz.cargar() }
    Timer { id: recarga; interval: 350; repeat: false; onTriggered: { puente.cmd("/usr/local/bin/salami-ventanas-list"); carga.start() } }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#030b08"; opacity: 0.60 }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Column { spacing: 0
            Text { text: raiz.t("Ventanas", "Windows"); color: raiz.texto; font.pixelSize: 28 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Toca para enfocar · ✕ para cerrar", "Tap to focus · ✕ to close"); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
        Item { width: parent.width - 230 * raiz.esc; height: 1 }
        Rectangle { width: 42 * raiz.esc; height: 42 * raiz.esc; radius: 21 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "×"; color: raiz.texto; font.pixelSize: 24 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; topMargin: 14 * raiz.esc }
        contentWidth: width; contentHeight: col.height + 70 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; x: 18 * raiz.esc; width: parent.width - 36 * raiz.esc; spacing: 8 * raiz.esc
            Text { text: raiz.ventanas.length === 0 ? raiz.t("No hay ventanas abiertas", "No open windows") : ""; color: raiz.suave; font.pixelSize: 14 * raiz.esc; visible: raiz.ventanas.length === 0; topPadding: 30 * raiz.esc }
            Repeater { model: raiz.ventanas
                Rectangle { width: col.width; height: 70 * raiz.esc; color: "#22000000"; border.color: "#44e8fff4"; border.width: 1; radius: 4 * raiz.esc
                    Column { anchors { left: parent.left; leftMargin: 12 * raiz.esc; right: parent.right; rightMargin: 100 * raiz.esc; verticalCenter: parent.verticalCenter } spacing: 2 * raiz.esc
                        Text { text: modelData.app; color: raiz.acento; font.pixelSize: 11 * raiz.esc }
                        Text { text: modelData.titulo; color: raiz.texto; font.pixelSize: 13 * raiz.esc; elide: Text.ElideRight } }
                    MouseArea { anchors.fill: parent; onClicked: { puente.cmd(". /usr/local/bin/salami-env.sh; swaymsg [con_id=" + modelData.id + "] focus"); puente.salir() } }
                    Row { anchors { right: parent.right; rightMargin: 8 * raiz.esc; verticalCenter: parent.verticalCenter } spacing: 6 * raiz.esc
                        Rectangle { width: 38 * raiz.esc; height: 38 * raiz.esc; radius: 19 * raiz.esc; color: "#2bffffff"; border.color: "#66e8fff4"; border.width: 1
                            Text { anchors.centerIn: parent; text: "›"; color: raiz.texto; font.pixelSize: 20 * raiz.esc }
                            MouseArea { anchors.fill: parent; onClicked: { puente.cmd(". /usr/local/bin/salami-env.sh; swaymsg [con_id=" + modelData.id + "] focus"); puente.salir() } } }
                        Rectangle { width: 38 * raiz.esc; height: 38 * raiz.esc; radius: 19 * raiz.esc; color: "#33ff6b5e"; border.color: "#aaff9b8f"; border.width: 1
                            Text { anchors.centerIn: parent; text: "✕"; color: "#ffffff"; font.pixelSize: 16 * raiz.esc }
                            MouseArea { anchors.fill: parent; onClicked: { puente.cmd(". /usr/local/bin/salami-env.sh; swaymsg [con_id=" + modelData.id + "] kill"); recarga.start() } } }
                    }
                }
            }
        }
    }
    Rectangle { visible: raiz.ventanas.length > 0; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 58 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc } height: 42 * raiz.esc; radius: 10 * raiz.esc; color: "#33a52a22"; border.color: "#66ff9b8f"; border.width: 1
        Text { anchors.centerIn: parent; text: raiz.t("Cerrar todas", "Close all"); color: "#ffffff"; font.pixelSize: 12 * raiz.esc }
        MouseArea { anchors.fill: parent; onClicked: { for (var i=0;i<raiz.ventanas.length;i++) puente.cmd(". /usr/local/bin/salami-env.sh; swaymsg [con_id=" + raiz.ventanas[i].id + "] kill"); recarga.start() } } }
    CloseBar { esc: raiz.esc }
}
