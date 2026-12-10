// Camara.qml — camara con vista previa real (JPEG ligero) y controles honestos.
import QtQuick
import QtQuick.Window

Item {
    id: raiz
    // En horizontal la pagina ocupa toda la ventana (Shell.qml), asi que la escala sale del ALTO:
    // los controles se quedan del tamano de vertical en vez de agigantarse con 2412 px de ancho.
    readonly property bool horizontal: width > height
    property real esc: horizontal ? height / 964.0 : width / 432.0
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
    property bool preparada: false
    // Disparo real: /run/salami-snapshot-estado lo publica salami-snapshot
    // (running/ok/error). La UI espera ese fichero en vez de suponer que guardo.
    property double snapT0: 0
    // Video: duracion REAL (frames/fps), estado en vivo y cancelacion.
    property int videoFrames: 10
    property int videoFps: 10
    property bool videoAudio: false
    property bool grabando: false
    property int videoProgreso: 0
    property int videoTics: 0
    property string videoDetalle: ""
    property string videoRun: ""
    property string videoInfo: ""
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

    // --- Video: duracion real, progreso y cancelacion ---------------------
    // La duracion que se ensena sale de frames/fps, no de un temporizador
    // inventado: 10 frames a 10 fps son 1,0 s (el AVI MJPEG declara ese ritmo).
    function durTxt() {
        var d = (raiz.videoFrames / raiz.videoFps).toFixed(1)
        return raiz.idioma === "en" ? d : d.replace(".", ",")
    }
    function textoVideo() {
        var a = raiz.videoAudio ? raiz.t("con audio", "with audio") : raiz.t("sin audio", "no audio")
        return raiz.videoFrames + " " + raiz.t("frames", "frames") + " · " + raiz.durTxt() +
               " s · MJPEG 2048x1536 · " + a
    }
    // Lee los limites reales del grabador (una sola vez por apertura).
    function cargarInfoVideo() {
        // El grep evita llamar a "info" en una version antigua del grabador
        // (que arrancaria una captura al no entender el subcomando).
        var s = puente.ejecutar("grep -q 'salami-video info' /usr/local/bin/salami-video && " +
                                "/usr/local/bin/salami-video info")
        if (!s || s.indexOf("frames=") < 0) { raiz.videoInfo = raiz.textoVideo(); return }
        var kv = {}
        var partes = s.split(" ")
        for (var i = 0; i < partes.length; i++) {
            var j = partes[i].indexOf("=")
            if (j > 0) kv[partes[i].slice(0, j)] = partes[i].slice(j + 1)
        }
        if (kv.frames) raiz.videoFrames = Number(kv.frames)
        if (kv.fps) raiz.videoFps = Number(kv.fps)
        raiz.videoAudio = (kv.audio === "1")
        raiz.videoInfo = raiz.textoVideo()
    }
    function terminarVideo(tipo, mensaje, conAudio) {
        videoPollTimer.stop()
        raiz.grabando = false
        raiz.ocupado = false
        raiz.videoTics = 0
        if (tipo === "listo") {
            raiz.videoProgreso = 100
            var extra = conAudio ? raiz.t(" con audio", " with audio") : raiz.t(" sin audio", " no audio")
            raiz.aviso = raiz.t("Video guardado", "Video saved") + " (" + raiz.durTxt() + " s" + extra + ")"
            raiz.recargar()
        } else if (tipo === "cancelado") {
            raiz.aviso = raiz.t("Video cancelado", "Video cancelled")
        } else {
            raiz.aviso = raiz.t("Video fallo", "Video failed") + (mensaje ? ": " + mensaje : "")
        }
        if (raiz.visible) raiz.iniciarPreview()
    }
    function leerEstadoVideo() {
        if (!raiz.grabando) return
        raiz.videoTics += 1
        var s = puente.leer("/run/salami-video.estado")
        if (s !== "") {
            var kv = {}
            var lineas = s.split("\n")
            for (var i = 0; i < lineas.length; i++) {
                var j = lineas[i].indexOf("=")
                if (j > 0) kv[lineas[i].slice(0, j)] = lineas[i].slice(j + 1)
            }
            // Solo vale el estado de ESTA grabacion: un estado viejo no cuela.
            if (kv.run === raiz.videoRun) {
                raiz.videoProgreso = Number(kv.progreso || 0)
                if (kv.detalle) raiz.videoDetalle = kv.detalle
                if (kv.fase === "listo") { raiz.terminarVideo("listo", "", kv.audio === "1"); return }
                if (kv.fase === "error") { raiz.terminarVideo("error", kv.detalle, false); return }
                if (kv.fase === "cancelado") { raiz.terminarVideo("cancelado", "", false); return }
            }
        }
        // Red de seguridad: si el grabador muere sin estado final, no girar para siempre.
        if (raiz.videoTics > 900) raiz.terminarVideo("error", raiz.t("sin respuesta del grabador",
                                                                    "recorder not responding"), false)
    }
    function grabarVideo() {
        if (raiz.grabando) return
        if (!puente.existe("/usr/local/bin/salami-video")) {
            raiz.aviso = raiz.t("Sin grabador de video", "No video recorder"); return
        }
        raiz.pararPreview()
        raiz.grabando = true
        raiz.ocupado = true
        raiz.videoProgreso = 0
        raiz.videoTics = 0
        raiz.videoDetalle = raiz.t("preparando...", "preparing...")
        raiz.videoRun = "" + Date.now()
        puente.cmd("rm -f /run/salami-video.estado /run/salami-video.cancelar; /usr/local/bin/salami-video " +
                   raiz.videoFrames + " " + raiz.videoFps + " " + raiz.videoRun)
        raiz.aviso = raiz.t("Grabando " + raiz.durTxt() + " s...", "Recording " + raiz.durTxt() + " s...")
        videoPollTimer.start()
    }
    function cancelarVideo() {
        if (!raiz.grabando) return
        puente.cmd("touch /run/salami-video.cancelar")
        raiz.videoDetalle = raiz.t("cancelando...", "cancelling...")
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
        if (raiz.grabando) return
        if (raiz.modoActivo === "Video") { raiz.grabarVideo(); return; }
        if (!raiz.camaraOk) { raiz.aviso = raiz.t("Sin camara en este kernel", "No camera in this kernel"); return; }
        if (raiz.ocupado) return
        // Sin vista previa el disparo cae al camino lento (salami-foto, minutos):
        // se arranca la vista previa y se pide al usuario que repita.
        if (!raiz.previewOk) {
            if (!raiz.previewOn) iniciarPreview()
            raiz.aviso = raiz.t("Preparando la camara; pulsa otra vez en un momento", "Preparing camera; tap again in a moment")
            return
        }
        raiz.ocupado = true
        raiz.snapT0 = Date.now() / 1000
        raiz.aviso = raiz.t("Capturando...", "Capturing...")
        puente.cmd("/usr/local/bin/salami-snapshot")
        snapTimer.start()
    }
    // Lee el resultado real del disparo que publica salami-snapshot.
    function comprobarDisparo() {
        if (!raiz.ocupado) { snapTimer.stop(); return }
        if (Date.now() / 1000 - raiz.snapT0 > 180) {
            snapTimer.stop(); raiz.ocupado = false
            raiz.aviso = raiz.t("La foto no termino en 3 min (revisa /home/log/salami-snapshot.log)",
                                "Photo did not finish in 3 min (see /home/log/salami-snapshot.log)")
            return
        }
        var s = puente.leer("/run/salami-snapshot-estado") || ""
        if (s === "") return
        var p = s.split("|")
        if (p.length < 2) return
        var ep = Number(p[1])
        if (!(ep >= raiz.snapT0 - 1)) return   // resultado viejo
        if (p[0] === "running") return
        snapTimer.stop()
        raiz.ocupado = false
        if (raiz.visible) raiz.iniciarPreview()
        if (p[0] === "ok") {
            raiz.recargar()
            raiz.aviso = raiz.t("Foto guardada", "Photo saved")
        } else {
            raiz.aviso = raiz.t("Foto NO guardada: ", "Photo NOT saved: ") + (p[2] || "error")
        }
    }
    function recargar() {
        // Desde 2.54.12 la foto se guarda en JPEG; el BMP queda como respaldo.
        // El "?t" evita que QML reutilice la imagen cacheada de ultima.jpg
        // (sintoma: se hacia la foto y la miniatura seguia siendo la anterior).
        var base = ""
        // El BMP es el que sale del convertidor con color (raw10color + CCM); el JPG queda
        // como archivo y su convertidor (raw10jpg) auto-nivela y deja dominante verde.
        if (puente.existe("/home/Pictures/ultima.bmp")) base = "file:///home/Pictures/ultima.bmp"
        else if (puente.existe("/home/Pictures/ultima.jpg")) base = "file:///home/Pictures/ultima.jpg"
        raiz.ultimaFoto = base === "" ? "" : base + "?" + Date.now()
    }

    // Orientacion de la vista previa: la MISMA que la foto. Fuente de verdad:
    // el transform efectivo de la salida (/usr/local/bin/salami-rotacion-foto),
    // no el bucket del acelerometro: con la camara horizontal (pitch ~0) el
    // bucket confundia la pose vertical con una lateral y la foto salia girada
    // 90/180 respecto a lo que ya se veia en la vista previa.
    property int rotPreview: -90
    readonly property bool rotSwap: raiz.rotPreview === -90 || raiz.rotPreview === 90
    function actualizarOrientacion() {
        puente.ejecutarAsync("/usr/local/bin/salami-rotacion-foto", function(s) {
            var a = parseInt(s)
            if (a === 0 || a === 90 || a === -90 || a === 180) raiz.rotPreview = a
        })
    }
    Timer { interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizarOrientacion() }

    // Preparacion de la camara al mostrarse la pagina. El flag evita hacerlo dos
    // veces si ademas llega el timer de red de seguridad que hay mas abajo.
    function preparar() {
        if (raiz.preparada) return
        raiz.preparada = true
        puente.cmd("/usr/local/bin/salami-camara-prep")
        iniciarPreview()
        // Orientacion segun el transform efectivo de la salida (no el accel).
        actualizarOrientacion()
    }
    Component.onCompleted: recargar()
    // Pagina residente: la camara solo vive mientras la pagina esta visible.
    onVisibleChanged: {
        if (visible) {
            if (raiz.modoActivo === "Video") raiz.cargarInfoVideo()
            if (raiz.grabando) { videoPollTimer.start(); raiz.leerEstadoVideo() }
            else raiz.preparar()
        } else {
            pararPreview()
            raiz.preparada = false
        }
    }
    // Red de seguridad de la primera apertura: si la pagina se crea ya visible,
    // onVisibleChanged no llega a dispararse (el bug de tras reiniciar, que dejaba
    // la camara en "Sin camara en este kernel" hasta cerrar y volver a abrir).
    Timer { interval: 400; running: true; repeat: false
        onTriggered: if (raiz.visible && !raiz.grabando) raiz.preparar() }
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
            // En vertical (rotSwap) se intercambian ancho/alto; girado se usa
            // el marco tal cual (el contenido ya viene derecho en el raw).
            width: raiz.rotSwap ? marco.height : marco.width
            height: raiz.rotSwap ? marco.width : marco.height
            rotation: raiz.rotPreview
            fillMode: Image.PreserveAspectCrop
            visible: raiz.previewOk
            source: raiz.previewOk ? "file:///tmp/salami-preview.jpg?" + raiz.previewTick : ""
        }
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: "#33e8fff4"; border.width: 1 }
    }
    Rectangle { anchors.fill: parent; color: "#061018"; opacity: 0.10 }

    Timer { interval: 1500; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (raiz.grabando) return
            raiz.camaraOk = puente.existe("/dev/video6")
            if (raiz.camaraOk && !raiz.previewOn) raiz.iniciarPreview()
            else if (!raiz.camaraOk && raiz.previewOn) raiz.pararPreview()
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
                    // F12: el sondeo del tamano no bloquea la GUI; llega por callback.
                    puente.ejecutarAsync("stat -c %s /tmp/salami-preview.jpg 2>/dev/null", function(t) {
                        raiz.lenteTapada = (t !== "" && Number(t) < 25000)
                    })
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
                    MouseArea { anchors.fill: parent; onClicked: {
                        raiz.modoActivo = modelData
                        if (modelData === "Video") raiz.cargarInfoVideo()
                    } } }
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

    // Sondeo del resultado del disparo (salami-snapshot publica el estado).
    Timer { id: snapTimer; interval: 400; repeat: true; onTriggered: raiz.comprobarDisparo() }
    // Estado en vivo del grabador mientras se graba (300 ms; leer() es una
    // lectura de fichero, no bloquea). Antes esto era un timer ciego de 45 s.
    Timer { id: videoPollTimer; interval: 300; repeat: true; running: raiz.grabando && raiz.visible
        onTriggered: raiz.leerEstadoVideo() }

    // Hook de prueba (autoshot/autovideo)
    Timer { interval: 1000; running: raiz.visible; repeat: true
        onTriggered: {
            if (puente.existe("/tmp/salami-camara-autovideo")) { puente.cmd("rm -f /tmp/salami-camara-autovideo"); raiz.grabarVideo() }
            else if (raiz.camaraOk && puente.existe("/tmp/salami-camara-autoshot")) { puente.cmd("rm -f /tmp/salami-camara-autoshot"); raiz.disparar() }
        } }

    // Info honesta del modo Video: duracion real, resolucion y si hay audio.
    Rectangle {
        id: barraVideo
        visible: raiz.modoActivo === "Video" && !raiz.grabando && raiz.aviso === ""
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 200 * raiz.esc }
        width: textoVideoInfo.width + 28 * raiz.esc; height: 30 * raiz.esc; radius: 15 * raiz.esc
        color: "#cc0b1210"; border.color: raiz.borde; border.width: 1
        Text { id: textoVideoInfo; anchors.centerIn: parent
            text: raiz.videoInfo !== "" ? raiz.videoInfo : raiz.textoVideo()
            color: raiz.suave; font.pixelSize: 10 * raiz.esc }
    }

    // Progreso real de la grabacion y boton de cancelar.
    Rectangle {
        id: panelGrabacion
        visible: raiz.grabando
        z: 15
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 200 * raiz.esc }
        width: parent.width - 48 * raiz.esc; height: 66 * raiz.esc; radius: 18 * raiz.esc
        color: "#e60b1210"; border.color: Qt.rgba(1, 0.42, 0.42, 0.55); border.width: 1
        Rectangle { width: 9 * raiz.esc; height: 9 * raiz.esc; radius: 4.5 * raiz.esc; color: "#ff5a5a"
            anchors { left: parent.left; top: parent.top; leftMargin: 16 * raiz.esc; topMargin: 14 * raiz.esc }
            SequentialAnimation on opacity { loops: Animation.Infinite
                NumberAnimation { from: 1; to: 0.25; duration: 700 }
                NumberAnimation { from: 0.25; to: 1; duration: 700 } } }
        Text { anchors { left: parent.left; top: parent.top; leftMargin: 32 * raiz.esc; topMargin: 9 * raiz.esc }
            text: raiz.t("Grabando", "Recording") + " · " + raiz.durTxt() + " s"
            color: raiz.texto; font.pixelSize: 12 * raiz.esc }
        Text { anchors { right: parent.right; top: parent.top; rightMargin: 108 * raiz.esc; topMargin: 9 * raiz.esc }
            text: raiz.videoProgreso + " %"; color: raiz.acento; font.pixelSize: 12 * raiz.esc }
        Text { anchors { left: parent.left; bottom: parent.bottom; leftMargin: 16 * raiz.esc; bottomMargin: 10 * raiz.esc }
            width: parent.width - 200 * raiz.esc; elide: Text.ElideRight
            text: raiz.videoDetalle; color: raiz.suave; font.pixelSize: 9.5 * raiz.esc }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 10 * raiz.esc
                      leftMargin: 16 * raiz.esc; rightMargin: 104 * raiz.esc }
            height: 4 * raiz.esc; radius: 2 * raiz.esc; color: "#33ffffff"
            Rectangle { width: parent.width * (raiz.videoProgreso / 100.0); height: parent.height
                radius: parent.radius; color: raiz.acento }
        }
        Rectangle {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 12 * raiz.esc }
            width: 84 * raiz.esc; height: 32 * raiz.esc; radius: 16 * raiz.esc
            color: "#33ff6b6b"; border.color: "#aaff9a9a"; border.width: 1
            Text { anchors.centerIn: parent; text: raiz.t("Cancelar", "Cancel"); color: "#ffe9e9"; font.pixelSize: 11 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: raiz.cancelarVideo() }
        }
    }

    // Visor de la ultima foto
    Rectangle { anchors.fill: parent; color: "#080d0b"; opacity: raiz.verFoto ? 0.94 : 0; visible: raiz.verFoto; z: 20
        Image { anchors.fill: parent; source: raiz.ultimaFoto; fillMode: Image.PreserveAspectFit }
        MouseArea { anchors.fill: parent; onClicked: raiz.verFoto = false } }

    // Flash del obturador y aviso
    // Destello del disparador: solo al pulsar, nunca al abrir la pagina.
    Rectangle { id: destello; anchors.fill: parent; color: "#ffffff"; opacity: 0; z: 30
        SequentialAnimation { id: flashAnim; NumberAnimation { target: destello; property: "opacity"; from: 0.18; to: 0; duration: 220; easing.type: Easing.OutQuad } } }
    Rectangle { visible: raiz.aviso !== ""; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 252 * raiz.esc }
        width: textoAviso.width + 34 * raiz.esc; height: 36 * raiz.esc; radius: 18 * raiz.esc; color: "#cc0c1622"; border.color: raiz.borde; border.width: 1
        Text { id: textoAviso; anchors.centerIn: parent; text: raiz.aviso; color: raiz.texto; font.pixelSize: 13 * raiz.esc }
        Timer { interval: 2200; running: raiz.aviso !== "" && !raiz.ocupado; onTriggered: raiz.aviso = "" } }
}
