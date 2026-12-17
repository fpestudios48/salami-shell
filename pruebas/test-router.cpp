// Pruebas de host del router de ordenes (sin ejecutar nada como root, sin movil).
// Compila con: g++ -std=c++17 -fPIC -Iajustes pruebas/test-router.cpp \
//   -o /tmp/salami-test-router $(pkg-config --cflags --libs Qt6Core)
#include <QString>
#include <QStringList>
#include <QVariant>
#include <QVariantList>
#include <cstdio>
#include "ordenes.h"

using namespace Salami;

static int fallos = 0;
static int pruebas = 0;

static void ok(bool cond, const char *que) {
    ++pruebas;
    if (!cond) { ++fallos; std::fprintf(stderr, "FALLO: %s\n", que); }
}
static QVariantList L(std::initializer_list<QVariant> v) { return QVariantList(v); }

static void valida(const QString &id, const QVariantList &args, const char *prog, const QStringList &argv) {
    Orden o = construirOrden(id, args);
    ok(o.ok, qPrintable(QStringLiteral("orden valida: ") + id));
    if (!o.ok) return;
    ok(o.programa == QLatin1String(prog), qPrintable(QStringLiteral("programa: ") + id));
    ok(o.argv == argv, qPrintable(QStringLiteral("argv: ") + id));
    ok(!o.programa.contains("sh") || o.programa == "/usr/local/bin/salami-shot" ||
       o.programa.contains("salami"), qPrintable(QStringLiteral("sin shell: ") + id));
    for (const QString &a : o.argv)
        ok(a != "/bin/sh" && a != "sh" && a != "-c", qPrintable(QStringLiteral("argv sin shell: ") + id));
}
static void rechaza(const QString &id, const QVariantList &args, const char *que) {
    Orden o = construirOrden(id, args);
    ok(!o.ok, que);
}

