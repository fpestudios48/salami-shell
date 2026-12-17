// salami-ui: interfaz QtQuick residente (una sola instancia, cambio de pagina por socket).
// Puente root SIN shell: las ordenes de QML pasan por ordenes.h (allowlist cerrada
// y argv tipado) y QProcess recibe programa + argumentos ya separados. No hay
// ninguna llamada a /bin/sh -c ni interpolacion de datos en una cadena de shell.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <QGuiApplication>
#include <QQuickView>
#include <QQmlContext>
#include <QProcess>
#include <QFile>
#include <QFileInfo>
#include <QDir>
#include <QTimer>
#include <QLocalServer>
#include <QLocalSocket>
#include <QDebug>
#include <QElapsedTimer>
#include <QQuickItem>
#include <QVariant>
#include <QVariantList>
#include <QJSValue>
#include <QSysInfo>
#include <QRegularExpression>
#include <csignal>
#include <cstring>
#include <memory>
#include <unistd.h>
#include <fcntl.h>
#include <sys/file.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <ifaddrs.h>
#include <arpa/inet.h>
#include <netinet/in.h>

#include "ordenes.h"

static QQuickView *g_view = nullptr;
static QString g_modo;
static QLocalServer *g_server = nullptr;
static void pararCamara();
static bool cargarModo(QQuickView &view, const QString &modo);

// Topes del contrato (docs/BRIDGE.md): lectura de fichero 256 KiB, mensaje del
// socket 4 KiB, modo maximo 32 bytes y solo los modos de Salami::modosPagina().
static constexpr qint64 kMaxLeer = 256 * 1024;
static constexpr int kMaxMensaje = 4096;
static constexpr int kMaxModo = 32;

// Instrumentacion de medida (solo si existe /run/salami/ui-medir): anota en
// /run/salami/ui-medir.log los milisegundos que tarda cada cambio de pagina.
// Lo usa salami-medir para separar latencia de la UI de la del cliente. La
// etiqueta se filtra a [a-z0-9 ] para que un modo raro no pueda inyectar lineas.
static void medirEvento(const QString &etiquetaIn, qint64 ms) {
    if (!QFile::exists(QStringLiteral("/run/salami/ui-medir"))) return;
    QString etiqueta;
    for (const QChar c : etiquetaIn) {
        const ushort u = c.unicode();
        if ((u >= 'a' && u <= 'z') || (u >= '0' && u <= '9') || u == ' ') etiqueta += c;
    }
    etiqueta = etiqueta.left(48);
    QFile f(QStringLiteral("/run/salami/ui-medir.log"));
    if (!f.open(QIODevice::WriteOnly | QIODevice::Append)) return;
    f.write(QByteArray::number(ms) + ' ' + etiqueta.toUtf8() + '\n');
}

// Socket del daemon en XDG_RUNTIME_DIR (no en /tmp): directorio privado del usuario.
static QString socketPath() {
    QString dir = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (dir.isEmpty()) dir = QStringLiteral("/run/user/1000");
    return dir + QStringLiteral("/salami-ui");
}

// Anexa datos a un fichero de /run sin dejar el descriptor abierto.
static void anexarSalida(const QString &ruta, const QByteArray &datos) {
    if (datos.isEmpty()) return;
    QFile f(ruta);
    if (f.open(QIODevice::WriteOnly | QIODevice::Append)) f.write(datos);
}

// Resuelve el programa de una orden: ruta absoluta de la allowlist (salami-* o
// binarios fijos) o alias permitido; nunca un nombre que venga de QML.
static QString resolverPrograma(const QString &programa) {
    if (programa.startsWith(QLatin1String("/usr/local/bin/")) ||
        programa.startsWith(QLatin1String("/usr/bin/"))) {
        const QFileInfo fi(programa);
        if (fi.isFile() && fi.isExecutable()) return programa;
    }
    if (programa == QLatin1String("/usr/bin/swaymsg")) {
        const QString alt = QStringLiteral("/usr/local/bin/swaymsg");
        if (QFileInfo(alt).isFile() && QFileInfo(alt).isExecutable()) return alt;
    }
    if (programa == QLatin1String("/usr/bin/gtk-launch")) {
        const QString alt = QStringLiteral("/usr/local/bin/gtk-launch");
        if (QFileInfo(alt).isFile() && QFileInfo(alt).isExecutable()) return alt;
    }
    return QString();
}

