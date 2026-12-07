// salami-ui: interfaz QtQuick residente (una sola instancia, cambio de pagina por socket).
#include <QGuiApplication>
#include <QQuickView>
#include <QQmlContext>
#include <QProcess>
#include <QFile>
#include <QDir>
#include <QTimer>
#include <QLocalServer>
#include <QLocalSocket>
#include <QDebug>
#include <QElapsedTimer>
#include <QQuickItem>
#include <QVariant>
#include <csignal>
#include <unistd.h>

static QQuickView *g_view = nullptr;
static QString g_modo;
static QLocalServer *g_server = nullptr;
static void pararCamara();
static bool cargarModo(QQuickView &view, const QString &modo);

// Instrumentacion de medida (solo si existe /run/salami-ui-medir): anota en
// /run/salami-ui-medir.log los milisegundos que tarda cada cambio de pagina.
// Lo usa salami-medir para separar latencia de la UI de la del cliente.
static void medirEvento(const QString &etiqueta, qint64 ms) {
    if (!QFile::exists(QStringLiteral("/run/salami-ui-medir"))) return;
    QFile f(QStringLiteral("/run/salami-ui-medir.log"));
    if (!f.open(QIODevice::WriteOnly | QIODevice::Append)) return;
    f.write(QByteArray::number(ms) + ' ' + etiqueta.toUtf8() + '\n');
}

// Socket del daemon en XDG_RUNTIME_DIR (no en /tmp): directorio privado del usuario.
static QString socketPath() {
    QString dir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (dir.isEmpty()) dir = QStringLiteral("/run/user/0");
    return dir + QStringLiteral("/salami-ui");
}

class Puente : public QObject {
    Q_OBJECT
public:
    explicit Puente(QObject *parent = nullptr) : QObject(parent) {}
    Q_INVOKABLE void cmd(const QString &c) {
        QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), c});
    }
    Q_INVOKABLE QString ejecutar(const QString &c) {
        QProcess p;
        p.start(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), c});
        if (!p.waitForFinished(4000)) return QString();
        return QString::fromUtf8(p.readAllStandardOutput()).trimmed();
    }
    Q_INVOKABLE QString leer(const QString &ruta) {
        QFile f(ruta);
        if (!f.open(QIODevice::ReadOnly)) return QString();
        return QString::fromUtf8(f.readAll()).trimmed();
    }
    Q_INVOKABLE void abrir(const QString &modo) {
        QProcess::startDetached(QStringLiteral("/usr/local/bin/salami-ui"), {modo});
    }
    // Cambio de pagina dentro del mismo proceso (sin lanzar cliente).
    Q_INVOKABLE void mostrar(const QString &modo) { if (g_view) cargarModo(*g_view, modo); }
    Q_INVOKABLE bool existe(const QString &ruta) { return QFile::exists(ruta); }
    // Idioma de la interfaz (es|en), fichero /root/.config/salami/idioma.
    Q_INVOKABLE QString idioma() {
        QFile f(QStringLiteral("/root/.config/salami/idioma"));
        if (f.open(QIODevice::ReadOnly)) {
            const QString v = QString::fromUtf8(f.readAll()).trimmed();
            if (v == QLatin1String("en")) return QStringLiteral("en");
        }
        return QStringLiteral("es");
    }
    Q_INVOKABLE void salir() { if (g_modo == QLatin1String("camara")) pararCamara(); if (g_view) g_view->hide(); }
};

void pararCamara() {
    QProcess::startDetached(QStringLiteral("/usr/local/bin/salami-cam-preview"), {QStringLiteral("stop")});
}

// Sway: una ventana normal no tapa una app en pantalla completa. Al mostrar la
// shell hay que ponerla tambien en fullscreen y enfocarla, o los toques llegan a
// la app de debajo (sintoma: el conmutador y sus botones no responden dentro de
// una app). Se hace con un pequeno retardo para que la ventana ya este mapeada.
static void traerAlFrente() {
    // El daemon no hereda SWAYSOCK (solo WAYLAND_DISPLAY/XDG_RUNTIME_DIR), asi que
    // se localiza el socket a mano; swaymsg no lo autodetecta en este entorno.
    const QString cmd = QStringLiteral(
        "S=$(ls /run/user/0/sway-ipc.* 2>/dev/null | head -1); "
        "[ -n \"$S\" ] && export SWAYSOCK=\"$S\"; "
        "for i in 1 2; do "
        "  sleep 0.12; "
        "  swaymsg -q '[app_id=\"salami-ui-bin\"] fullscreen enable' 2>/dev/null; "
        "  swaymsg -q '[app_id=\"salami-ui-bin\"] focus' 2>/dev/null; "
        "  swaymsg -q '[title=\"salami-ui-bin\"] fullscreen enable' 2>/dev/null; "
        "  swaymsg -q '[title=\"salami-ui-bin\"] focus' 2>/dev/null; "
        "done");
    QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), cmd});
}

