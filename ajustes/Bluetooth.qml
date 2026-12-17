// Bluetooth.qml — pagina Bluetooth nativa (2026-12-07; estado/MAC 2026-12-09).
//
// El adaptador wcn7850 funciona desde el arranque (firmware qca/hmtbtfw20.tlv y
// hmtnv20.bin), pero Ajustes decia "No disponible" porque comprobaba
// /sys/class/bluetooth/hci0/address, que este kernel no expone. Aqui se listan
// el adaptador (con su MAC) y los dispositivos vistos, y se empareja desde la
// shell.
//
// Datos:
//   salami-bt-estado deja /run/salami/bt-adaptador
//     (<mac>|<nombre>|encendido|visible|emparejable). bluetoothctl show si
//     existe; la MAC se muestra tal cual y se avisa si no es valida (el
//     firmware no siempre trae la direccion de fabrica).
//   salami-bt-dispositivos deja /run/salami/bt-dispositivos
//     (<mac>|<nombre>|<emparejado>|<conectado>); salami-bt-conectar <mac> conecta.
import QtQuick

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    // En horizontal la pagina se centra con un ancho comodo en vez de estirarse a 2412 px.
    readonly property real margenLateral: horizontal ? Math.max(0, (width - 720 * esc) / 2) : 0
    property color acento: "#7fe6c0"
    property string fondo: "file:///usr/local/share/salami/fondo-ui.png"
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color tinte: "#0b0b0b"
    property color borde: "#54ffffff"
    property color bordeSuave: "#33ffffff"
    property string idioma: puente.idioma()

    property bool encendido: false
    property bool buscando: false
    property var aparatos: []
    property string aviso: ""
    property int tics: 0

    // Adaptador (interfaz Bluetooth)
    property bool adOk: false
    property string adMac: ""
    property string adNombre: ""
    property bool adVisible: false
    property bool adMacValida: true
    // Alto reservado para la lista: crece si hay que ensenar el aviso de MAC.
    readonly property real listaTop: 190 * esc + (adOk && !adMacValida ? 58 * esc : 0)

    function t(es, en) { return idioma === "en" ? en : es; }

    function cargarEstado() {
        encendido = (puente.leer("/run/salami/estado") || "").indexOf("bt=yes") >= 0
    }

    // Lee el estado del adaptador que publica salami-bt-estado. La MAC es lo
    // que el dueno no podia ver: /sys/class/bluetooth/hci0 no expone address.
    function cargarAdaptador() {
        var s = puente.leer("/run/salami/bt-adaptador") || ""
        if (s.length < 5) { adOk = false; return }
        var p = s.split("|")
        if (p.length < 5) { adOk = false; return }
        adMac = p[0]
        adNombre = p[1]
        adOk = (p[0] !== "?")
        encendido = (p[2] === "yes")
        adVisible = (p[3] === "yes")
        // Una direccion 00:00:00:xx:xx:xx es la que entrega el firmware sin la
        // direccion de fabrica: se muestra pero se marca como no valida.
        adMacValida = !/^00:00:00:/.test(adMac)
    }

    function cargarLista() {
        var s = puente.leer("/run/salami/bt-dispositivos") || ""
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

    function refrescar() {
        puente.ordenSync("bt-estado", [])
        cargarEstado()
        cargarLista()
        cargarAdaptador()
    }

    function buscar() {
        buscando = true
        aviso = ""
        puente.orden("bt-dispositivos", [8])
        buscarTimer.restart()
    }

    Component.onCompleted: refrescar()

    // Estado y lista cada 3 s: si ya hay un escaneo previo, aparece al abrir.
    Timer { interval: 3000; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: raiz.refrescar() }
    Timer { id: buscarTimer; interval: 9000; onTriggered: { raiz.cargarLista(); raiz.cargarAdaptador(); raiz.buscando = false } }
    Timer { interval: 1500; running: raiz.buscando; repeat: true; onTriggered: raiz.cargarLista() }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.62 }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc + raiz.margenLateral; rightMargin: 20 * raiz.esc + raiz.margenLateral }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: raiz.borde; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.mostrar("ajustes") } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Bluetooth", "Bluetooth"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.adOk ? (raiz.t("Encendido", "On")) : raiz.t("Sin adaptador", "No adapter"); color: raiz.suave; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc } }
    }

    Column {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; topMargin: 14 * raiz.esc; leftMargin: 20 * raiz.esc + raiz.margenLateral; rightMargin: 20 * raiz.esc + raiz.margenLateral }
        spacing: 4 * raiz.esc
        SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⌁";
            titulo: raiz.adNombre !== "" && raiz.adNombre !== "?" ? raiz.adNombre : raiz.t("Adaptador", "Adapter");
            subtitulo: raiz.adOk ? (raiz.t("MAC ", "MAC ") + raiz.adMac + (raiz.adMacValida ? "" : raiz.t(" · no valida (firmware)", " · invalid (firmware)"))) : raiz.t("Sin interfaz Bluetooth", "No Bluetooth interface")
            valor: raiz.encendido ? raiz.t("Encendido", "On") : raiz.t("Apagado", "Off")
            onClicked: { puente.orden("bt", []); refresco.restart() } }
        SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "◎";
            titulo: raiz.t("Buscar dispositivos", "Search devices");
            subtitulo: raiz.aparatos.length === 0 ? raiz.t("Sin resultados todavia", "No results yet") : ""
            valor: raiz.buscando ? raiz.t("Buscando…", "Searching…") : (raiz.aparatos.length > 0 ? "" + raiz.aparatos.length : "")
            onClicked: raiz.buscar() }
        Text { visible: raiz.adOk && !raiz.adMacValida; width: parent.width; wrapMode: Text.WordWrap; topPadding: 4 * raiz.esc
            text: raiz.t("La MAC empieza por 00:00:00: el firmware no ha dado la direccion de fabrica. El adaptador funciona, pero algun dispositivo puede rechazar el emparejamiento.",
                         "The MAC starts with 00:00:00: the firmware did not provide the factory address. The adapter works, but some devices may refuse pairing.")
            color: "#ffd9a0"; font.pixelSize: 10 * raiz.esc }
    }

    Timer { id: refresco; interval: 900; onTriggered: raiz.refrescar() }

    Text { visible: raiz.aparatos.length === 0; anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: raiz.listaTop + 70 * raiz.esc; leftMargin: 20 * raiz.esc + raiz.margenLateral; rightMargin: 20 * raiz.esc + raiz.margenLateral }
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: raiz.t("Sin dispositivos en la lista. Pulsa Buscar dispositivos.", "No devices in the list. Tap Search devices.")
        color: raiz.suave; font.pixelSize: 12 * raiz.esc }

    ListView {
        id: lista
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom; topMargin: raiz.listaTop; leftMargin: 20 * raiz.esc + raiz.margenLateral; rightMargin: 20 * raiz.esc + raiz.margenLateral; bottomMargin: 56 * raiz.esc }
        clip: true
        model: raiz.aparatos
        spacing: 2 * raiz.esc
        delegate: Item {
            width: lista.width
            height: 54 * raiz.esc
            Rectangle { anchors.fill: parent; color: modelData.con ? Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.16) : "transparent"; radius: 8 * raiz.esc }
            Text { anchors { left: parent.left; leftMargin: 10 * raiz.esc; verticalCenter: parent.verticalCenter }
                text: modelData.nombre; color: raiz.texto; font.pixelSize: 13 * raiz.esc; elide: Text.ElideRight; width: parent.width - 40 * raiz.esc }
            Text { anchors { left: parent.left; leftMargin: 10 * raiz.esc; bottom: parent.bottom; bottomMargin: 6 * raiz.esc }
                text: modelData.mac + (modelData.con ? (raiz.idioma === "en" ? " · connected" : " · conectado") : (modelData.par ? (raiz.idioma === "en" ? " · paired" : " · emparejado") : ""))
                color: raiz.suave; font.pixelSize: 9 * raiz.esc }
            Text { anchors { right: parent.right; rightMargin: 10 * raiz.esc; verticalCenter: parent.verticalCenter }
                text: "›"; color: raiz.suave; font.pixelSize: 18 * raiz.esc }
            MouseArea { anchors.fill: parent
                onClicked: { raiz.aviso = raiz.t("Conectando…", "Connecting…"); puente.orden("bt-conectar", [modelData.mac]); refresco2.restart() } }
        }
    }

    Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 74 * raiz.esc }
        text: raiz.aviso; color: raiz.acento; font.pixelSize: 11 * raiz.esc; visible: raiz.aviso.length > 0 }

    Timer { id: refresco2; interval: 3500; onTriggered: { raiz.cargarLista(); raiz.aviso = "" } }

    CloseBar { esc: raiz.esc; idioma: raiz.idioma; tinte: raiz.tinte; bordeSuave: raiz.bordeSuave }
}