// Valida la orden y prepara el programa. Deja qWarning con el id (nunca con
// argv ni datos de usuario) si se rechaza; devuelve vacio si no se puede lanzar.
static QString prepararOrden(const QString &id, const QVariantList &args, Salami::Orden *orden) {
    *orden = Salami::construirOrden(id, args);
    if (!orden->ok) {
        qWarning() << "orden rechazada:" << id << orden->error;
        return QString();
    }
    if (id == QLatin1String("video-grabar")) {
        QFile::remove(QStringLiteral("/run/salami/video.estado"));
        QFile::remove(QStringLiteral("/run/salami/video.cancelar"));
    }
    const QString prog = resolverPrograma(orden->programa);
    if (prog.isEmpty()) {
        qWarning() << "orden no disponible en este sistema:" << id;
        return QString();
    }
    return prog;
}

// Fichero regular propiedad de la misma uid (root en la sesion), sin enlace
// simbolico: se usa para marcas y para la vista previa que pinta la UI.
static bool ficheroPropioRegular(const QString &ruta) {
    const QFileInfo fi(ruta);
    if (fi.isSymLink() || !fi.exists() || !fi.isFile()) return false;
    return fi.ownerId() == static_cast<uint>(::getuid());
}

class Puente : public QObject {
    Q_OBJECT
public:
    explicit Puente(QObject *parent = nullptr) : QObject(parent) {}

