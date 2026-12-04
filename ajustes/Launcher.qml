// Launcher.qml — lanzador: iconos de trazo (lineales) + nombre debajo.
// Sin tarjetas ni recuadros grandes: solo el trazo del icono y la etiqueta.
import QtQuick

Item {
    id: raiz
    property real esc: width / 432.0
    property color acento: "#7fe6c0"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property var apps: []
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }

    // Nombre de la app -> tipo de icono de trazo (LineIcon.qml).
    function icono(nombre) {
        var n = ("" + nombre).toLowerCase();
        if (n.indexOf("ajuste") >= 0) return "gear";
        if (n.indexOf("camara") >= 0 || n.indexOf("cámara") >= 0) return "camera";
        if (n.indexOf("terminal") >= 0 || n.indexOf("foot") >= 0) return "terminal";
        if (n.indexOf("ventana") >= 0) return "windows";
        if (n.indexOf("panel") >= 0) return "panel";
        if (n.indexOf("teclado") >= 0 || n.indexOf("keyboard") >= 0) return "keyboard";
        if (n.indexOf("rotar") >= 0 || n.indexOf("rotate") >= 0) return "rotate";
        if (n.indexOf("mpv") >= 0 || n.indexOf("player") >= 0 || n.indexOf("video") >= 0) return "play";
        if (n.indexOf("web") >= 0 || n.indexOf("navegador") >= 0 || n.indexOf("epiphany") >= 0) return "globe";
        if (n.indexOf("mousepad") >= 0 || n.indexOf("nota") >= 0) return "note";
        if (n.indexOf("file") >= 0 || n.indexOf("archivo") >= 0 || n.indexOf("pcman") >= 0) return "folder";
        if (n.indexOf("galer") >= 0 || n.indexOf("foto") >= 0) return "image";
        if (n.indexOf("reloj") >= 0 || n.indexOf("clock") >= 0) return "clock";
        if (n.indexOf("bater") >= 0) return "battery";
        if (n.indexOf("evento") >= 0 || n.indexOf("notific") >= 0) return "bell";
        if (n.indexOf("apps") >= 0 || n.indexOf("aplicacion") >= 0) return "grid";
        return "generic";
    }

    function cargar() {
        var s = puente.leer("/run/salami-apps");
        var arr = [];
        if (s) { var ls = s.split("\n"); for (var i=0;i<ls.length;i++){ var p=ls[i].split("|"); if(p.length>=4 && p[0]==="A") arr.push({name:p[1], glyph:p[2], cmd:p[3]}); } }
        apps = arr;
    }
    // Pagina residente: al mostrarse se refresca la lista, no al cargarse.
    onVisibleChanged: if (visible) { puente.cmd("/usr/local/bin/salami-apps"); carga.start() }

    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-ui.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#030b08"; opacity: 0.70 }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "×"; color: raiz.texto; font.pixelSize: 22 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { id: hora; text: "--:--"; color: raiz.texto; font.pixelSize: 26 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Aplicaciones", "Applications"); color: raiz.suave; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc } }
    }
    Timer { interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: hora.text = Qt.formatTime(new Date(), "HH:mm") }
    Timer { id: carga; interval: 700; repeat: false; onTriggered: raiz.cargar() }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; topMargin: 14 * raiz.esc }
        contentWidth: width; contentHeight: rejilla.height + 80 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Grid {
            id: rejilla; width: parent.width - 24 * raiz.esc; x: 12 * raiz.esc; columns: 3
            columnSpacing: 4 * raiz.esc; rowSpacing: 10 * raiz.esc
            Repeater { model: raiz.apps
                Item {
                    width: (rejilla.width - 8 * raiz.esc) / 3
                    height: 106 * raiz.esc
                    LineIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12 * raiz.esc
                        width: 42 * raiz.esc; height: 42 * raiz.esc
                        tipo: raiz.icono(modelData.name)
                        color: raiz.acento
                        grosor: 1.6
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 * raiz.esc }
                        width: parent.width - 6 * raiz.esc
                        text: modelData.name
                        color: raiz.texto
                        font.pixelSize: 10 * raiz.esc
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                    MouseArea {
                        anchors.fill: parent
                        onPressed: parent.opacity = 0.55
                        onReleased: parent.opacity = 1.0
                        onCanceled: parent.opacity = 1.0
                        onClicked: { puente.salir(); puente.cmd(modelData.cmd) }
                    }
                }
            }
        }
    }
    CloseBar { esc: raiz.esc; idioma: raiz.idioma }
}
