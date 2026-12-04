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
#include <csignal>
#include <unistd.h>

static QQuickView *g_view = nullptr;
static QString g_modo;
static QLocalServer *g_server = nullptr;
static void pararCamara();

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
    Q_INVOKABLE bool existe(const QString &ruta) { return QFile::exists(ruta); }
    Q_INVOKABLE void salir() { if (g_modo == QLatin1String("camara")) pararCamara(); if (g_view) g_view->hide(); }
};

static QString archivoDeModo(const QString &modo) {
    if (modo == QLatin1String("launcher")) return QStringLiteral("Launcher.qml");
    if (modo == QLatin1String("camara")) return QStringLiteral("Camara.qml");
    if (modo == QLatin1String("reloj")) return QStringLiteral("Reloj.qml");
    if (modo == QLatin1String("bateria")) return QStringLiteral("Bateria.qml");
    if (modo == QLatin1String("panel")) return QStringLiteral("Panel.qml");
    if (modo == QLatin1String("eventos")) return QStringLiteral("Eventos.qml");
    if (modo == QLatin1String("ventanas")) return QStringLiteral("Ventanas.qml");
    if (modo == QLatin1String("galeria")) return QStringLiteral("Galeria.qml");
    return QStringLiteral("Ajustes.qml");
}

void pararCamara() {
    QProcess::startDetached(QStringLiteral("/usr/local/bin/salami-cam-preview"), {QStringLiteral("stop")});
}

static bool cargarModo(QQuickView &view, const QString &modo) {
    if (g_modo == QLatin1String("camara")) pararCamara();
    g_modo = modo;
    QElapsedTimer reloj;
    reloj.start();
    const QString qml = QStringLiteral("/usr/local/share/salami/ui/") + archivoDeModo(modo);
    view.setSource(QUrl::fromLocalFile(qml));
    if (view.status() != QQuickView::Ready) {
        for (const QQmlError &err : view.errors()) qWarning().noquote() << err.toString();
        return false;
    }
    view.showFullScreen();
    medirEvento(modo, reloj.elapsed());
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

int main(int argc, char **argv) {
    QGuiApplication app(argc, argv);
    QGuiApplication::setQuitOnLastWindowClosed(false);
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