    // Lanza una orden detached (argv tipado). Devuelve false si el id/argumentos
    // no pasan la allowlist o el binario no existe. No hay ningun shell.
    Q_INVOKABLE bool orden(const QString &id, const QVariantList &args) {
        Salami::Orden o;
        const QString prog = prepararOrden(id, args, &o);
        if (prog.isEmpty()) return false;
        // awb-calibrar y video-grabar escriben en /run y no deben ensuciar la
        // salida heredada del daemon: se lanzan con stdio a /dev/null.
        if (o.descartarSalida || id == QLatin1String("video-grabar")) {
            auto *p = new QProcess(this);
            p->setStandardInputFile(QProcess::nullDevice());
            p->setStandardOutputFile(QProcess::nullDevice());
            p->setStandardErrorFile(QProcess::nullDevice());
            QObject::connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
                             p, &QObject::deleteLater);
            QObject::connect(p, &QProcess::errorOccurred, p, [p](QProcess::ProcessError e) {
                if (e == QProcess::FailedToStart) p->deleteLater();
            });
            p->start(prog, o.argv);
            return true;
        }
        return QProcess::startDetached(prog, o.argv);
    }

    // Tope duro de la variante sincrona: 750 ms. Las consultas periodicas usan
    // ordenAsync(); esto queda para one-shots triviales. Al agotarse, el
    // QProcess mata el hijo al destruirse.
    Q_INVOKABLE QString ordenSync(const QString &id, const QVariantList &args) {
        Salami::Orden o;
        const QString prog = prepararOrden(id, args, &o);
        if (prog.isEmpty()) return QString();
        QProcess p;
        p.start(prog, o.argv);
        if (!p.waitForStarted(500)) {
            qWarning() << "no arranca la orden" << id;
            return QString();
        }
        if (!p.waitForFinished(750)) {
            qWarning() << "tiempo agotado en la orden" << id;
            p.kill();
            p.waitForFinished(100);
            return QString();
        }
        return QString::fromUtf8(p.readAllStandardOutput()).trimmed();
    }

    // Variante asincrona: lanza la orden en segundo plano y entrega la salida
    // recortada al callback QML; el hilo de la GUI no espera. Un helper colgado
    // se mata a los 5 s para no acumular procesos.
    Q_INVOKABLE void ordenAsync(const QString &id, const QVariantList &args, const QJSValue &devolver) {
        Salami::Orden o;
        const QString prog = prepararOrden(id, args, &o);
        if (prog.isEmpty()) {
            if (devolver.isCallable()) devolver.call(QJSValueList{QString()});
            return;
        }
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
        p->start(prog, o.argv);
    }

    // Solo rutas de la allowlist de ordenes.h; tope 256 KiB y sin siguir enlaces
    // simbolicos (se devuelve vacio si se excede o la ruta no esta permitida).
    Q_INVOKABLE QString leer(const QString &ruta) {
        if (!Salami::rutaLeerPermitida(ruta)) return QString();
        const QFileInfo fi(ruta);
        if (fi.isSymLink() || fi.size() > kMaxLeer) return QString();
        QFile f(ruta);
        if (!f.open(QIODevice::ReadOnly)) return QString();
        const QByteArray datos = f.read(kMaxLeer + 1);
        if (datos.size() > kMaxLeer) return QString();
        return QString::fromUtf8(datos).trimmed();
    }

    Q_INVOKABLE void abrir(const QString &modo) {
        if (!Salami::modoValido(modo)) return;
        QProcess::startDetached(QStringLiteral("/usr/local/bin/salami-ui"), {modo});
    }

    // Cambio de pagina dentro del mismo proceso (sin lanzar cliente).
    Q_INVOKABLE void mostrar(const QString &modo) {
        if (!Salami::modoValido(modo) || !g_view) return;
        cargarModo(*g_view, modo);
    }

    Q_INVOKABLE bool existe(const QString &ruta) {
        if (!Salami::rutaExistePermitida(ruta)) return false;
        const QFileInfo fi(ruta);
        return fi.exists();
    }

    // F29: la clave WiFi no pasa por /bin/sh. QProcess arranca salami-wifi sin
    // interprete de por medio, le entrega la clave por stdin y deja en
    // /run/salami/red-res el mismo stdout que esperaba el contrato anterior.
    // La red abierta usa connect-open y no lleva clave.
    Q_INVOKABLE void wifiConectar(const QString &ssid, const QString &clave) {
        const QString salida = QStringLiteral("/run/salami/red-res");
        // Crear el fichero vacio desde el principio, como hacia el shell con '>'.
        QFile resumen(salida);
        if (resumen.open(QIODevice::WriteOnly | QIODevice::Truncate)) resumen.close();
        auto *p = new QProcess(this);
        // stderr (prompt de la clave) no es resultado: va a un log de /run
        // (root, sin nombres fijos en /tmp).
        p->setStandardErrorFile(QStringLiteral("/run/salami/wifi-ui.log"), QIODevice::Truncate);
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

    // Idioma de la interfaz (es|en), fichero /home/salami/.config/salami/idioma.
    Q_INVOKABLE QString idioma() {
        QFile f(QStringLiteral("/home/salami/.config/salami/idioma"));
        if (f.open(QIODevice::ReadOnly)) {
            const QString v = QString::fromUtf8(f.read(64)).trimmed();
            if (v == QLatin1String("en")) return QStringLiteral("en");
        }
        return QStringLiteral("es");
    }

    Q_INVOKABLE QString kernel() const { return QSysInfo::kernelVersion(); }

    Q_INVOKABLE QString uptime() {
        QFile f(QStringLiteral("/proc/uptime"));
        if (!f.open(QIODevice::ReadOnly)) return QString();
        QByteArray seg = f.read(64).trimmed();
        const int sp = seg.indexOf(' ');
        if (sp > 0) seg = seg.left(sp);
        const int dot = seg.indexOf('.');
        if (dot > 0) seg = seg.left(dot);
        return QString::fromLatin1(seg);
    }

    // Direcciones IPv4 de usb0 o wlan0 (lo mismo que devolvia `ip -4 -o addr`
    // pero sin lanzar ip/awk ni un shell). Entradas permitidas: usb0 y wlan0.
    Q_INVOKABLE QString ip4(const QString &iface) {
        if (iface != QLatin1String("usb0") && iface != QLatin1String("wlan0")) return QString();
        const QByteArray nombre = iface.toLatin1();
        QStringList salida;
        struct ifaddrs *ifs = nullptr;
        if (::getifaddrs(&ifs) != 0) return QString();
        for (struct ifaddrs *i = ifs; i; i = i->ifa_next) {
            if (!i->ifa_name || qstrcmp(i->ifa_name, nombre.constData()) != 0) continue;
            if (!i->ifa_addr || i->ifa_addr->sa_family != AF_INET) continue;
            auto *sa = reinterpret_cast<struct sockaddr_in *>(i->ifa_addr);
            char buf[INET_ADDRSTRLEN] = {0};
            if (!::inet_ntop(AF_INET, &sa->sin_addr, buf, sizeof buf)) continue;
            int prefijo = 0;
            if (i->ifa_netmask) {
                auto *nm = reinterpret_cast<struct sockaddr_in *>(i->ifa_netmask);
                quint32 m = ntohl(nm->sin_addr.s_addr);
                while (m) { prefijo += (m & 1u); m >>= 1; }
            }
            salida << QStringLiteral("%1/%2").arg(QString::fromLatin1(buf)).arg(prefijo);
        }
        ::freeifaddrs(ifs);
        return salida.join(QLatin1Char('\n'));
    }

    // "definida"/"sin definir" segun el estado que mantiene salamid para el
    // usuario salami en /run/salami/clave-estado (ya no lee /etc/shadow).
    Q_INVOKABLE QString claveEstado() {
        QFile f(QStringLiteral("/run/salami/clave-estado"));
        if (f.open(QIODevice::ReadOnly)) {
            const QByteArray v = f.read(64).trimmed();
            if (v == "definida") return QStringLiteral("definida");
        }
        return QStringLiteral("sin definir");
    }

    // Lee los limites del grabador solo si la version instalada soporta "info"
    // (un salami-video viejo arrancaria una captura al no entender el argumento).
    Q_INVOKABLE QString videoInfo() {
        QFile f(QStringLiteral("/usr/local/bin/salami-video"));
        if (!f.open(QIODevice::ReadOnly)) return QString();
        const QByteArray datos = f.read(kMaxLeer);
        if (!datos.contains("salami-video info")) return QString();
        return ordenSync(QStringLiteral("video-info"), {});
    }

    Q_INVOKABLE void cancelarVideo() {
        const int fd = ::open("/run/salami/video.cancelar",
                              O_WRONLY | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600);
        if (fd >= 0) ::close(fd);
    }

    Q_INVOKABLE void borrarRedRes() { QFile::remove(QStringLiteral("/run/salami/red-res")); }

    Q_INVOKABLE QString mtimeRedes() {
        const QFileInfo fi(QStringLiteral("/run/salami/redes"));
        if (!fi.exists()) return QString();
        return QString::number(fi.lastModified().toSecsSinceEpoch());
    }

    // Vista previa: /tmp/salami-preview.jpg lo escribe la herramienta externa
    // raw10preview (salami-camera-cphy). La UI solo lo acepta si es un fichero
    // regular propio (no un enlace que apunte a otro sitio).
    Q_INVOKABLE QString previewRuta() const {
        return QStringLiteral("/tmp/salami-preview.jpg");
    }

    Q_INVOKABLE bool previewLista() {
        return ficheroPropioRegular(QStringLiteral("/tmp/salami-preview.jpg"));
    }

    Q_INVOKABLE QString previewTamano() {
        const QString ruta = QStringLiteral("/tmp/salami-preview.jpg");
        if (!ficheroPropioRegular(ruta)) return QString();
        return QString::number(QFileInfo(ruta).size());
    }

    // Hooks de prueba (autoshot/autovideo) en /run, root; consume la marca.
    Q_INVOKABLE bool consumirMarca(const QString &nombre) {
        if (nombre != QLatin1String("autoshot") && nombre != QLatin1String("autovideo"))
            return false;
        const QString ruta = QStringLiteral("/run/salami/camara-") + nombre;
        if (!ficheroPropioRegular(ruta)) return false;
        return QFile::remove(ruta);
    }

    Q_INVOKABLE void salir() { if (g_modo == QLatin1String("camara")) pararCamara(); if (g_view) g_view->hide(); }
};

