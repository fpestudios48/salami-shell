// Galeria.qml — fotos, videos y carpetas, sin tope de 24 y con navegacion.
import QtQuick

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color tinte: "#0b0b0b"
    property color borde: "#54ffffff"
    property color bordeSuave: "#33ffffff"
    property var fotos: []
    property string dir: ""
    property string padre: ""
    property int total: 0
    property string abierta: ""
    property string aviso: ""

    function cargar() {
        var s = puente.leer("/run/salami/fotos");
        var a = [];
        if (s) {
            var l = s.split("\n");
            for (var i = 0; i < l.length; i++) {
                var p = l[i].split("|");
                if (p.length >= 3) a.push({ tipo: p[0], ruta: p[1], nombre: p[2] });
            }
        }
        fotos = a;
        var e = puente.leer("/run/salami/fotos-estado");
        if (e) {
            var q = e.split("|");
            if (q.length >= 3) { dir = q[0]; padre = q[1]; total = Number(q[2]); }
        }
    }
    function abrirCarpeta(ruta) {
        puente.orden("fotos-list", [ruta]);
        recarga.start();
    }
    // Video: mpv a pantalla completa (salami-video-play); la shell se oculta
    // mientras dura y al cerrar el reproductor vuelve el lanzador.
    function reproducir(ruta) {
        if (!puente.existe("/usr/local/bin/salami-video-play")) {
            raiz.aviso = raiz.t("Sin reproductor de video", "No video player")
            limpiarAviso.restart()
            return
        }
        puente.salir()
        puente.orden("video-play", [ruta])
    }
    onVisibleChanged: if (visible) { puente.orden("fotos-list", []); carga.start() }
    Timer { id: carga; interval: 500; repeat: false; onTriggered: raiz.cargar() }
    Timer { id: recarga; interval: 600; repeat: false; onTriggered: raiz.cargar() }
    Timer { id: refrescoMini; interval: 2500; repeat: true; running: raiz.visible; onTriggered: raiz.cargar() }
    Timer { id: limpiarAviso; interval: 3000; repeat: false; onTriggered: raiz.aviso = "" }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.55 }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: raiz.borde; border.width: 1
            Text { anchors.centerIn: parent; text: raiz.padre !== "" && raiz.padre !== raiz.dir ? "‹" : "×"; color: raiz.texto; font.pixelSize: 24 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: {
                if (raiz.padre !== "" && raiz.padre !== raiz.dir) raiz.abrirCarpeta(raiz.padre);
                else puente.salir();
            } } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.dir !== "" ? raiz.dir : "Fotos"; color: raiz.texto; font.pixelSize: 22 * raiz.esc; font.weight: Font.Light; elide: Text.ElideMiddle; width: 300 * raiz.esc }
            Text { text: raiz.total + (raiz.total === 1 ? raiz.t(" elemento · toca para ver", " item · tap to view") : raiz.t(" elementos · toca para ver", " items · tap to view")); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    GridView {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 46 * raiz.esc; topMargin: 14 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
        // En horizontal caben mas columnas: la rejilla usa el ancho real y no 3 fijas.
        readonly property int columnas: raiz.horizontal ? Math.max(3, Math.round(raiz.width / raiz.height * 3)) : 3
        cellWidth: width / columnas; cellHeight: cellWidth * 1.25; clip: true
        model: raiz.fotos
        delegate: Item { width: GridView.view.cellWidth; height: GridView.view.cellHeight
            Rectangle { anchors.fill: parent; anchors.margins: 3 * raiz.esc; radius: 6 * raiz.esc; color: "#22000000"; border.color: raiz.bordeSuave; border.width: 1; visible: modelData.tipo === "D"
                LineIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 14 * raiz.esc; width: 34 * raiz.esc; height: 34 * raiz.esc; tipo: "folder"; color: raiz.acento; grosor: 1.5 }
                Text { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 8 * raiz.esc } text: modelData.nombre; color: raiz.texto; font.pixelSize: 9 * raiz.esc; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter } }
            Rectangle { anchors.fill: parent; anchors.margins: 3 * raiz.esc; radius: 6 * raiz.esc; color: "#22000000"; border.color: raiz.bordeSuave; border.width: 1; visible: modelData.tipo === "V"
                LineIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 14 * raiz.esc; width: 34 * raiz.esc; height: 34 * raiz.esc; tipo: "play"; color: raiz.acento; grosor: 1.5 }
                Text { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 8 * raiz.esc } text: modelData.nombre; color: raiz.texto; font.pixelSize: 9 * raiz.esc; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter } }
            Image { anchors.fill: parent; anchors.margins: 3 * raiz.esc; source: modelData.tipo === "F" ? "file://" + modelData.ruta : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; visible: modelData.tipo === "F" }
            Rectangle { anchors.fill: parent; color: "transparent"; border.color: raiz.bordeSuave; border.width: 1; visible: modelData.tipo === "F" }
            MouseArea { anchors.fill: parent; onClicked: {
                if (modelData.tipo === "D") raiz.abrirCarpeta(modelData.ruta);
                else if (modelData.tipo === "V") raiz.reproducir(modelData.ruta);
                else raiz.abierta = "file://" + modelData.ruta;
            } }
        }
    }
    Text { visible: raiz.fotos.length === 0; anchors.centerIn: parent; text: raiz.t("Sin fotos ni videos en esta carpeta", "No photos or videos in this folder"); color: raiz.suave; font.pixelSize: 14 * raiz.esc }
    Text { visible: raiz.aviso !== ""; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 56 * raiz.esc; text: raiz.aviso; color: raiz.texto; font.pixelSize: 12 * raiz.esc; z: 30 }

    Rectangle { anchors.fill: parent; visible: raiz.abierta !== ""; color: raiz.tinte; z: 20
        Image { anchors.fill: parent; source: raiz.abierta; fillMode: Image.PreserveAspectFit; asynchronous: true }
        MouseArea { anchors.fill: parent; onClicked: raiz.abierta = "" } }

    CloseBar { esc: raiz.esc; tinte: raiz.tinte; bordeSuave: raiz.bordeSuave }
}
