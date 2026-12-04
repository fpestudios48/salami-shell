// Eventos.qml — pagina de eventos/notificaciones estilo Sailfish.
import QtQuick

Item {
    id: raiz
    property real esc: width / 432.0
    property color acento: "#7fe6c0"
    property color texto: "#f2fbf6"
    property color suave: "#a9c3b7"
    property int notifs: 0
    property string idioma: puente.idioma()

    function t(es, en) { return idioma === "en" ? en : es; }

    Image { anchors.fill: parent; source: "file:///usr/local/share/salami/fondo-ui.png"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { anchors.fill: parent; color: "#06100c"; opacity: 0.62 }

    Row {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 20 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
        Column { spacing: 1 * raiz.esc
            Text { id: hora; text: "--:--"; color: raiz.texto; font.pixelSize: 34 * raiz.esc; font.weight: Font.Light }
            Text { id: fecha; text: ""; color: raiz.suave; font.pixelSize: 11 * raiz.esc } }
        Item { width: parent.width - 250 * raiz.esc; height: 1 }
        Rectangle { width: 42 * raiz.esc; height: 42 * raiz.esc; radius: 21 * raiz.esc; color: "transparent"; border.color: "#88e8fff4"; border.width: 1
            Text { anchors.centerIn: parent; text: "×"; color: raiz.texto; font.pixelSize: 24 * raiz.esc }
            MouseArea { anchors.fill: parent; onClicked: puente.salir() } }
    }
    Timer { interval: 1000; running: raiz.visible; repeat: true; triggeredOnStart: true
        onTriggered: { var d = new Date(); hora.text = Qt.formatTime(d, "HH:mm"); var dias = ["domingo","lunes","martes","miercoles","jueves","viernes","sabado"]; var meses = ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"]; fecha.text = dias[d.getDay()] + ", " + d.getDate() + " de " + meses[d.getMonth()] } }

    Text {
        anchors { left: parent.left; top: parent.top; topMargin: 110 * raiz.esc; leftMargin: 24 * raiz.esc }
        text: raiz.t("EVENTOS", "EVENTS"); color: raiz.acento; font.pixelSize: 13 * raiz.esc; font.letterSpacing: 4 * raiz.esc
    }
    Text {
        anchors { left: parent.left; top: parent.top; topMargin: 140 * raiz.esc; leftMargin: 24 * raiz.esc }
        text: raiz.notifs > 0 ? (raiz.notifs + raiz.t(" notificaciones pendientes", " pending notifications")) : raiz.t("Sin notificaciones", "No notifications"); color: raiz.texto; font.pixelSize: 24 * raiz.esc; font.weight: Font.Light
    }
    Text {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 190 * raiz.esc; leftMargin: 24 * raiz.esc; rightMargin: 24 * raiz.esc }
        text: raiz.t("Las notificaciones y acciones rapidas se abren en el panel de notificaciones del sistema.", "Notifications and quick actions open in the system notification panel."); color: raiz.suave; font.pixelSize: 11 * raiz.esc; wrapMode: Text.WordWrap
    }

    Row {
        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 260 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc }
        spacing: 12 * raiz.esc
        CircleTile { esc: raiz.esc; glyph: "◔"; label: "Panel"; onClicked: puente.mostrar("panel") }
        CircleTile { esc: raiz.esc; glyph: "⚙"; label: "Ajustes"; onClicked: puente.mostrar("ajustes") }
        CircleTile { esc: raiz.esc; glyph: "▣"; label: "Captura"; onClicked: puente.cmd("/usr/local/bin/salami-shot") }
        CircleTile { esc: raiz.esc; glyph: "⌂"; label: raiz.t("Inicio", "Home"); onClicked: puente.mostrar("launcher") }
    }

    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 380 * raiz.esc; leftMargin: 22 * raiz.esc; rightMargin: 22 * raiz.esc } height: 60 * raiz.esc; color: "#22000000"; border.color: "#33e8fff4"; border.width: 1
        Text { anchors.centerIn: parent; text: raiz.t("Abrir notificaciones del sistema", "Open system notifications"); color: raiz.texto; font.pixelSize: 13 * raiz.esc }
        MouseArea { anchors.fill: parent; onClicked: { puente.salir(); puente.cmd("swaync-client --open-panel --skip-wait") } } }

    Timer { interval: 2000; running: raiz.visible; repeat: true; triggeredOnStart: true; onTriggered: {
        var s = puente.leer("/run/salami-estado"); var l = s ? s.split("\n") : [];
        for (var i=0;i<l.length;i++){ var p=l[i].split("="); if(p.length>1 && p[0]==="notifs") raiz.notifs=Number(p[1]); }
    } }
    CloseBar { esc: raiz.esc }
}