void pararCamara() {
    QProcess::startDetached(QStringLiteral("/usr/local/bin/salami-cam-preview"), {QStringLiteral("stop")});
}

static void lanzarSwaymsg(const QStringList &args) {
    const QString prog = resolverPrograma(QStringLiteral("/usr/bin/swaymsg"));
    if (prog.isEmpty()) return;
    QProcess::startDetached(prog, args);
}

static void rondaFrente() {
    lanzarSwaymsg({QStringLiteral("-q"), QStringLiteral("[app_id=\"salami-ui-bin\"] fullscreen enable")});
    lanzarSwaymsg({QStringLiteral("-q"), QStringLiteral("[app_id=\"salami-ui-bin\"] focus")});
    lanzarSwaymsg({QStringLiteral("-q"), QStringLiteral("[title=\"salami-ui-bin\"] fullscreen enable")});
    lanzarSwaymsg({QStringLiteral("-q"), QStringLiteral("[title=\"salami-ui-bin\"] focus")});
}

// Sway: una ventana normal no tapa una app en pantalla completa. Al mostrar la
// shell hay que ponerla tambien en fullscreen y enfocarla, o los toques llegan a
// la app de debajo. Antes se hacia con /bin/sh -c y un bucle con sleep; ahora
// son dos rondas de swaymsg con argv fijo (sin datos de QML) y QTimer.
static void traerAlFrente() {
    QTimer::singleShot(120, []() { rondaFrente(); });
    QTimer::singleShot(240, []() { rondaFrente(); });
}

