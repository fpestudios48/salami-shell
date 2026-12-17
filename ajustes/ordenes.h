// ordenes.h — router de ordenes de salami-ui: allowlist cerrada, argv tipado,
// sin /bin/sh. Lo usan main.cpp y las pruebas de host (pruebas/test-router.cpp).
//
// Contrato: cada orden tiene un id fijo y un numero exacto de argumentos; cada
// argumento se valida por tipo/rango antes de construir el argv. El programa
// siempre es una ruta fija (o un alias permitido que main.cpp resuelve a una
// ruta absoluta). Ningun dato de QML se pasa a un shell ni a una cadena de
// comando: QProcess lo recibe ya separado en programa + argv.
#pragma once

#include <QFileInfo>
#include <QRegularExpression>
#include <QString>
#include <QStringList>
#include <QVariant>
#include <QVariantList>
#include <cmath>
#include <cstring>

namespace Salami {

struct Orden {
    bool ok = false;
    QString programa;
    QStringList argv;
    bool descartarSalida = false;
    QString error;
};

inline Orden fallo(const QString &error) {
    Orden o;
    o.error = error;
    return o;
}

inline Orden bien(const QString &programa, const QStringList &argv, bool descartarSalida = false) {
    Orden o;
    o.ok = true;
    o.programa = programa;
    o.argv = argv;
    o.descartarSalida = descartarSalida;
    return o;
}

// Entero exacto en [min, max]. Acepta numeros QML (double/int) y cadenas de
// solo digitos (p. ej. la tasa de refresco que llega de /run).
inline bool argEntero(const QVariant &v, int min, int max, int *out) {
    if (!v.isValid() || v.isNull() || !out) return false;
    bool ok = false;
    qlonglong n = 0;
    const int t = v.typeId();
    if (t == QMetaType::Int || t == QMetaType::LongLong || t == QMetaType::UInt ||
        t == QMetaType::ULongLong || t == QMetaType::Short || t == QMetaType::UShort) {
        n = v.toLongLong(&ok);
    } else if (t == QMetaType::Double || t == QMetaType::Float) {
        const double d = v.toDouble();
        if (!std::isfinite(d) || d != std::floor(d)) return false;
        if (d < static_cast<double>(min) || d > static_cast<double>(max)) return false;
        n = static_cast<qlonglong>(d);
        ok = true;
    } else if (t == QMetaType::QString) {
        const QString s = v.toString();
        if (s.isEmpty() || s.size() > 12) return false;
        for (const QChar c : s) {
            if (c < QChar('0') || c > QChar('9')) return false;
        }
        n = s.toLongLong(&ok);
    } else {
        return false;
    }
    if (!ok || n < min || n > max) return false;
    *out = static_cast<int>(n);
    return true;
}

// Texto sin NUL ni caracteres de control, con tope en bytes UTF-8.
inline bool argTexto(const QVariant &v, int maxBytes, bool permitirVacio, QString *out) {
    if (!v.isValid() || v.isNull() || !out) return false;
    const QString s = v.toString();
    if (s.isEmpty() && !permitirVacio) return false;
    if (s.toUtf8().size() > maxBytes) return false;
    for (const QChar c : s) {
        const ushort u = c.unicode();
        if (u == 0 || u < 0x20 || u == 0x7f) return false;
    }
    *out = s;
    return true;
}

inline bool argUnoDe(const QVariant &v, const QStringList &validos, QString *out) {
    QString s;
    if (!argTexto(v, 64, false, &s)) return false;
    if (!validos.contains(s)) return false;
    *out = s;
    return true;
}

inline bool rutaSinTraversal(const QString &ruta) {
    if (ruta.isEmpty() || ruta.size() > 300) return false;
    if (!ruta.startsWith(QLatin1Char('/'))) return false;
    if (ruta.contains(QLatin1Char('\0')) || ruta.contains(QStringLiteral("//"))) return false;
    const QStringList partes = ruta.split(QLatin1Char('/'), Qt::SkipEmptyParts);
    for (const QString &p : partes) {
        if (p == QLatin1String(".") || p == QLatin1String("..")) return false;
    }
    return true;
}

// Rutas que la UI puede leer con puente.leer(). Lista cerrada: /run/salami/*
// (ficheros planos de estado), configuracion de tema/rotacion, release de
// Alpine y los atributos de la bateria que ya usaban los QML.
inline bool rutaLeerPermitida(const QString &ruta) {
    if (!rutaSinTraversal(ruta)) return false;
    if (ruta.startsWith(QLatin1String("/run/salami/"))) {
        const QString resto = ruta.mid(int(qstrlen("/run/salami/")));
        return !resto.isEmpty() && !resto.contains(QLatin1Char('/'));
    }
    if (ruta.startsWith(QLatin1String("/home/salami/.config/salami/"))) {
        const QString resto = ruta.mid(int(qstrlen("/home/salami/.config/salami/")));
        return !resto.isEmpty() && !resto.contains(QLatin1Char('/'));
    }
    if (ruta.startsWith(QLatin1String("/sys/class/power_supply/qcom-battmgr-bat/"))) {
        const QString resto = ruta.mid(int(qstrlen("/sys/class/power_supply/qcom-battmgr-bat/")));
        static const QStringList ok = {
            QStringLiteral("capacity"), QStringLiteral("status"), QStringLiteral("temp"),
            QStringLiteral("health"), QStringLiteral("voltage_now"), QStringLiteral("current_now")
        };
        return ok.contains(resto);
    }
    return ruta == QLatin1String("/etc/alpine-release");
}

// Rutas que la UI puede consultar con puente.existe() (stat, sin abrir).
inline bool rutaExistePermitida(const QString &ruta) {
    if (!rutaSinTraversal(ruta)) return false;
    if (rutaLeerPermitida(ruta)) return true;
    if (ruta.startsWith(QLatin1String("/run/salami/"))) {
        const QString resto = ruta.mid(int(qstrlen("/run/salami/")));
        return !resto.isEmpty() && !resto.contains(QLatin1Char('/'));
    }
    static const QStringList exactas = {
        QStringLiteral("/sys/class/bluetooth/hci0"),
        QStringLiteral("/etc/salami-autorotate-off"),
        QStringLiteral("/usr/local/share/salami/fondo-ui.png"),
        QStringLiteral("/usr/local/bin/salami-video"),
        QStringLiteral("/usr/local/bin/salami-video-play"),
        QStringLiteral("/home/Pictures/ultima.bmp"),
        QStringLiteral("/home/Pictures/ultima.jpg")
    };
    if (exactas.contains(ruta)) return true;
    static const QRegularExpression videoDev(QStringLiteral("^/dev/video[0-9]{1,3}$"));
    return videoDev.match(ruta).hasMatch();
}

inline QStringList modosPagina() {
    return {QStringLiteral("ajustes"), QStringLiteral("launcher"), QStringLiteral("camara"),
            QStringLiteral("reloj"), QStringLiteral("bateria"), QStringLiteral("panel"),
            QStringLiteral("eventos"), QStringLiteral("ventanas"), QStringLiteral("galeria"),
            QStringLiteral("wifi"), QStringLiteral("bluetooth"), QStringLiteral("tema"),
            QStringLiteral("dev")};
}

inline bool modoValido(const QString &modo) {
    return modosPagina().contains(modo);
}

// Rutas de la galeria/reproductor: solo bajo /home o /run/media (sin traversal).
inline bool rutaGaleriaPermitida(const QString &ruta) {
    if (!rutaSinTraversal(ruta)) return false;
    return ruta == QLatin1String("/home") || ruta.startsWith(QLatin1String("/home/")) ||
           ruta == QLatin1String("/run/media") || ruta.startsWith(QLatin1String("/run/media/"));
}

// Construye la orden. Devuelve ok=false con motivo si el id no existe o algun
// argumento no pasa su validador. Nunca devuelve un programa fuera de la
// allowlist ni un argv con datos sin validar.
inline Orden construirOrden(const QString &id, const QVariantList &args) {
    const auto es = [&](const QString &p) { return p == id; };
    const auto nargs = [&](int n) { return args.size() == n; };
    const auto progsal = [](const char *cap) {
        return QStringLiteral("/usr/local/bin/") + QLatin1String(cap);
    };

    if (es(QStringLiteral("brillo"))) {
        int n = 0;
        if (!nargs(1) || !argEntero(args[0], 0, 100, &n)) return fallo(QStringLiteral("brillo: entero 0..100"));
        return bien(progsal("salami-brillo"), {QString::number(n)});
    }
    if (es(QStringLiteral("volumen"))) {
        if (!nargs(1)) return fallo(QStringLiteral("volumen: 1 argumento"));
        int n = 0;
        if (argEntero(args[0], 0, 100, &n))
            return bien(progsal("salami-volumen"), {QString::number(n)});
        QString accion;
        if (argUnoDe(args[0], {QStringLiteral("mute")}, &accion))
            return bien(progsal("salami-volumen"), {accion});
        return fallo(QStringLiteral("volumen: 0..100 o mute"));
    }
    if (es(QStringLiteral("volumen-estado"))) {
        if (!nargs(0)) return fallo(QStringLiteral("volumen-estado: sin argumentos"));
        return bien(progsal("salami-volumen"), {QStringLiteral("estado")});
    }
    if (es(QStringLiteral("wifi-estado"))) {
        if (!nargs(0)) return fallo(QStringLiteral("wifi-estado: sin argumentos"));
        return bien(progsal("salami-wifi"), {QStringLiteral("status")});
    }
    if (es(QStringLiteral("wifi-redes"))) {
        if (!nargs(0)) return fallo(QStringLiteral("wifi-redes: sin argumentos"));
        return bien(progsal("salami-wifi-redes"), {});
    }
    if (es(QStringLiteral("refresco-estado"))) {
        if (!nargs(0)) return fallo(QStringLiteral("refresco-estado: sin argumentos"));
        return bien(progsal("salami-refresco"), {QStringLiteral("estado")});
    }
    if (es(QStringLiteral("refresco-aplicar"))) {
        int hz = 0;
        if (!nargs(1) || !argEntero(args[0], 1, 1000, &hz)) return fallo(QStringLiteral("refresco-aplicar: Hz"));
        return bien(progsal("salami-refresco"), {QStringLiteral("aplicar"), QString::number(hz)});
    }
    if (es(QStringLiteral("rotar"))) {
        QString accion;
        if (!nargs(1) || !argUnoDe(args[0], {QStringLiteral("normal"), QStringLiteral("180"),
                QStringLiteral("invertir"), QStringLiteral("aplicar"), QStringLiteral("estado"),
                QStringLiteral("forzar")}, &accion)) return fallo(QStringLiteral("rotar: accion"));
        return bien(progsal("salami-rotar"), {accion});
    }
    if (es(QStringLiteral("autorrotar"))) {
        QString accion;
        if (!nargs(1) || !argUnoDe(args[0], {QStringLiteral("estado"), QStringLiteral("on"),
                QStringLiteral("off"), QStringLiteral("toggle")}, &accion))
            return fallo(QStringLiteral("autorrotar: accion"));
        return bien(progsal("salami-autorotar"), {accion});
    }
    if (es(QStringLiteral("teclado"))) {
        if (args.isEmpty()) return bien(progsal("salami-teclado"), {});
        QString accion;
        if (!nargs(1) || !argUnoDe(args[0], {QStringLiteral("mostrar"), QStringLiteral("ocultar"),
                QStringLiteral("toggle")}, &accion)) return fallo(QStringLiteral("teclado: accion"));
        return bien(progsal("salami-teclado"), {accion});
    }
    if (es(QStringLiteral("avisar"))) {
        if (args.isEmpty() || args.size() > 2) return fallo(QStringLiteral("avisar: 1 o 2 textos"));
        QStringList argv;
        for (int i = 0; i < args.size(); ++i) {
            QString s;
            if (!argTexto(args[i], 512, i == 1, &s)) return fallo(QStringLiteral("avisar: texto invalido"));
            argv << s;
        }
        return bien(progsal("salami-avisar"), argv);
    }
    if (es(QStringLiteral("clave-poner")) || es(QStringLiteral("clave-quitar"))) {
        if (!nargs(0)) return fallo(QStringLiteral("clave: sin argumentos"));
        const QString accion = es(QStringLiteral("clave-poner")) ? QStringLiteral("poner") : QStringLiteral("quitar");
        return bien(progsal("salami-terminal"),
                    {QStringLiteral("-e"), progsal("salami-clave"), accion});
    }
    if (es(QStringLiteral("clave-estado"))) {
        if (!nargs(0)) return fallo(QStringLiteral("clave-estado: sin argumentos"));
        return bien(progsal("salami-clave"), {QStringLiteral("estado")});
    }
    if (es(QStringLiteral("idioma-reiniciar"))) {
        if (!nargs(0)) return fallo(QStringLiteral("idioma-reiniciar: sin argumentos"));
        return bien(progsal("salami-idioma-reiniciar"), {});
    }
    if (es(QStringLiteral("recuperar"))) {
        QString accion;
        if (!nargs(1) || !argUnoDe(args[0], {QStringLiteral("estado"), QStringLiteral("shell"),
                QStringLiteral("sesion")}, &accion)) return fallo(QStringLiteral("recuperar: accion"));
        return bien(progsal("salami-recuperar"), {accion});
    }
    if (es(QStringLiteral("terminal"))) {
        if (!nargs(0)) return fallo(QStringLiteral("terminal: sin argumentos"));
        return bien(progsal("salami-terminal"), {});
    }
    if (es(QStringLiteral("shot"))) {
        if (!nargs(0)) return fallo(QStringLiteral("shot: sin argumentos"));
        return bien(progsal("salami-shot"), {});
    }
    if (es(QStringLiteral("slider-calibrar"))) {
        if (!nargs(0)) return fallo(QStringLiteral("slider-calibrar: sin argumentos"));
        return bien(progsal("salami-slider-calibrar"), {});
    }
    if (es(QStringLiteral("awb-calibrar"))) {
        if (!nargs(0)) return fallo(QStringLiteral("awb-calibrar: sin argumentos"));
        return bien(progsal("salami-awb-calibrar"), {}, true);
    }
    if (es(QStringLiteral("tema"))) {
        QString tipo, color;
        if (!nargs(2) || !argUnoDe(args[0], {QStringLiteral("color"), QStringLiteral("fondo")}, &tipo) ||
            !argUnoDe(args[1], {QStringLiteral("turquesa"), QStringLiteral("rojo"),
                                QStringLiteral("fucsia")}, &color))
            return fallo(QStringLiteral("tema: tipo/color"));
        return bien(progsal("salami-tema"), {tipo, color});
    }
    if (es(QStringLiteral("bt"))) {
        if (!nargs(0)) return fallo(QStringLiteral("bt: sin argumentos"));
        return bien(progsal("salami-bt"), {});
    }
    if (es(QStringLiteral("bt-estado"))) {
        if (!nargs(0)) return fallo(QStringLiteral("bt-estado: sin argumentos"));
        return bien(progsal("salami-bt-estado"), {});
    }
    if (es(QStringLiteral("bt-dispositivos"))) {
        int seg = 0;
        if (!nargs(1) || !argEntero(args[0], 1, 60, &seg)) return fallo(QStringLiteral("bt-dispositivos: 1..60"));
        return bien(progsal("salami-bt-dispositivos"), {QString::number(seg)});
    }
    if (es(QStringLiteral("bt-conectar"))) {
        QString mac;
        static const QRegularExpression re(QStringLiteral("^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}$"));
        if (!nargs(1) || !argTexto(args[0], 17, false, &mac) || !re.match(mac).hasMatch())
            return fallo(QStringLiteral("bt-conectar: MAC"));
        return bien(progsal("salami-bt-conectar"), {mac});
    }
    if (es(QStringLiteral("foco"))) {
        int n = 0;
        if (!nargs(1) || !argEntero(args[0], 0, 0x60, &n)) return fallo(QStringLiteral("foco: 0..0x60"));
        return bien(progsal("salami-foco"), {QString::number(n)});
    }
    if (es(QStringLiteral("cam-preview"))) {
        QString accion;
        if (!nargs(1) || !argUnoDe(args[0], {QStringLiteral("start"), QStringLiteral("stop"),
                QStringLiteral("status")}, &accion)) return fallo(QStringLiteral("cam-preview: accion"));
        return bien(progsal("salami-cam-preview"), {accion});
    }
    if (es(QStringLiteral("camara-prep"))) {
        if (!nargs(0)) return fallo(QStringLiteral("camara-prep: sin argumentos"));
        return bien(progsal("salami-camara-prep"), {});
    }
    if (es(QStringLiteral("snapshot"))) {
        if (!nargs(0)) return fallo(QStringLiteral("snapshot: sin argumentos"));
        return bien(progsal("salami-snapshot"), {});
    }
    if (es(QStringLiteral("rotacion-foto"))) {
        if (!nargs(0)) return fallo(QStringLiteral("rotacion-foto: sin argumentos"));
        return bien(progsal("salami-rotacion-foto"), {});
    }
    if (es(QStringLiteral("cam-dev"))) {
        if (!nargs(0)) return fallo(QStringLiteral("cam-dev: sin argumentos"));
        return bien(progsal("salami-cam-dev"), {});
    }
    if (es(QStringLiteral("video-info"))) {
        if (!nargs(0)) return fallo(QStringLiteral("video-info: sin argumentos"));
        return bien(progsal("salami-video"), {QStringLiteral("info")});
    }
    if (es(QStringLiteral("video-grabar"))) {
        int frames = 0, fps = 0;
        QString run;
        static const QRegularExpression re(QStringLiteral("^[A-Za-z0-9._-]{1,32}$"));
        if (!nargs(3) || !argEntero(args[0], 1, 30, &frames) || !argEntero(args[1], 1, 30, &fps) ||
            !argTexto(args[2], 32, false, &run) || !re.match(run).hasMatch())
            return fallo(QStringLiteral("video-grabar: frames/fps/run"));
        return bien(progsal("salami-video"),
                    {QString::number(frames), QString::number(fps), run});
    }
    if (es(QStringLiteral("fotos-list"))) {
        if (args.isEmpty()) return bien(progsal("salami-fotos-list"), {});
        QString ruta;
        if (!nargs(1) || !argTexto(args[0], 512, false, &ruta) || !rutaGaleriaPermitida(ruta))
            return fallo(QStringLiteral("fotos-list: ruta"));
        return bien(progsal("salami-fotos-list"), {ruta});
    }
    if (es(QStringLiteral("video-play"))) {
        QString ruta;
        if (!nargs(1) || !argTexto(args[0], 512, false, &ruta) || !rutaGaleriaPermitida(ruta))
            return fallo(QStringLiteral("video-play: ruta"));
        return bien(progsal("salami-video-play"), {ruta});
    }
    if (es(QStringLiteral("apps"))) {
        if (!nargs(0)) return fallo(QStringLiteral("apps: sin argumentos"));
        return bien(progsal("salami-apps"), {});
    }
    if (es(QStringLiteral("app"))) {
        if (args.isEmpty() || args.size() > 6) return fallo(QStringLiteral("app: argv vacio o largo"));
        QStringList argv;
        for (const QVariant &v : args) {
            QString s;
            if (!argTexto(v, 512, false, &s)) return fallo(QStringLiteral("app: argv invalido"));
            argv << s;
        }
        const QString prog = argv[0];
        const QStringList resto = argv.mid(1);
        if (prog == QStringLiteral("/usr/local/bin/salami-ui")) {
            if (resto.size() != 1 || !modoValido(resto[0])) return fallo(QStringLiteral("app: modo"));
            return bien(prog, resto);
        }
        if (prog == QStringLiteral("/usr/local/bin/salami-terminal") ||
            prog == QStringLiteral("/usr/local/bin/salami-ventanas") ||
            prog == QStringLiteral("/usr/local/bin/salami-panel") ||
            prog == QStringLiteral("/usr/local/bin/salami-navegador")) {
            if (!resto.isEmpty()) return fallo(QStringLiteral("app: argumentos inesperados"));
            return bien(prog, {});
        }
        if (prog == QStringLiteral("/usr/local/bin/salami-teclado")) {
            if (resto.isEmpty()) return bien(prog, {});
            QString accion;
            if (resto.size() != 1 || !argUnoDe(resto[0], {QStringLiteral("mostrar"),
                    QStringLiteral("ocultar"), QStringLiteral("toggle")}, &accion))
                return fallo(QStringLiteral("app: teclado"));
            return bien(prog, {accion});
        }
        if (prog == QStringLiteral("/usr/local/bin/salami-rotar")) {
            if (resto.isEmpty()) return bien(prog, {});
            QString accion;
            if (resto.size() != 1 || !argUnoDe(resto[0], {QStringLiteral("normal"),
                    QStringLiteral("180"), QStringLiteral("invertir"), QStringLiteral("aplicar"),
                    QStringLiteral("estado"), QStringLiteral("forzar")}, &accion))
                return fallo(QStringLiteral("app: rotar"));
            return bien(prog, {accion});
        }
        if (prog == QStringLiteral("gtk-launch")) {
            static const QRegularExpression re(QStringLiteral("^[A-Za-z0-9._+-]{1,200}\\.desktop$"));
            QString escritorio;
            if (resto.size() != 1 || !argTexto(resto[0], 200, false, &escritorio) ||
                !re.match(escritorio).hasMatch())
                return fallo(QStringLiteral("app: gtk-launch"));
            return bien(QStringLiteral("/usr/bin/gtk-launch"), {escritorio});
        }
        return fallo(QStringLiteral("app: programa no permitido"));
    }
    if (es(QStringLiteral("favorito"))) {
        QString nombre;
        if (!nargs(1) || !argTexto(args[0], 256, false, &nombre)) return fallo(QStringLiteral("favorito: nombre"));
        return bien(progsal("salami-favorito"), {nombre});
    }
    if (es(QStringLiteral("ventanas-list"))) {
        if (!nargs(0)) return fallo(QStringLiteral("ventanas-list: sin argumentos"));
        return bien(progsal("salami-ventanas-list"), {});
    }
    if (es(QStringLiteral("ventana-enfocar")) || es(QStringLiteral("ventana-cerrar"))) {
        int idv = 0;
        if (!nargs(1) || !argEntero(args[0], 1, 2147483647, &idv))
            return fallo(QStringLiteral("ventana: id entero positivo"));
        const QString criterio = QStringLiteral("[con_id=%1]").arg(idv);
        const QString accion = es(QStringLiteral("ventana-enfocar")) ? QStringLiteral("focus") : QStringLiteral("kill");
        return bien(QStringLiteral("/usr/bin/swaymsg"), {criterio, accion});
    }
    if (es(QStringLiteral("notifs-limpiar"))) {
        if (!nargs(0)) return fallo(QStringLiteral("notifs-limpiar: sin argumentos"));
        return bien(progsal("salami-notifs-limpiar"), {});
    }
    if (es(QStringLiteral("notifs-quitar"))) {
        if (!nargs(1)) return fallo(QStringLiteral("notifs-quitar: id"));
        QString idv;
        if (!argTexto(args[0], 14, false, &idv)) return fallo(QStringLiteral("notifs-quitar: id"));
        for (const QChar c : idv)
            if (c < QChar('0') || c > QChar('9')) return fallo(QStringLiteral("notifs-quitar: id"));
        return bien(progsal("salami-notifs-quitar"), {idv});
    }
    if (es(QStringLiteral("foto-rotar"))) {
        if (args.isEmpty()) return bien(progsal("salami-foto-rotar"), {});
        QString angulo;
        if (!nargs(1) || !argUnoDe(args[0], {QStringLiteral("-90"), QStringLiteral("0"),
                QStringLiteral("90"), QStringLiteral("180"), QStringLiteral("auto")}, &angulo))
            return fallo(QStringLiteral("foto-rotar: angulo"));
        return bien(progsal("salami-foto-rotar"), {angulo});
    }
    if (es(QStringLiteral("cerrar-swaync"))) {
        if (!nargs(0)) return fallo(QStringLiteral("cerrar-swaync: sin argumentos"));
        return bien(progsal("salami-cerrar-swaync"), {});
    }
    if (es(QStringLiteral("vibra"))) {
        int ms = 0;
        if (!nargs(1) || !argEntero(args[0], 1, 2000, &ms)) return fallo(QStringLiteral("vibra: 1..2000 ms"));
        return bien(progsal("salami-vibra"), {QString::number(ms)});
    }
    return fallo(QStringLiteral("orden desconocida"));
}

} // namespace Salami
