// Bluetooth.qml — pagina Bluetooth nativa (2026-12-07).
//
// El adaptador wcn7850 funciona desde el arranque (firmware qca/hmtbtfw20.tlv y
// hmtnv20.bin), pero Ajustes decia "No disponible" porque comprobaba
// /sys/class/bluetooth/hci0/address, que este kernel no expone. Aqui se listan
// los dispositivos vistos y se empareja desde la shell.
//
// Datos: salami-bt-dispositivos deja /run/salami-bt-dispositivos
// (<mac>|<nombre>|<emparejado>|<conectado>); salami-bt-conectar <mac> conecta.
import QtQuick

Item {
    id: raiz
    property real esc: width / 432.0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property string idioma: puente.idioma()

    property bool encendido: false
    property bool buscando: false
    property var aparatos: []
    property string aviso: ""
    property int tics: 0

    function t(es, en) { return idioma === "en" ? en : es; }

    function cita(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    function cargarEstado() {
        encendido = (puente.leer("/run/salami-estado") || "").indexOf("bt=yes") >= 0
    }

    function cargarLista() {
        var s = puente.leer("/run/salami-bt-dispositivos") || ""
        var arr = []
        var ls = s.split("\n")
        for (var i = 0; i < ls.length; i++) {
            if (ls[i].length < 5) continue
            var p = ls[i].split("|")
            if (p.length < 4) continue
            arr.push({ mac: p[0], nombre: p[1], par: p[2] === "si", con: p[3] === "si" })
        }
        aparatos = arr
    }

    function buscar() {
        buscando = true
        aviso = ""
        puente.cmd("/usr/local/bin/salami-bt-dispositivos 8")
        buscarTimer.restart()
    }

    // Estado y lista cada 3 s: si ya hay un escaneo previo, aparece al abrir.
    Timer { interval: 3000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: { raiz.cargarEstado(); raiz.cargarLista() } }
    Timer { id: buscarTimer; interval: 9000; onTriggered: { raiz.cargarLista(); raiz.buscando = false } }
    Timer { interval: 1500; running: raiz.buscando; repeat: true; onTriggered: raiz.cargarLista() }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#06100c"; opacity: 0.62 }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.mostrar("ajustes") } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Bluetooth", "Bluetooth"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.encendido ? raiz.t("Encendido", "On") : raiz.t("Apagado", "Off"); color: raiz.suave; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc } }
    }

    Column {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; topMargin: 14 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 4 * raiz.esc
        SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⌁";
            titulo: raiz.t("Adaptador", "Adapter");
            valor: raiz.encendido ? raiz.t("Encendido", "On") : raiz.t("Apagado", "Off")
            onClicked: { puente.cmd("/usr/local/bin/salami-bt"); refresco.restart() } }
        SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◎";
            titulo: raiz.t("Buscar dispositivos", "Search devices");
            valor: raiz.buscando ? raiz.t("Buscando…", "Searching…") : (raiz.aparatos.length > 0 ? "" + raiz.aparatos.length : "")
            onClicked: raiz.buscar() }
    }

    Timer { id: refresco; interval: 900; onTriggered: raiz.cargarEstado() }

    ListView {
        id: lista
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom; topMargin: 190 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc; bottomMargin: 56 * raiz.esc }
        clip: true
        model: raiz.aparatos
        spacing: 2 * raiz.esc
        delegate: Item {
            width: lista.width
            height: 54 * raiz.esc
            Rectangle { anchors.fill: parent; color: modelData.con ? "#1a2a24" : "transparent"; radius: 8 * raiz.esc }
            Text { anchors { left: parent.left; leftMargin: 10 * raiz.esc; verticalCenter: parent.verticalCenter }
                text: modelData.nombre; color: raiz.texto; font.pixelSize: 13 * raiz.esc; elide: Text.ElideRight; width: parent.width - 40 * raiz.esc }
            Text { anchors { left: parent.left; leftMargin: 10 * raiz.esc; bottom: parent.bottom; bottomMargin: 6 * raiz.esc }
                text: modelData.mac + (modelData.con ? (raiz.idioma === "en" ? " · connected" : " · conectado") : (modelData.par ? (raiz.idioma === "en" ? " · paired" : " · emparejado") : ""))
                color: raiz.suave; font.pixelSize: 9 * raiz.esc }
            Text { anchors { right: parent.right; rightMargin: 10 * raiz.esc; verticalCenter: parent.verticalCenter }
                text: "›"; color: raiz.suave; font.pixelSize: 18 * raiz.esc }
            MouseArea { anchors.fill: parent
                onClicked: { raiz.aviso = raiz.t("Conectando…", "Connecting…"); puente.cmd("/usr/local/bin/salami-bt-conectar " + raiz.cita(modelData.mac)); refresco2.restart() } }
        }
    }

    Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 74 * raiz.esc }
        text: raiz.aviso; color: raiz.acento; font.pixelSize: 11 * raiz.esc; visible: raiz.aviso.length > 0 }

    Timer { id: refresco2; interval: 3500; onTriggered: { raiz.cargarLista(); raiz.aviso = "" } }

    CloseBar { esc: raiz.esc; idioma: raiz.idioma }
}