// Cambio de pagina dentro de la ventana unica: la primera vez carga Shell.qml
// (una sola escena con un Loader por pagina) y despues solo activa el Loader.
// Las paginas se crean una vez y quedan residentes; la camara se para al salir.
static bool cargarModo(QQuickView &view, const QString &modoIn) {
    const QString modo = Salami::modoValido(modoIn) ? modoIn : QStringLiteral("ajustes");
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
    QFile f(QStringLiteral("/run/salami/ui.pid"));
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate)) f.write(QByteArray::number(getpid()));
}

static void borrar_pid() {
    QFile f(QStringLiteral("/run/salami/ui.pid"));
    if (!f.open(QIODevice::ReadOnly)) return;
    if (f.readAll().trimmed().toInt() == getpid()) { f.close(); QFile::remove(QStringLiteral("/run/salami/ui.pid")); }
}

// Los hijos de la shell (ordenes, scripts) heredan su entorno. El daemon no
// recibe SWAYSOCK y swaymsg no siempre lo autodetecta, asi que se fija aqui.
static void asegurarSway() {
    if (!qEnvironmentVariableIsEmpty("SWAYSOCK")) return;
    const QDir d(QStringLiteral("/run/user/1000"));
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
    if (dir.isEmpty()) dir = QStringLiteral("/run/user/1000");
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
    if (!Salami::modoValido(modo)) modo = QStringLiteral("ajustes");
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
    // El socket solo es accesible para la misma uid (root en esta sesion).
    server.setSocketOptions(QLocalServer::UserAccessOption);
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

    // Contrato del socket (docs/BRIDGE.md): SO_PEERCRED debe ser la misma uid;
    // lectura no bloqueante; un mensaje como maximo de 4 KiB; modo max 32 bytes
    // y en la allowlist. Cualquier otro cliente se cierra sin procesar nada.
    QObject::connect(&server, &QLocalServer::newConnection, [&]() {
        while (QLocalSocket *s = server.nextPendingConnection()) {
            struct ucred cred;
            socklen_t credLen = sizeof cred;
            const bool peerOk =
                ::getsockopt(s->socketDescriptor(), SOL_SOCKET, SO_PEERCRED, &cred, &credLen) == 0 &&
                cred.uid == ::getuid();
            if (!peerOk) {
                s->disconnectFromServer();
                s->deleteLater();
                continue;
            }
            auto buf = std::make_shared<QByteArray>();
            auto procesado = std::make_shared<bool>(false);
            QObject::connect(s, &QLocalSocket::readyRead, s, [s, buf, procesado, &view]() {
                if (*procesado) return;
                *procesado = true;
                buf->append(s->readAll());
                if (buf->size() > kMaxMensaje) {
                    s->disconnectFromServer();
                    s->deleteLater();
                    return;
                }
                const QString m = QString::fromUtf8(*buf).trimmed();
                if (!m.isEmpty() && m.size() <= kMaxModo && Salami::modoValido(m))
                    cargarModo(view, m);
                s->disconnectFromServer();
                s->deleteLater();
            });
            // Un cliente que conecta y no manda nada no deja el socket vivo.
            QTimer::singleShot(1000, s, [s]() {
                if (s->state() != QLocalSocket::UnconnectedState) {
                    s->disconnectFromServer();
                    s->deleteLater();
                }
            });
        }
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
