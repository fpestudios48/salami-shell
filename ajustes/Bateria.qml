// Bateria.qml — detalle de bateria de vidrio (variante D)
import QtQuick
import QtQuick.Window

Item {
    id: raiz
    // Horizontal (2026-12-10): con la pagina a pantalla completa la escala sale del ALTO, asi que
    // los controles conservan el tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
    property color texto: "#ffffff"
    property color suave: "#9a9a9a"
    property color borde: "#54ffffff"
    property color tinte: "#0b0b0b"
    property string cap: "?"
    property string est: ""
    property string temp: "?"
    property string volt: "?"
    property string cur: "?"
    property string salud: "?"
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }
    opacity: 0
    onVisibleChanged: if (visible) { raiz.opacity = 0; entrada.start() }
    NumberAnimation { id: entrada; target: raiz; property: "opacity"; to: 1; duration: 180 }

    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-foto.jpg"; fillMode: Image.PreserveAspectCrop }
    Rectangle { anchors.fill: parent; color: raiz.tinte; opacity: 0.42 }
    MouseArea { anchors.fill: parent; onClicked: puente.salir() }

    Rectangle {
        anchors { right: parent.right; top: parent.top; rightMargin: 20 * raiz.esc; topMargin: 20 * raiz.esc }
        width: 46 * raiz.esc; height: 46 * raiz.esc; radius: 15 * raiz.esc
        color: "#2effffff"; border.color: raiz.borde; border.width: 1
        Text { anchors.centerIn: parent; text: "\u00d7"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
        MouseArea { anchors.fill: parent; onClicked: puente.salir() }
    }

    Grid {
        id: rejilla
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 * raiz.esc; topMargin: 80 * raiz.esc }
        columns: 2; columnSpacing: 12 * raiz.esc; rowSpacing: 12 * raiz.esc
        // Horizontal (2026-12-10): la rejilla ocupa la altura util y las cuatro tarjetas se
        // reparten en dos filas iguales. Con las alturas fijas de vertical (170/130) la pagina
        // dejaba vacios los dos tercios de abajo en 2412x1080 (captura de las 17:40).
        height: raiz.horizontal ? (raiz.height - 80 * raiz.esc - 22 * raiz.esc) : implicitHeight
        readonly property real altoFila: raiz.horizontal ? (height - rowSpacing) / 2 : 0
        Rectangle {
            width: (parent.width - 12 * raiz.esc) / 2; height: raiz.horizontal ? rejilla.altoFila : 170 * raiz.esc; radius: 24 * raiz.esc
            gradient: Gradient { GradientStop { position: 0; color: "#40ffffff" } GradientStop { position: 0.15; color: "#2e14202e" } GradientStop { position: 1; color: "#260e1722" } }
            border.color: raiz.borde; border.width: 1
            Column { anchors.centerIn: parent; spacing: 2; Text { text: raiz.t("Batería", "Battery"); color: raiz.suave; font.pixelSize: 14 * raiz.esc } Text { text: raiz.cap + " %"; color: "#ffffff"; font.pixelSize: 46 * raiz.esc; font.weight: Font.Light } Text { text: raiz.est; color: raiz.suave; font.pixelSize: 13 * raiz.esc } }
        }
        Rectangle {
            width: (parent.width - 12 * raiz.esc) / 2; height: raiz.horizontal ? rejilla.altoFila : 170 * raiz.esc; radius: 24 * raiz.esc
            gradient: Gradient { GradientStop { position: 0; color: "#40ffffff" } GradientStop { position: 0.15; color: "#2e14202e" } GradientStop { position: 1; color: "#260e1722" } }
            border.color: raiz.borde; border.width: 1
            Column { anchors.centerIn: parent; spacing: 6; Text { text: raiz.t("Temperatura", "Temperature"); color: raiz.suave; font.pixelSize: 14 * raiz.esc } Text { text: raiz.temp + " C"; color: "#ffffff"; font.pixelSize: 34 * raiz.esc } Text { text: raiz.t("Salud: ", "Health: ") + raiz.salud; color: raiz.suave; font.pixelSize: 12 * raiz.esc } }
        }
        Rectangle {
            width: (parent.width - 12 * raiz.esc) / 2; height: raiz.horizontal ? rejilla.altoFila : 130 * raiz.esc; radius: 24 * raiz.esc
            gradient: Gradient { GradientStop { position: 0; color: "#40ffffff" } GradientStop { position: 0.15; color: "#2e14202e" } GradientStop { position: 1; color: "#260e1722" } }
            border.color: raiz.borde; border.width: 1
            Column { anchors.centerIn: parent; spacing: 4; Text { text: raiz.t("Tensión", "Voltage"); color: raiz.suave; font.pixelSize: 14 * raiz.esc } Text { text: raiz.volt + " V"; color: "#ffffff"; font.pixelSize: 28 * raiz.esc } }
        }
        Rectangle {
            width: (parent.width - 12 * raiz.esc) / 2; height: raiz.horizontal ? rejilla.altoFila : 130 * raiz.esc; radius: 24 * raiz.esc
            gradient: Gradient { GradientStop { position: 0; color: "#40ffffff" } GradientStop { position: 0.15; color: "#2e14202e" } GradientStop { position: 1; color: "#260e1722" } }
            border.color: raiz.borde; border.width: 1
            Column { anchors.centerIn: parent; spacing: 4; Text { text: raiz.t("Corriente", "Current"); color: raiz.suave; font.pixelSize: 14 * raiz.esc } Text { text: raiz.cur + " mA"; color: "#ffffff"; font.pixelSize: 28 * raiz.esc } }
        }
    }

    Timer {
        interval: 2000; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: {
            var B = "/sys/class/power_supply/qcom-battmgr-bat/";
            raiz.cap = puente.leer(B + "capacity") || "?";
            var e = puente.leer(B + "status");
            if (e === "Charging") e = raiz.t("Cargando", "Charging"); else if (e === "Discharging") e = raiz.t("Descargando", "Discharging"); else if (e === "Full") e = raiz.t("Llena", "Full"); else if (e === "Not charging") e = raiz.t("En espera", "Not charging");
            raiz.est = e;
            var t = parseInt(puente.leer(B + "temp") || "0"); raiz.temp = (t / 10).toFixed(1);
            var v = parseInt(puente.leer(B + "voltage_now") || "0"); raiz.volt = (v / 1000000).toFixed(2);
            var c = parseInt(puente.leer(B + "current_now") || "0"); raiz.cur = Math.round(c / 1000);
            var h = puente.leer(B + "health") || "?";
            if (h === "Good") h = raiz.t("Buena", "Good"); else if (h === "Fair") h = raiz.t("Regular", "Fair"); else if (h === "Poor") h = raiz.t("Mala", "Poor");
            raiz.salud = h;
        }
    }
}
