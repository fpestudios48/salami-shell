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
    // Al ocultar la shell (Cerrar) se cierran tambien los paneles abiertos: la
    // proxima apertura empieza limpia y no hereda un panel a medias. Tambien se
    // olvida la pagina de debajo; si no, reabrir un panel volveria a una base
    // vieja y el cierre dejaria de ser determinista.
    onVentanaVisibleChanged: {
        if (!ventanaVisible) { shell.modo = ""; shell.modoBase = "launcher" }
    }
    // La UI es vertical: si la pantalla queda en horizontal, se avisa y se vuelve
    // sola a vertical (salida de emergencia si un giro deja la pantalla atrapada).
    readonly property bool horizontal: width > height
    property bool horizontalPermitido: false
    // Tema: acento y fondo se sondean de /run; las paginas cargadas los reciben
    // por binding, sin reiniciar la UI.
    property color acento: "#7fe6c0"
    // Paleta derivada del acento (2026-12-10): los tonos neutros no se escriben
    // a mano en cada pagina; se calculan del acento activo para que cada tema
    // se vea de su color. mezcla(a, b, t) devuelve a*(1-t) + b*t canal a canal
    // y conserva el alfa de a.
    function mezcla(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t,
                       a.g + (b.g - a.g) * t,
                       a.b + (b.b - a.b) * t,
                       a.a)
    }
    readonly property color texto: mezcla(acento, Qt.rgba(1, 1, 1, 1), 0.88)
    readonly property color suave: mezcla(acento, Qt.rgba(0.62, 0.62, 0.62, 1), 0.55)
    readonly property color tinte: mezcla(acento, Qt.rgba(0, 0, 0, 1), 0.92)
    readonly property color tinteOpa: Qt.rgba(tinte.r, tinte.g, tinte.b, 0.5)
    readonly property color borde: Qt.rgba(acento.r, acento.g, acento.b, 0.33)
    readonly property color bordeSuave: Qt.rgba(acento.r, acento.g, acento.b, 0.20)
    property string fondoVersion: ""
    Timer {
        interval: 700; repeat: true; running: true
        onTriggered: {
            var a = puente.leer("/run/salami-tema")
            if (a && a.length >= 6) shell.acento = "#" + a.trim()
            var f = puente.leer("/run/salami-fondo-tick")
            if (f && puente.existe("/usr/local/share/salami/fondo-ui.png"))
                shell.fondoVersion = f.trim()
            else
                shell.fondoVersion = ""
        }
    }

    function t(es, en) { return puente.idioma() === "en" ? en : es; }

    function inyectar(item) {
        if (item.acento !== undefined) item.acento = Qt.binding(function() { return shell.acento })
        if (item.texto !== undefined) item.texto = Qt.binding(function() { return shell.texto })
        if (item.suave !== undefined) item.suave = Qt.binding(function() { return shell.suave })
        if (item.tinte !== undefined) item.tinte = Qt.binding(function() { return shell.tinte })
        if (item.tinteOpa !== undefined) item.tinteOpa = Qt.binding(function() { return shell.tinteOpa })
        if (item.borde !== undefined) item.borde = Qt.binding(function() { return shell.borde })
        if (item.bordeSuave !== undefined) item.bordeSuave = Qt.binding(function() { return shell.bordeSuave })
        if (item.fondo !== undefined) item.fondo = Qt.binding(function() { return "file:///usr/local/share/salami/fondo-ui.png?" + shell.fondoVersion })
        // Las paginas que navegan al otro panel (centro de control <-> eventos)
        // reciben esta raiz para pedir una sustitucion explicita: un toque no
        // es un gesto y no debe cerrar el panel que el usuario esta mirando.
        if (item.shellRaiz !== undefined) item.shellRaiz = shell
    }
    // Diseno logico vertical de las paginas (432x964): si la salida queda en
    // horizontal se mantiene a escala uniforme y centrado, sin estirar nada.
    readonly property real disenoAncho: 432
    readonly property real disenoAlto: 964
    readonly property real u: height / 964.0
    // Altura del aviso de orientacion: reserva hueco para no tapar la UI.
    readonly property real altoAviso: (horizontal && !horizontalPermitido) ? Math.round(height * 0.14) : 0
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
        if (m === "wifi") return lRed
        if (m === "bluetooth") return lBluetooth
        if (m === "tema") return lTema
        if (m === "dev") return lDev
        return null
    }

    // Pagina a la que vuelve un panel al cerrarse con el gesto repetido. Nunca
    // es otro panel: los paneles no se apilan ni se encadenan.
    property string modoBase: "launcher"
    function esPanel(m) { return m === "eventos" || m === "panel" }

    // Cambio de pagina comun. La pagina se crea ANTES de fijar el modo: si se
    // crea ya visible su onVisibleChanged no dispara y la primera apertura se
    // queda a medias (la camara no corria salami-camara-prep tras reiniciar).
    // Devuelve true si la pagina se crea en esta llamada (primera apertura).
    function irA(m) {
        var l = cargador(m)
        if (!l) { m = "ajustes"; l = lAjustes }
        var frio = !l.active
        if (shell.modo === "camara" && m !== "camara")
            puente.cmd("/usr/local/bin/salami-cam-preview stop")
        if (!l.active) l.active = true
        shell.modo = m
        // El centro de control de swaync es una capa del compositor: se cierra SIEMPRE al cambiar
        // de pagina, venga el cambio de un gesto, de un toque o de un cliente externo (2026-12-10).
        puente.cmd("/usr/local/bin/salami-cerrar-swaync")
        return frio
    }

    // Cierra el panel abierto y vuelve a la pagina de debajo. Es el unico
    // camino de cierre de un gesto, asi que el resultado no depende de cual de
    // los dos paneles estaba abierto ni de cual llego.
    function cerrarPanel() {
        if (!esPanel(shell.modo)) return false
        var base = shell.modoBase
        if (base === "" || esPanel(base)) base = "launcher"
        return shell.irA(base)
    }

    // Camino de GESTO (socket: salami-panel, salami-eventos). Un gesto = una
    // opcion: con un panel abierto, el gesto siguiente lo CIERRA y vuelve a la
    // pagina de debajo; no abre el otro panel encima. Antes, dos gestos seguidos
    // dejaban contenidos mezclados.
    function mostrar(m) {
        // Regla del dueno (2026-12-10): cada pantalla tiene SU gesto y el gesto no alterna.
        // Repetir el gesto de una pantalla que ya esta abierta no hace nada; para cerrar estan
        // el boton Cerrar y el gesto de atras (RL). Antes alternaba y parecia que saltaba solo.
        if (shell.modo === m)
            return false
        if (esPanel(m) && shell.modo !== "" && !esPanel(shell.modo))
            shell.modoBase = shell.modo
        return shell.irA(m)
    }

    // Camino EXPLICITO (toque dentro de una pagina: el boton "Eventos" del
    // centro de control, el fondo de Notificaciones). Sustituye el panel
    // abierto; nunca lo apila y nunca lo cierra, para que el boton haga lo que
    // dice aunque el otro panel ya este abierto.
    function abrirPanel(m) {
        if (esPanel(m) && shell.modo !== "" && !esPanel(shell.modo))
            shell.modoBase = shell.modo
        return shell.irA(m)
    }

    // Precalienta las paginas sin efectos al cargar (la camara no se precarga).
    // Quita la latencia de la primera apertura del camino del usuario.
    function precargar() {
        var lista = ["panel", "eventos", "ajustes", "ventanas", "reloj", "bateria", "galeria", "wifi"]
        for (var i = 0; i < lista.length; i++) {
            var l = cargador(lista[i])
            if (l && !l.active) l.active = true
        }
    }
    Timer { interval: 2500; running: true; repeat: false; onTriggered: shell.precargar() }

    // Lienzo: en vertical ocupa la ventana; en horizontal conserva el tamano
    // de diseno y se escala uniforme (contain) para no romper la maquetacion.
    // 2026-12-10: la camara es la primera pagina adaptada al horizontal: su lienzo pasa a
    // ocupar toda la ventana. El resto sigue con el lienzo vertical escalado (contain).
    Item {
        id: lienzo
        // vertical: ocupa la ventana. horizontal: la camara pasa a ocupar la ventana entera;
        // el resto conserva el lienzo de diseno escalado (contain) hasta adaptar las otras paginas.
        readonly property bool completa: shell.horizontal
        width: completa ? parent.width : (shell.horizontal ? shell.disenoAncho : parent.width)
        height: completa ? parent.height : (shell.horizontal ? shell.disenoAlto : parent.height)
        // En horizontal se reserva la banda del aviso y se escala al hueco restante.
        scale: (shell.horizontal && !completa) ? Math.min(parent.width / shell.disenoAncho,
                                                          (parent.height - shell.altoAviso) / shell.disenoAlto) : 1.0
        x: completa ? 0 : (shell.horizontal ? Math.round((parent.width - shell.disenoAncho * scale) / 2) : 0)
        y: completa ? 0 : (shell.horizontal ? Math.round(shell.altoAviso + (parent.height - shell.altoAviso - shell.disenoAlto * scale) / 2) : 0)
    }

    Loader { id: lLauncher; source: "Launcher.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "launcher"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "launcher" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lPanel; source: "Panel.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "panel"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "panel" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lEventos; source: "Eventos.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "eventos"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "eventos" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lAjustes; source: "Ajustes.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "ajustes"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "ajustes" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lRed; source: "WiFi.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "wifi"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "wifi" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lBluetooth; source: "Bluetooth.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "bluetooth"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "bluetooth" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lTema; source: "Tema.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "tema"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "tema" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lDev; source: "Dev.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "dev"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "dev" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lVentanas; source: "Ventanas.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "ventanas"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "ventanas" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lReloj; source: "Reloj.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "reloj"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "reloj" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lBateria; source: "Bateria.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "bateria"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "bateria" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lGaleria; source: "Galeria.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "galeria"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "galeria" && shell.ventanaVisible }); shell.inyectar(item) } }
    Loader { id: lCamara; source: "Camara.qml"; active: false; parent: lienzo; anchors.fill: parent
        visible: shell.modo === "camara"
        onLoaded: { item.visible = Qt.binding(function() { return shell.modo === "camara" && shell.ventanaVisible }); shell.inyectar(item) } }

    // Aviso de orientacion: no bloquea los toques (la UI sigue usable a escala)
    // y vuelve sola a vertical si no es una prueba (marcador de "forzar").
    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: shell.altoAviso
        visible: shell.horizontal && !shell.horizontalPermitido
        color: shell.tinte
        z: 1000
        Text {
            anchors.centerIn: parent
            text: shell.t("Orientación vertical: la pantalla volverá a vertical", "Portrait only: the screen will rotate back")
            color: shell.texto
            font.pixelSize: Math.max(12, Math.round(shell.altoAviso * 0.34))
        }
    }
    Timer {
        interval: 1600
        running: shell.horizontal && !shell.horizontalPermitido
        repeat: false
        onTriggered: puente.cmd("/usr/local/bin/salami-rotar normal")
    }
    // OSD de texto: salami-avisar escribe /run/salami-aviso y la shell muestra un toast.
    property string avisoTitulo: ""
    property string avisoCuerpo: ""
    property string avisoSello: ""
    property bool avisoListo: false
    Timer {
        interval: 400; repeat: true; running: true
        onTriggered: {
            var a = puente.leer("/run/salami-aviso")
            if (!a) return
            var p = a.split("|")
            if (p.length < 3) return
            // Al arrancar la UI, adopta el aviso existente sin mostrarlo (evita toast viejo).
            if (!shell.avisoListo) { shell.avisoSello = p[2]; shell.avisoListo = true; return }
            if (p[2] !== shell.avisoSello) {
                shell.avisoSello = p[2]
                shell.avisoTitulo = p[0]
                shell.avisoCuerpo = p[1]
                toast.opacity = 1
                toastTimer.restart()
            }
        }
    }
    Timer { id: toastTimer; interval: 2600; onTriggered: toast.opacity = 0 }
    Rectangle {
        id: toast
        z: 2000
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 62 * shell.u }
        width: Math.min(parent.width - 44, Math.max(220, toastCol.width + 40))
        height: 58 * shell.u
        radius: 14 * shell.u
        color: shell.tinte
        border.color: shell.acento
        border.width: 1
        Column {
            id: toastCol
            anchors.centerIn: parent
            spacing: 2 * shell.u
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: shell.avisoTitulo; color: shell.acento; font.pixelSize: 10 * shell.u; font.letterSpacing: 1 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: shell.avisoCuerpo; color: shell.texto; font.pixelSize: 13 * shell.u }
        }
    }
}