int main() {
    // Ordenes positivas y argv exacto.
    valida("brillo", L({QVariant(42)}), "/usr/local/bin/salami-brillo", {"42"});
    valida("brillo", L({QVariant(QStringLiteral("7"))}), "/usr/local/bin/salami-brillo", {"7"});
    valida("volumen", L({QVariant(90)}), "/usr/local/bin/salami-volumen", {"90"});
    valida("volumen", L({QVariant(QStringLiteral("mute"))}), "/usr/local/bin/salami-volumen", {"mute"});
    valida("volumen-estado", L({}), "/usr/local/bin/salami-volumen", {"estado"});
    valida("refresco-aplicar", L({QVariant(QStringLiteral("120"))}), "/usr/local/bin/salami-refresco", {"aplicar", "120"});
    valida("avisar", L({QVariant(QStringLiteral("Alert slider")), QVariant(QStringLiteral("medio"))}),
           "/usr/local/bin/salami-avisar", {"Alert slider", "medio"});
    valida("tema", L({QVariant(QStringLiteral("color")), QVariant(QStringLiteral("rojo"))}),
           "/usr/local/bin/salami-tema", {"color", "rojo"});
    valida("bt-conectar", L({QVariant(QStringLiteral("AA:BB:CC:DD:EE:FF"))}),
           "/usr/local/bin/salami-bt-conectar", {"AA:BB:CC:DD:EE:FF"});
    valida("foco", L({QVariant(44)}), "/usr/local/bin/salami-foco", {"44"});
    valida("video-grabar", L({QVariant(10), QVariant(10), QVariant(QStringLiteral("1734500000000"))}),
           "/usr/local/bin/salami-video", {"10", "10", "1734500000000"});
    valida("video-grabar", L({QVariant(10), QVariant(10), QVariant(QStringLiteral("run-a_1"))}),
           "/usr/local/bin/salami-video", {"10", "10", "run-a_1"});
    valida("fotos-list", L({QVariant(QStringLiteral("/home/Pictures/Mis fotos"))}),
           "/usr/local/bin/salami-fotos-list", {"/home/Pictures/Mis fotos"});
    valida("video-play", L({QVariant(QStringLiteral("/run/media/usb/a.mp4"))}),
           "/usr/local/bin/salami-video-play", {"/run/media/usb/a.mp4"});
    valida("notifs-quitar", L({QVariant(QStringLiteral("1734500000"))}),
           "/usr/local/bin/salami-notifs-quitar", {"1734500000"});
    valida("ventana-enfocar", L({QVariant(123)}), "/usr/bin/swaymsg", {"[con_id=123]", "focus"});
    valida("ventana-cerrar", L({QVariant(QStringLiteral("123"))}), "/usr/bin/swaymsg", {"[con_id=123]", "kill"});
    valida("app", L({QVariant(QStringLiteral("/usr/local/bin/salami-ui")), QVariant(QStringLiteral("ajustes"))}),
           "/usr/local/bin/salami-ui", {"ajustes"});
    valida("app", L({QVariant(QStringLiteral("gtk-launch")), QVariant(QStringLiteral("firefox.desktop"))}),
           "/usr/bin/gtk-launch", {"firefox.desktop"});

    // Negativas: datos no validos nunca llegan a argv.
    rechaza("brillo", L({QVariant(101)}), "brillo fuera de rango");
    rechaza("brillo", L({QVariant(QStringLiteral("10; touch /tmp/pwn"))}), "brillo con shell");
    rechaza("volumen", L({QVariant(QStringLiteral("+5"))}), "volumen no permitido");
    rechaza("rotar", L({QVariant(QStringLiteral("normal; id"))}), "rotar con shell");
    rechaza("bt-conectar", L({QVariant(QStringLiteral("AA:BB:CC:DD:EE:FF; id"))}), "MAC maliciosa");
    rechaza("bt-conectar", L({QVariant(QStringLiteral("AA:BB:CC:DD:EE"))}), "MAC corta");
    rechaza("foco", L({QVariant(0x61)}), "foco fuera de rango");
    rechaza("video-grabar", L({QVariant(10), QVariant(10), QVariant(QStringLiteral("1; touch /tmp/pwn"))}), "run con shell");
    rechaza("video-grabar", L({QVariant(0), QVariant(10), QVariant(QStringLiteral("1"))}), "frames 0");
    rechaza("fotos-list", L({QVariant(QStringLiteral("/etc"))}), "ruta de galeria fuera de /home");
    rechaza("fotos-list", L({QVariant(QStringLiteral("/home/../etc/passwd"))}), "traversal galeria");
    rechaza("video-play", L({QVariant(QStringLiteral("/home/Pictures/a\nb"))}), "ruta con newline");
    rechaza("notifs-quitar", L({QVariant(QStringLiteral("1; id"))}), "id notif con shell");
    rechaza("ventana-enfocar", L({QVariant(QStringLiteral("0] focus; touch /tmp/pwn; #"))}), "id ventana malicioso");
    rechaza("ventana-enfocar", L({QVariant(0)}), "id ventana 0");
    rechaza("ventana-cerrar", L({QVariant(-3)}), "id ventana negativo");
    rechaza("app", L({QVariant(QStringLiteral("/bin/sh")), QVariant(QStringLiteral("-c")), QVariant(QStringLiteral("touch /tmp/pwn"))}), "app /bin/sh");
    rechaza("app", L({QVariant(QStringLiteral("gtk-launch")), QVariant(QStringLiteral("x.desktop; touch /tmp/pwn"))}), "gtk-launch con ;");
    rechaza("app", L({QVariant(QStringLiteral("gtk-launch")), QVariant(QStringLiteral("../x.desktop"))}), "gtk-launch traversal");
    rechaza("app", L({QVariant(QStringLiteral("/usr/local/bin/salami-ui")), QVariant(QStringLiteral("ajustes; id"))}), "modo UI malicioso");
    rechaza("app", L({QVariant(QStringLiteral("/usr/local/bin/salami-terminal")), QVariant(QStringLiteral("--evil"))}), "terminal con args");
    rechaza("avisar", L({QVariant(QStringLiteral("a\nb"))}), "aviso con newline");
    rechaza("desconocida", L({}), "orden desconocida");

    // Allowlist de lectura/existencia.
    ok(rutaLeerPermitida("/run/salami/estado"), "leer /run/salami/estado");
    ok(!rutaLeerPermitida("/run/salami/estado/extra"), "leer anidado en /run/salami prohibido");
    ok(!rutaLeerPermitida("/run/salami-estado"), "leer ruta plana antigua prohibida");
    ok(!rutaLeerPermitida("/root/.config/salami/rotacion"), "leer config de root prohibida");
    ok(rutaLeerPermitida("/home/salami/.config/salami/rotacion"), "leer rotacion");
    ok(rutaLeerPermitida("/sys/class/power_supply/qcom-battmgr-bat/capacity"), "leer bateria");
    ok(!rutaLeerPermitida("/etc/shadow"), "leer /etc/shadow prohibido");
    ok(!rutaLeerPermitida("/run/../etc/passwd"), "leer traversal prohibido");
    ok(!rutaLeerPermitida("/run/salami/x/../../etc/passwd"), "leer traversal 2 prohibido");
    ok(!rutaLeerPermitida("/tmp/salami-preview.jpg"), "leer /tmp prohibido");
    ok(rutaExistePermitida("/dev/video8"), "existe /dev/video8");
    ok(!rutaExistePermitida("/run/salami/estado/extra"), "existe anidado en /run/salami prohibido");
    ok(!rutaExistePermitida("/dev/video8/../../etc/passwd"), "existe traversal prohibido");
    ok(!rutaExistePermitida("/etc/shadow"), "existe /etc/shadow prohibido");
    ok(!rutaExistePermitida("/tmp/salami-preview.jpg"), "existe /tmp prohibido");
    ok(modoValido("ajustes") && modoValido("camara") && !modoValido("ajustes; id"), "modos de pagina");

    if (fallos) { std::fprintf(stderr, "%d/%d pruebas fallaron\n", fallos, pruebas); return 1; }
    std::printf("OK: %d pruebas del router\n", pruebas);
    return 0;
}
