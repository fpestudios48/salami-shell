// Ajustes.qml — ajustes planos (ES/EN).
import QtQuick

Item {
    id: raiz
    property real esc: width / 432.0
    property color acento: "#7fe6c0"
    property color texto: "#f2fbf6"
    property color suave: "#9fb9ad"
    property bool btActivo: false
    property string kernel: ""
    property string clave: ""
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }

    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-ui.png"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#06100c"; opacity: 0.68 }

    function actualizar() {
        var s = puente.leer("/run/salami-estado");
        if (s) { var l = s.split("\n"); for (var i=0;i<l.length;i++){ var p=l[i].split("="); if(p.length<2) continue; if(p[0]==="brillo") brillo.value=Number(p[1])/100; else if(p[0]==="volumen") volumen.value=Number(p[1])/100; else if(p[0]==="bt") btActivo=(p[1]==="yes"); } }
        kernel = puente.ejecutar("uname -r");
        clave = puente.ejecutar("/usr/local/bin/salami-clave estado");
    }
    Timer { interval: 4000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: raiz.actualizar() }
    Timer { id: refresco; interval: 700; repeat: false; onTriggered: raiz.actualizar() }

    Row {
        id: cabecera
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 18 * raiz.esc; leftMargin: 20 * raiz.esc; rightMargin: 20 * raiz.esc }
        spacing: 12 * raiz.esc
        Rectangle { width: 40 * raiz.esc; height: 40 * raiz.esc; radius: 20 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "‹"; color: raiz.texto; font.pixelSize: 26 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Text { text: raiz.t("Ajustes", "Settings"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light }
            Text { text: raiz.t("Sistema y dispositivo", "System and device"); color: raiz.suave; font.pixelSize: 10 * raiz.esc } }
    }

    Flickable {
        anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: parent.bottom; bottomMargin: 46 * raiz.esc; topMargin: 14 * raiz.esc }
        contentWidth: width; contentHeight: col.height + 30 * raiz.esc; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column { id: col; x: 22 * raiz.esc; width: parent.width - 44 * raiz.esc; spacing: 2 * raiz.esc
            Text { text: raiz.t("PANTALLA", "DISPLAY"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 6 * raiz.esc }
            GlassSlider { id: brillo; width: parent.width; esc: raiz.esc; acento: raiz.acento; onCommitted: function(v) { puente.cmd("/usr/local/bin/salami-brillo " + Math.round(v*100)) } }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "⟳"; titulo: raiz.t("Rotar pantalla", "Rotate screen"); subtitulo: raiz.t("Desactivada: interfaz vertical", "Disabled: portrait UI"); onClicked: puente.cmd("/usr/local/bin/salami-rotar") }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "⌨"; titulo: raiz.t("Teclado", "Keyboard"); subtitulo: raiz.t("Mostrar u ocultar", "Show or hide"); onClicked: puente.cmd("/usr/local/bin/salami-teclado") }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "▣"; titulo: raiz.t("Captura de pantalla", "Screenshot"); onClicked: puente.cmd("/usr/local/bin/salami-shot") }
            Text { text: raiz.t("SONIDO", "SOUND"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            GlassSlider { id: volumen; width: parent.width; esc: raiz.esc; acento: raiz.acento; onCommitted: function(v) { puente.cmd("/usr/local/bin/salami-volumen " + Math.round(v*100)) } }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "♪"; titulo: raiz.t("Silenciar", "Mute"); subtitulo: raiz.t("Activar o quitar el mute", "Toggle mute"); onClicked: { puente.cmd("/usr/local/bin/salami-volumen mute"); refresco.start() } }
            Text { text: raiz.t("CONEXIONES", "CONNECTIONS"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "⌁"; titulo: "Bluetooth"; valor: raiz.btActivo ? raiz.t("Encendido", "On") : raiz.t("Apagado", "Off"); activo: raiz.btActivo; onClicked: { puente.cmd("/usr/local/bin/salami-bt"); refresco.start() } }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "◈"; titulo: "WiFi"; subtitulo: raiz.t("Elegir red y conectar", "Choose network and connect"); onClicked: puente.cmd("/usr/local/bin/salami-red") }
            Text { text: raiz.t("SEGURIDAD", "SECURITY"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "⚿"; titulo: raiz.t("Bloqueo de pantalla", "Screen lock"); valor: raiz.clave === "definida" ? raiz.t("Activado", "On") : raiz.t("Sin clave", "No key"); subtitulo: raiz.clave === "definida" ? "" : raiz.t("Poner una clave", "Set a key"); onClicked: { puente.cmd("/usr/local/bin/salami-terminal -e /usr/local/bin/salami-clave poner"); puente.salir() } }
            SailRow { visible: raiz.clave === "definida"; width: parent.width; esc: raiz.esc; glyph: "⨯"; titulo: raiz.t("Quitar clave", "Remove key"); subtitulo: raiz.t("Desactiva la pantalla de bloqueo", "Disables the lock screen"); onClicked: { puente.cmd("/usr/local/bin/salami-terminal -e /usr/local/bin/salami-clave quitar"); puente.salir() } }
            Text { text: raiz.t("CAMARA", "CAMERA"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "◉"; titulo: raiz.t("Calibrar color", "Calibrate colour"); subtitulo: raiz.t("Apunta a una pared blanca y espera 15 s", "Point at a white wall and wait 15 s"); onClicked: { puente.cmd("/usr/local/bin/salami-awb-calibrar >/tmp/awb-ui.log 2>&1"); puente.salir() } }
            Text { text: raiz.t("SISTEMA", "SYSTEM"); color: raiz.acento; font.pixelSize: 10 * raiz.esc; font.letterSpacing: 2 * raiz.esc; topPadding: 16 * raiz.esc }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "◔"; titulo: raiz.t("Eventos", "Events"); subtitulo: raiz.t("Notificaciones y accesos", "Notifications and shortcuts"); onClicked: puente.mostrar("eventos") }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "⊞"; titulo: raiz.t("Lanzador", "Launcher"); subtitulo: raiz.t("Aplicaciones", "Applications"); onClicked: puente.mostrar("launcher") }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "◑"; titulo: raiz.t("Idioma", "Language"); valor: raiz.idioma === "en" ? "English" : "Español"; subtitulo: raiz.t("Toca para cambiar (reinicia la interfaz)", "Tap to change (restarts the UI)"); onClicked: puente.cmd("sh -c '/usr/local/bin/salami-idioma toggle; sleep 0.3; /usr/local/bin/salami-recuperar shell'") }
            SailRow { width: parent.width; esc: raiz.esc; glyph: "⟲"; titulo: raiz.t("Reiniciar interfaz", "Restart interface"); subtitulo: raiz.t("Si la pantalla se queda atascada", "If the screen gets stuck"); onClicked: { puente.cmd("/usr/local/bin/salami-recuperar shell"); puente.salir() } }
            Text { text: raiz.kernel; color: raiz.suave; font.pixelSize: 9 * raiz.esc; topPadding: 12 * raiz.esc; bottomPadding: 18 * raiz.esc }
        }
    }
    CloseBar { esc: raiz.esc }
}