// Cambio de pagina dentro de la ventana unica: la primera vez carga Shell.qml
// (una sola escena con un Loader por pagina) y despues solo activa el Loader.
// Las paginas se crean una vez y quedan residentes; la camara se para al salir.
static bool cargarModo(QQuickView &view, const QString &modo) {
    if (g_modo == QLatin1String("camara") && modo != QLatin1String("camara")) pararCamara();
    QElapsedTimer reloj;
    reloj.start();
    bool frio = true;
    QQuickItem *raiz = view.rootObject();
    if (!raiz) {
        view.setSource(QUrl::fromLocalFile(QStringLiteral("/usr/local/share/salami/ui/Shell.qml")));
        if (view.status() != QQuickView::Ready) {
            for (const QQmlError &err : view.errors()) qWarning().noquote() << err.toString();
            return false;
        }
        raiz = view.rootObject();
    }
    if (raiz) {
        QVariant ret;
        if (QMetaObject::invokeMethod(raiz, "mostrar", Qt::DirectConnection,
                                      Q_RETURN_ARG(QVariant, ret), Q_ARG(QVariant, modo)))
            frio = ret.toBool();
        else
            qWarning() << "Shell.qml no expone mostrar()";
    }
    g_modo = modo;
    if (!view.isVisible()) view.showFullScreen();
    traerAlFrente();
    medirEvento(modo + (frio ? QStringLiteral(" frio") : QStringLiteral(" caliente")), reloj.elapsed());
    return true;
}

static void escribir_pid() {
    QFile f(QStringLiteral("/run/salami-ui.pid"));
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate)) f.write(QByteArray::number(getpid()));
}

static void borrar_pid() {
    QFile f(QStringLiteral("/run/salami-ui.pid"));
    if (!f.open(QIODevice::ReadOnly)) return;
    if (f.readAll().trimmed().toInt() == getpid()) { f.close(); QFile::remove(QStringLiteral("/run/salami-ui.pid")); }
}

// Los hijos de la shell (puente.cmd, scripts, swaymsg desde QML) heredan su
// entorno. El daemon no recibe SWAYSOCK y swaymsg no siempre lo autodetecta,
// asi que se fija aqui: sin esto, los botones que llaman a swaymsg (enfocar,
// cerrar, cerrar todas) fallan dentro de una app.
static void asegurarSway() {
    if (!qEnvironmentVariableIsEmpty("SWAYSOCK")) return;
    const QDir d(QStringLiteral("/run/user/0"));
    // Los sockets UNIX no son "Files" para QDir: hay que pedir System/AllEntries.
    const QStringList l = d.entryList({QStringLiteral("sway-ipc.*")},
                                      QDir::AllEntries | QDir::System);
    if (!l.isEmpty()) qputenv("SWAYSOCK", d.filePath(l.first()).toUtf8());
}

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QGuiApplication::setQuitOnLastWindowClosed(false);
    asegurarSway();
    QString modo = argc > 1 ? QString::fromLocal8Bit(argv[1]) : QStringLiteral("ajustes");

    QLocalSocket probe;
    probe.connectToServer(socketPath());
    if (probe.waitForConnected(250)) {
        probe.write(modo.toUtf8());
        probe.flush();
        probe.waitForBytesWritten(250);
        return 0;
    }

    QLocalServer::removeServer(socketPath());
    QLocalServer server;
    if (!server.listen(socketPath())) {
        qWarning() << "no puedo escuchar" << server.errorString();
        return 1;
    }
    g_server = &server;
    escribir_pid();

    QQuickView view;
    g_view = &view;
    Puente puente;
    view.rootContext()->setContextProperty(QStringLiteral("puente"), &puente);
    view.setResizeMode(QQuickView::SizeRootObjectToView);
    view.setColor(QColor(QStringLiteral("#0a1220")));
    if (!cargarModo(view, modo)) return 1;

    QObject::connect(&server, &QLocalServer::newConnection, [&]() {
        QLocalSocket *s = server.nextPendingConnection();
        if (!s) return;
        s->waitForReadyRead(250);
        const QString m = QString::fromUtf8(s->readAll()).trimmed();
        if (!m.isEmpty()) cargarModo(view, m);
        s->disconnectFromServer();
        s->deleteLater();
    });

    QObject::connect(&app, &QCoreApplication::aboutToQuit, [&]() {
        pararCamara();
        borrar_pid();
        server.close();
        QLocalServer::removeServer(socketPath());
    });
    return app.exec();
}

#include "main.moc"
