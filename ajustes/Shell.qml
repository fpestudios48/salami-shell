// Shell.qml — ventana unica con paginas residentes (SALAMI, 2026-12-04).
//
// Antes cada apertura hacia QQuickView::setSource(): se destruia la escena y se
// reconstruia la pagina (imagen de fondo incluida) y el cliente salami-ui se
// relanzaba. Ahora cada pagina se carga una vez (Loader) y se muestra u oculta;
// el cambio de pagina no reconstruye nada.
//
// Contrato con C++ (main.cpp):
//   mostrar(modo) -> bool   true si la pagina acaba de crearse (frio)
// El C++ llama a mostrar() al arrancar y por cada comando del socket.
import QtQuick
import QtQuick.Window

Item {
    id: shell
    property string modo: ""
    // La ventana esta visible: al ocultar la shell (Cerrar) se paran los
    // temporizadores de las paginas y la camara, sin cerrar el proceso.
    readonly property bool ventanaVisible: Window.window ? Window.window.visible : false
    // La UI es vertical: si la pantalla queda en horizontal, se avisa y se vuelve
    // sola a vertical (salida de emergencia si un giro deja la pantalla atrapada).
    readonly property bool horizontal: width > height
    property bool horizontalPermitido: false
    // El marcador lo crea "salami-rotar forzar" (solo pruebas): se sondea porque
    // puente.existe() no es una propiedad observable.
    Timer {
        interval: 500
        running: shell.horizontal
        repeat: true
        onTriggered: shell.horizontalPermitido = puente.existe("/run/salami-horizontal-permitido")
    }

    function cargador(m) {
        if (m === "launcher") return lLauncher
        if (m === "camara") return lCamara
        if (m === "reloj") return lReloj
        if (m === "bateria") return lBateria
        if (m === "panel") return lPanel
        if (m === "eventos") return lEventos
        if (m === "ventanas") return lVentanas
        if (m === "galeria") return lGaleria
        if (m === "ajustes") return lAjustes
        return null
    }

    // Devuelve true si la pagina se crea en esta llamada (primera apertura).
    function mostrar(m) {
        var l = cargador(m)
        if (!l) {
            m = "ajustes"
            l = lAjustes
        }
        var frio = !l.active
        if (shell.modo === "camara" && m !== "camara")
            puente.cmd("/usr/local/bin/salami-cam-preview stop")
        shell.modo = m
        if (!l.active) l.active = true
        return frio
    }

    // Precalienta las paginas sin efectos al cargar (la camara no se precarga).
    // Quita la latencia de la primera apertura del camino del usuario.
    function precargar() {
        var lista = ["panel", "eventos", "ajustes", "ventanas", "reloj", "bateria", "galeria"]
        for (var i = 0; i < lista.length; i++) {
            var l = cargador(lista[i])
            if (l && !l.active) l.active = true
        }
    }
    Timer { interval: 2500; running: true; repeat: false; onTriggered: shell.precargar() }

    Loader { id: lLauncher; source: "Launcher.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "launcher"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "launcher" && shell.ventanaVisible }) }
    Loader { id: lPanel; source: "Panel.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "panel"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "panel" && shell.ventanaVisible }) }
    Loader { id: lEventos; source: "Eventos.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "eventos"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "eventos" && shell.ventanaVisible }) }
    Loader { id: lAjustes; source: "Ajustes.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "ajustes"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "ajustes" && shell.ventanaVisible }) }
    Loader { id: lVentanas; source: "Ventanas.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "ventanas"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "ventanas" && shell.ventanaVisible }) }
    Loader { id: lReloj; source: "Reloj.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "reloj"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "reloj" && shell.ventanaVisible }) }
    Loader { id: lBateria; source: "Bateria.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "bateria"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "bateria" && shell.ventanaVisible }) }
    Loader { id: lGaleria; source: "Galeria.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "galeria"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "galeria" && shell.ventanaVisible }) }
    Loader { id: lCamara; source: "Camara.qml"; active: false; anchors.fill: parent
        visible: shell.modo === "camara"
        onLoaded: item.visible = Qt.binding(function() { return shell.modo === "camara" && shell.ventanaVisible }) }

    // Salida de emergencia de orientacion: aviso + vuelta automatica a vertical.
    // "salami-rotar forzar" deja /run/salami-horizontal-permitido para pruebas.
    Timer {
        interval: 1200
        running: shell.horizontal && !shell.horizontalPermitido
        repeat: false
        onTriggered: puente.cmd("/usr/local/bin/salami-rotar normal")
    }
    Rectangle {
        anchors.fill: parent
        z: 1000
        visible: shell.horizontal && !shell.horizontalPermitido
        color: "#e6060a08"
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.8
            spacing: 18
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Orientacion no soportada"
                   color: "#f2fbf6"; font.pixelSize: 30; font.weight: Font.Light }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                   text: "La interfaz es vertical. Si la pantalla sigue en horizontal, volvera sola a vertical."
                   color: "#a9c3b7"; font.pixelSize: 16 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 240; height: 56; radius: 28
                color: "#2b7fe6c0"; border.color: "#a8f5d0"; border.width: 1
                Text { anchors.centerIn: parent; text: "Volver a vertical"; color: "#f2fbf6"; font.pixelSize: 18 }
                MouseArea { anchors.fill: parent; onClicked: puente.cmd("/usr/local/bin/salami-rotar normal") }
            }
        }
    }
}
