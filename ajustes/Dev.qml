// Dev.qml — modo desarrollador: SSH por USB, kernel, IP y accesos rapidos.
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
    property string idioma: puente.idioma()
    property string kernel: ""
    property string uptime: ""
    property string usbip: ""
    property string wifip: ""
    // IP del gadget sin mascara, para componer el comando ssh sin fijar una
    // direccion en el codigo (el repositorio publico no lleva IPs privadas).
    property string usbdir: ""

    function t(es, en) { return idioma === "en" ? en : es; }
    function actualizar() {
        kernel = puente.kernel();
        uptime = puente.uptime();
        usbip = puente.ip4("usb0");
        usbdir = usbip.split("/")[0];
        wifip = puente.ip4("wlan0");
    }
    Timer { interval: 3000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizar() }

    Image { anchors.fill: parent; source: raiz.fondo; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.55 }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: raiz.borde; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Modo desarrollador", "Developer mode"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Linux en el bolsillo", "Linux in your pocket"); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 46 * raiz.esc; topMargin: 16 * raiz.esc }
        contentWidth: width; contentHeight: col.height + 30 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            x: 22 * raiz.esc; width: parent.width - 44 * raiz.esc; spacing: 2 * raiz.esc
            Text { text: raiz.t("ACCESO", "ACCESS"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 4 * raiz.esc }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: "ssh root@" + (raiz.usbdir !== "" ? raiz.usbdir : "(ip del gadget)") + " -p 2222"; color: raiz.texto; font.family: "monospace"; font.pixelSize: 13 * raiz.esc; topPadding: 8 * raiz.esc }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("USB: ", "USB: ") + (raiz.usbip !== "" ? raiz.usbip : raiz.t("sin IP", "no IP")); color: raiz.suave; font.pixelSize: 11 * raiz.esc; topPadding: 2 * raiz.esc }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("WiFi: ", "WiFi: ") + (raiz.wifip !== "" ? raiz.wifip : raiz.t("sin IP", "no IP")); color: raiz.suave; font.pixelSize: 11 * raiz.esc }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("Kernel: ", "Kernel: ") + raiz.kernel + "  ·  " + raiz.t("encendido ", "uptime ") + raiz.uptime + " s"; color: raiz.suave; font.pixelSize: 11 * raiz.esc; topPadding: 2 * raiz.esc }
            Text { text: raiz.t("HERRAMIENTAS", "TOOLS"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 18 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: ">_"; titulo: raiz.t("Terminal", "Terminal"); subtitulo: raiz.t("Shell del sistema", "System shell"); onClicked: puente.orden("terminal", []) }
            SailRow { width: parent.width; esc: raiz.esc; acento: raiz.acento; glyph: "⟲"; titulo: raiz.t("Reiniciar interfaz", "Restart interface"); subtitulo: raiz.t("Si la pantalla se queda atascada", "If the screen gets stuck"); onClicked: { puente.orden("recuperar", ["shell"]); puente.salir() } }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: raiz.t("En este kernel no hay adb: el USB es NCM y se usa SSH. Para depurar, terminal o ssh desde el PC.", "This kernel has no adb: USB is NCM and SSH is used instead. To debug, use the terminal or ssh from the PC."); color: raiz.suave; font.pixelSize: 10 * raiz.esc; topPadding: 14 * raiz.esc; bottomPadding: 20 * raiz.esc }
        }
    }
    CloseBar { esc: raiz.esc; tinte: raiz.tinte; bordeSuave: raiz.bordeSuave }
}
