/* cliente.c: cliente minimo del socket de salami-ui.
 *
 * El wrapper salami-ui usaba python3 para enviar el modo (arranque del
 * interprete ~30-50 ms por gesto). Este binario hace solo connect/write y
 * cuesta ~1-2 ms; python3 queda como respaldo si no esta instalado.
 *
 * Uso: salami-ui-enviar <modo>
 * Socket: $SALAMI_UI_SOCK o $XDG_RUNTIME_DIR/salami-ui (por defecto /run/user/1000).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

int main(int argc, char **argv) {
    const char *sock = getenv("SALAMI_UI_SOCK");
    char ruta[108];
    if (!sock || !*sock) {
        const char *xdg = getenv("XDG_RUNTIME_DIR");
        snprintf(ruta, sizeof(ruta), "%s/salami-ui", (xdg && *xdg) ? xdg : "/run/user/1000");
        sock = ruta;
    }
    const char *modo = (argc > 1 && argv[1][0]) ? argv[1] : "ajustes";
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) return 1;
    struct sockaddr_un sa;
    memset(&sa, 0, sizeof(sa));
    sa.sun_family = AF_UNIX;
    strncpy(sa.sun_path, sock, sizeof(sa.sun_path) - 1);
    if (connect(fd, (struct sockaddr *)&sa, sizeof(sa)) < 0) {
        close(fd);
        return 2;
    }
    size_t n = strlen(modo);
    if (write(fd, modo, n) != (ssize_t)n) {
        close(fd);
        return 3;
    }
    shutdown(fd, SHUT_WR);
    close(fd);
    return 0;
}
