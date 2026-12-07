// Camara.qml — camara con vista previa real (JPEG ligero) y controles honestos.
import QtQuick
import QtQuick.Window

Item {
    id: raiz
    property real esc: width / 432.0
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }
    property color texto: "#f4fff9"
    property color suave: "#cfe3d9"
    property color borde: "#80e8fff4"
    property color acento: "#a8f5d0"
    property string modoActivo: "Foto"
    property bool gridOn: true
    property string aviso: ""
    property bool camaraOk: false
    property bool previewOn: false
    property bool previewOk: false
    property bool lenteTapada: false
    property int previewTick: 0
    property string ultimaFoto: ""
    property bool verFoto: false
    property bool ocupado: false
    // Foco manual: el pipeline del preview no mueve el VCM, pero el actuador
    // responde por I2C mientras el sensor esta encendido (salami-foco).
    property real focoValor: 0x2c / 0x60
    property string focoTexto: "0x2c"

    function aplicarFoco(v) {
        var pos = Math.round(v * 0x60)
        var hex = "0x" + ("0" + pos.toString(16)).slice(-2)
        raiz.focoTexto = hex
        puente.cmd("/usr/local/bin/salami-foco " + hex)
        raiz.aviso = raiz.t("Foco " + hex, "Focus " + hex)
    }

    function iniciarPreview() {
        puente.cmd("/usr/local/bin/salami-cam-preview start")
        raiz.previewOn = true
        previewTimer.start()
    }
    function pararPreview() {
        puente.cmd("/usr/local/bin/salami-cam-preview stop")
        raiz.previewOn = false
        raiz.previewOk = false
        previewTimer.stop()
    }
    function disparar() {
        if (raiz.modoActivo === "Video") { raiz.grabarVideo(); return; }
        if (!raiz.camaraOk) { raiz.aviso = "Sin camara en este kernel"; return; }
        puente.cmd("/usr/local/bin/salami-snapshot")
        raiz.aviso = "Capturando..."
        recargaTimer.restart()
    }
    function grabarVideo() {
        if (!puente.existe("/usr/local/bin/salami-video")) { raiz.aviso = "Sin grabador de video"; return; }
        pararPreview()
        puente.cmd("/usr/local/bin/salami-video 10 10")
        raiz.aviso = "Grabando 10 frames..."
        videoTimer.restart()
    }
    function recargar() {
        // Desde 2.54.12 la foto se guarda en JPEG; el BMP queda como respaldo.
        if (puente.existe("/home/Pictures/ultima.jpg")) raiz.ultimaFoto = "file:///home/Pictures/ultima.jpg"
        else if (puente.existe("/home/Pictures/ultima.bmp")) raiz.ultimaFoto = "file:///home/Pictures/ultima.bmp"
        else raiz.ultimaFoto = ""
    }

    Component.onCompleted: recargar()
    // Pagina residente: la camara solo vive mientras la pagina esta visible.
    onVisibleChanged: if (visible) { puente.cmd("/usr/local/bin/salami-camara-prep"); iniciarPreview() } else { pararPreview() }
    Component.onDestruction: pararPreview()
    NumberAnimation { id: entrada; target: raiz; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
    opacity: 1

    Image { id: visor; anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-foto.jpg"; fillMode: Image.PreserveAspectCrop }
    // Visor con la MISMA proporcion que la foto (3:4): antes se recortaba a
    // pantalla completa y el encuadre no coincidia con lo que luego se guarda.
    Item {
        id: marco
        width: parent.width; height: width * 4 / 3
        anchors.centerIn: parent
        clip: true
        Rectangle { anchors.fill: parent; color: "#020604" }
        Image {
            id: preview
            anchors.centerIn: parent
            width: marco.height; height: marco.width
            rotation: -90
            fillMode: Image.PreserveAspectCrop
            visible: raiz.previewOk
            source: raiz.previewOk ? "file:///tmp/salami-preview.jpg?" + raiz.previewTick : ""
        }
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: "#33e8fff4"; border.width: 1 }
    }
    Rectangle { anchors.fill: parent; color: "#061018"; opacity: 0.10 }

    Timer { interval: 1500; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: {
            raiz.camaraOk = puente.existe("/dev/video6")
            if (raiz.camaraOk && !raiz.previewOn) raiz.iniciarPreview()
            else if (!raiz.camaraOk) raiz.pararPreview()
        }
    }
    property int ticsPreview: 0
    Timer { id: previewTimer; interval: 120; repeat: true; running: false
        onTriggered: {
            ticsPreview++
            if (puente.existe("/tmp/salami-preview.jpg")) {
                raiz.previewOk = true
                raiz.previewTick = Date.now()
                // JPEG uniforme (~18 KB) = objetivo tapado; imagen real pesa mucho mas.
                if (ticsPreview % 30 === 1) {
                    var t = puente.ejecutar("stat -c %s /tmp/salami-preview.jpg 2>/dev/null")
                    raiz.lenteTapada = (t !== "" && Number(t) < 25000)
                }
            } else raiz.previewOk = false
        }
    }

    // Avisos honestos
    Rectangle { visible: !raiz.camaraOk; z: 10; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 76 * raiz.esc }
        width: t1.width + 30 * raiz.esc; height: 32 * raiz.esc; radius: 16 * raiz.esc; color: "#cc2a1a1a"; border.color: "#aaffb4a0"; border.width: 1
        Text { id: t1; anchors.centerIn: parent; text: raiz.t("Sin camara en este kernel", "No camera in this kernel"); color: "#ffd9d0"; font.pixelSize: 12 * raiz.esc } }
    Rectangle { visible: raiz.camaraOk && !raiz.previewOk; z: 10; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 76 * raiz.esc }
        width: t2.width + 30 * raiz.esc; height: 32 * raiz.esc; radius: 16 * raiz.esc; color: "#cc1a2a22"; border.color: "#aaffd9a0"; border.width: 1
        Text { id: t2; anchors.centerIn: parent; text: raiz.t("Preparando vista previa", "Preparing preview"); color: "#eafff6"; font.pixelSize: 12 * raiz.esc } }

    Rectangle { visible: raiz.camaraOk && raiz.previewOk && raiz.lenteTapada; z: 10; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 116 * raiz.esc }
        width: t3.width + 30 * raiz.esc; height: 32 * raiz.esc; radius: 16 * raiz.esc; color: "#cc2a2118"; border.color: "#aaffc86a"; border.width: 1
        Text { id: t3; anchors.centerIn: parent; text: raiz.t("Objetivo tapado: la imagen es uniforme", "Lens covered: the image is uniform"); color: "#ffe9c0"; font.pixelSize: 11 * raiz.esc } }

    // Cabecera
    Row {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 * raiz.esc }
        spacing: 10 * raiz.esc
        Rectangle { width: 38 * raiz.esc; height: 38 * raiz.esc; radius: 13 * raiz.esc; color: "#cc0b1210"; border.color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.45); border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Item { width: parent.width - 210 * raiz.esc; height: 1 }
        Text { id: bat; text: "-- %"; color: raiz.texto; font.pixelSize: 15 * raiz.esc; anchors.verticalCenter: parent.verticalCenter }
        Text { id: reloj; text: "--:--"; color: raiz.texto; font.pixelSize: 17 * raiz.esc; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
    }
    Timer { interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: { reloj.text = Qt.formatTime(new Date(), "HH:mm"); bat.text = (puente.leer("/sys/class/power_supply/qcom-battmgr-bat/capacity") || "?") + " %" } }

    // Galeria / obturador
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 * raiz.esc }
        height: 178 * raiz.esc; radius: 28 * raiz.esc
        color: "#e00b1210"
        border.color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.35); border.width: 1
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 16 * raiz.esc }
            spacing: 36 * raiz.esc
            Rectangle { width: 54 * raiz.esc; height: 54 * raiz.esc; radius: 27 * raiz.esc; color: "#cc0b1210"; border.color: raiz.borde; border.width: 1; anchors.verticalCenter: parent.verticalCenter; clip: true
                Image { anchors.fill: parent; source: raiz.ultimaFoto; fillMode: Image.PreserveAspectCrop; visible: raiz.ultimaFoto !== "" }
                Text { anchors.centerIn: parent; text: "▣"; color: raiz.texto; font.pixelSize: 22 * raiz.esc; visible: raiz.ultimaFoto === "" }
                MouseArea { anchors.fill: parent; onClicked: puente.mostrar("galeria") } }
            Rectangle { width: 96 * raiz.esc; height: 96 * raiz.esc; radius: 48 * raiz.esc; color: "transparent"; border.color: Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.85); border.width: 2 * raiz.esc
                Rectangle { anchors.centerIn: parent; width: 78 * raiz.esc; height: 78 * raiz.esc; radius: 39 * raiz.esc; color: "#e6efe9" }
                scale: pulsado ? 0.92 : 1.0; property bool pulsado: false
                Behavior on scale { NumberAnimation { duration: 90 } }
                MouseArea { anchors.fill: parent; onPressed: parent.pulsado = true; onReleased: parent.pulsado = false; onCanceled: parent.pulsado = false;
                    onClicked: { if (raiz.modoActivo !== "Video") flashAnim.restart(); raiz.disparar() } } }
        }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 * raiz.esc }
            spacing: 28 * raiz.esc
            Repeater {
                model: ["Foto", "Video"]
                Text { text: modelData; color: raiz.modoActivo === modelData ? "#ffd9a0" : raiz.suave; font.pixelSize: 14 * raiz.esc
                    Rectangle { anchors { top: parent.bottom; topMargin: 3 * raiz.esc; horizontalCenter: parent.horizontalCenter } width: parent.width; height: 2 * raiz.esc; radius: 1 * raiz.esc; color: "#ffd9a0"; visible: raiz.modoActivo === modelData }
                    MouseArea { anchors.fill: parent; onClicked: raiz.modoActivo = modelData } }
            }
        }
    }

    // Foco manual sobre la vista previa (0x00 cerca - 0x60 lejos).
    Rectangle {
        id: barraFoco
        visible: raiz.previewOk && raiz.modoActivo === "Foto"
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 200 * raiz.esc; leftMargin: 30 * raiz.esc; rightMargin: 30 * raiz.esc }
        height: 40 * raiz.esc; radius: 20 * raiz.esc
        color: "#cc0b1210"; border.color: raiz.borde; border.width: 1
        Text { anchors { left: parent.left; leftMargin: 14 * raiz.esc; verticalCenter: parent.verticalCenter } text: "◎"; color: raiz.acento; font.pixelSize: 15 * raiz.esc }
        GlassSlider { id: foco; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 38 * raiz.esc; rightMargin: 62 * raiz.esc }
            esc: raiz.esc; acento: raiz.acento; value: raiz.focoValor
            onCommitted: function(v) { raiz.aplicarFoco(v) } }
        Text { anchors { right: parent.right; rightMargin: 14 * raiz.esc; verticalCenter: parent.verticalCenter } text: raiz.focoTexto; color: raiz.suave; font.pixelSize: 10 * raiz.esc }
    }

    Timer { id: recargaTimer; interval: 6000; repeat: false; onTriggered: { raiz.recargar(); raiz.ocupado = false; raiz.aviso = "Foto guardada"; raiz.iniciarPreview(); } }
    Timer { id: videoTimer; interval: 45000; repeat: false; onTriggered: {
        var v = puente.ejecutar("ls -t /home/Videos/*.avi 2>/dev/null | head -1")
        raiz.ocupado = false
        raiz.aviso = (v !== "") ? "Video guardado" : "Video fallo"
        raiz.iniciarPreview();
    } }

    // Hook de prueba (autoshot/autovideo)
    Timer { interval: 1000; running: raiz.visible; repeat: true
        onTriggered: {
            if (puente.existe("/tmp/salami-camara-autovideo")) { puente.cmd("rm -f /tmp/salami-camara-autovideo"); raiz.grabarVideo() }
            else if (raiz.camaraOk && puente.existe("/tmp/salami-camara-autoshot")) { puente.cmd("rm -f /tmp/salami-camara-autoshot"); raiz.disparar() }
        } }

    // Visor de la ultima foto
    Rectangle { anchors.fill: parent; color: "#080d0b"; opacity: raiz.verFoto ? 0.94 : 0; visible: raiz.verFoto; z: 20
        Image { anchors.fill: parent; source: raiz.ultimaFoto; fillMode: Image.PreserveAspectFit }
        MouseArea { anchors.fill: parent; onClicked: raiz.verFoto = false } }

    // Flash del obturador y aviso
    // Destello del disparador: solo al pulsar, nunca al abrir la pagina.
    Rectangle { id: destello; anchors.fill: parent; color: "#ffffff"; opacity: 0; z: 30
        SequentialAnimation { id: flashAnim; NumberAnimation { target: destello; property: "opacity"; from: 0.18; to: 0; duration: 220; easing.type: Easing.OutQuad } } }
    Rectangle { visible: raiz.aviso !== ""; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 210 * raiz.esc }
        width: textoAviso.width + 34 * raiz.esc; height: 36 * raiz.esc; radius: 18 * raiz.esc; color: "#cc0c1622"; border.color: raiz.borde; border.width: 1
        Text { id: textoAviso; anchors.centerIn: parent; text: raiz.aviso; color: raiz.texto; font.pixelSize: 13 * raiz.esc }
        Timer { interval: 2200; running: raiz.aviso !== "" && !raiz.ocupado; onTriggered: raiz.aviso = "" } }
}