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
#include <fcntl.h>
#include <sys/file.h>
#include <QJSValue>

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

// Anexa datos a un fichero de /run sin dejar el descriptor abierto.
static void anexarSalida(const QString &ruta, const QByteArray &datos) {
    if (datos.isEmpty()) return;
    QFile f(ruta);
    if (f.open(QIODevice::WriteOnly | QIODevice::Append)) f.write(datos);
}

class Puente : public QObject {
    Q_OBJECT
public:
    explicit Puente(QObject *parent = nullptr) : QObject(parent) {}
    Q_INVOKABLE void cmd(const QString &c) {
        QProcess::startDetached(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), c});
    }
    // Tope duro de la variante sincrona: 750 ms (antes 4 s, F12). Las consultas
    // periodicas usan ejecutarAsync(); esto queda para one-shots triviales. Al
    // agotarse, el QProcess mata el hijo al destruirse.
    Q_INVOKABLE QString ejecutar(const QString &c) {
        QProcess p;
        p.start(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), c});
        if (!p.waitForFinished(750)) {
            qWarning() << "ejecutar: tiempo agotado" << c;
            return QString();
        }
        return QString::fromUtf8(p.readAllStandardOutput()).trimmed();
    }
    // F12: variante asincrona. Lanza el comando en segundo plano y entrega la
    // salida recortada al callback QML; el hilo de la GUI no espera. Un helper
    // colgado se mata a los 5 s para no acumular procesos (F13).
    Q_INVOKABLE void ejecutarAsync(const QString &c, const QJSValue &devolver) {
        auto *p = new QProcess(this);
        QObject::connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), p,
                         [p, devolver](int, QProcess::ExitStatus) {
            const QString salida = QString::fromUtf8(p->readAllStandardOutput()).trimmed();
            p->deleteLater();
            if (devolver.isCallable()) devolver.call(QJSValueList{salida});
        });
        QObject::connect(p, &QProcess::errorOccurred, p, [p, devolver](QProcess::ProcessError e) {
            if (e != QProcess::FailedToStart) return;
            p->deleteLater();
            if (devolver.isCallable()) devolver.call(QJSValueList{QString()});
        });
        QTimer::singleShot(5000, p, [p]() {
            if (p->state() != QProcess::NotRunning) p->kill();
        });
        p->start(QStringLiteral("/bin/sh"), {QStringLiteral("-c"), c});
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
    // F29: la clave WiFi no pasa por /bin/sh. QProcess arranca salami-wifi sin
    // interprete de por medio, le entrega la clave por stdin y deja en
    // /run/salami-red-res el mismo stdout que esperaba el contrato anterior.
    // La red abierta usa connect-open y no lleva clave.
    Q_INVOKABLE void wifiConectar(const QString &ssid, const QString &clave) {
        const QString salida = QStringLiteral("/run/salami-red-res");
        // Crear el fichero vacio desde el principio, como hacia el shell con '>'.
        QFile resumen(salida);
        if (resumen.open(QIODevice::WriteOnly | QIODevice::Truncate)) resumen.close();
        auto *p = new QProcess(this);
        // stderr (prompt de la clave) no es resultado: va a un log para depurar.
        p->setStandardErrorFile(QStringLiteral("/tmp/salami-wifi-ui.log"), QIODevice::Truncate);
        QObject::connect(p, &QProcess::readyReadStandardOutput, p, [p, salida]() {
            anexarSalida(salida, p->readAllStandardOutput());
        });
        QObject::connect(p, &QProcess::started, p, [p, clave]() {
            // Solo la red con clave lee stdin; connect-open no espera nada.
            if (!clave.isEmpty()) {
                p->write(clave.toUtf8());
                p->write("\n");
            }
            p->closeWriteChannel();
        });
        QObject::connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), p,
                         [p, salida](int, QProcess::ExitStatus) {
            anexarSalida(salida, p->readAllStandardOutput());
            p->deleteLater();
        });
        QObject::connect(p, &QProcess::errorOccurred, p, [p, salida](QProcess::ProcessError e) {
            if (e != QProcess::FailedToStart) return;
            anexarSalida(salida, QByteArrayLiteral("error-arranque\n"));
            p->deleteLater();
        });
        // La conexion puede tardar ~25 s; un tope de 60 s evita procesos huerfanos.
        QTimer::singleShot(60000, p, [p]() {
            if (p->state() != QProcess::NotRunning) p->kill();
        });
        if (clave.isEmpty())
            p->start(QStringLiteral("/usr/local/bin/salami-wifi"),
                     {QStringLiteral("connect-open"), ssid});
        else
            p->start(QStringLiteral("/usr/local/bin/salami-wifi"),
                     {QStringLiteral("connect"), ssid});
    }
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

// F14: un unico arranque. El lock se toma antes de removeServer() y se mantiene
// mientras vive el daemon; si otra invocacion pierde el flock, espera al socket
// del ganador en vez de borrarlo y abrir una ventana huerfana.
// Devuelve 1 = lock tomado, 0 = lo tiene otro proceso, -1 = no se pudo crear.
static int g_lockFd = -1;
static int tomarLockArranque() {
    QString dir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (dir.isEmpty()) dir = QStringLiteral("/run/user/0");
    const QByteArray ruta = QFile::encodeName(dir + QStringLiteral("/salami-ui.lock"));
    g_lockFd = ::open(ruta.constData(), O_RDWR | O_CREAT | O_CLOEXEC, 0600);
    if (g_lockFd < 0) return -1;
    if (::flock(g_lockFd, LOCK_EX | LOCK_NB) != 0) {
        ::close(g_lockFd);
        g_lockFd = -1;
        return 0;
    }
    if (::ftruncate(g_lockFd, 0) == 0) {
        const QByteArray pid = QByteArray::number(static_cast<qint64>(::getpid())) + '\n';
        if (::write(g_lockFd, pid.constData(), static_cast<size_t>(pid.size())) < 0)
            qWarning() << "no puedo escribir el pid en el lock de arranque";
    }
    return 1;
}

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QGuiApplication::setQuitOnLastWindowClosed(false);
    asegurarSway();
    QString modo = argc > 1 ? QString::fromLocal8Bit(argv[1]) : QStringLiteral("ajustes");
    const QString sock = socketPath();

    QLocalSocket probe;
    probe.connectToServer(sock);
    if (probe.waitForConnected(250)) {
        probe.write(modo.toUtf8());
        probe.flush();
        probe.waitForBytesWritten(250);
        return 0;
    }

    const int lock = tomarLockArranque();
    if (lock == 0) {
        // El ganador del arranque todavia no escucha: esperar su socket y
        // mandarle el modo. Sin lock no se llama a removeServer().
        QLocalSocket espera;
        espera.connectToServer(sock);
        if (espera.waitForConnected(5000)) {
            espera.write(modo.toUtf8());
            espera.flush();
            espera.waitForBytesWritten(250);
            return 0;
        }
        qWarning() << "otra instancia esta arrancando y no responde; no abro otra ventana";
        return 1;
    }
    if (lock < 0)
        qWarning() << "sin lock de arranque en XDG_RUNTIME_DIR; sigo sin proteccion de arranque";

    QLocalServer::removeServer(sock);
    QLocalServer server;
    if (!server.listen(sock)) {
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
