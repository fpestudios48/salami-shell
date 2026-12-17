/* encendido.c — lee la tecla de encendido del PMIC y ejecuta salami-power.
 *
 * sway ya puede mapear XF86PowerDown, pero si el binding falla (foco, maps,
 * rotacion) el boton no despierta. Este daemon lo hace independiente del
 * compositor: DPMS on + brillo restaurado. salami-power tiene antirrebote, asi
 * que si ambos caminos disparan solo actua uno.
 *
 * Uso: encendido [device]   (por defecto busca pmic_pwrkey)
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include <signal.h>

static void registrar(const char *txt) {
    int fd = open("/run/salami/encendido.log", O_WRONLY | O_CREAT | O_APPEND, 0644);
    if (fd < 0) return;
    time_t t = time(NULL);
    char linea[64];
    int n = snprintf(linea, sizeof linea, "%ld %s\n", (long)t, txt);
    if (n > 0) { ssize_t r = write(fd, linea, (size_t)n); (void)r; }
    close(fd);
}

static int ruta_evento_valida(const char *p) {
    if (!p || strncmp(p, "/dev/input/event", 16) != 0) return 0;
    const char *q = p + 16;
    if (!*q) return 0;
    for (; *q; q++) if (*q < '0' || *q > '9') return 0;
    return 1;
}

static int encontrar_pwrkey(char *ruta, size_t n) {
    for (int i = 0; i < 64; i++) {
        char sys[128], name[128];
        snprintf(sys, sizeof sys, "/sys/class/input/event%d/device/name", i);
        FILE *f = fopen(sys, "r");
        if (!f) continue;
        if (!fgets(name, sizeof name, f)) { fclose(f); continue; }
        fclose(f);
        if (strstr(name, "pwrkey") || strstr(name, "Power")) {
            snprintf(ruta, n, "/dev/input/event%d", i);
            return 0;
        }
    }
    return -1;
}

int main(int argc, char **argv) {
    char ruta[64] = "";
    const char *dev = argc > 1 ? argv[1] : NULL;
    if (dev && !ruta_evento_valida(dev)) {
        fprintf(stderr, "encendido: dispositivo no permitido: %s\n", dev);
        return 1;
    }
    /* El hijo que lanza salami-power es corto y detached: se evita que quede
     * como zombi si el lector sigue vivo (B-05). */
    signal(SIGCHLD, SIG_IGN);
    if (!dev) {
        if (encontrar_pwrkey(ruta, sizeof ruta) < 0) {
            fprintf(stderr, "encendido: no encuentro pmic_pwrkey\n");
            return 1;
        }
        dev = ruta;
    }
    int fd = open(dev, O_RDONLY);
    if (fd < 0) { perror(dev); return 1; }
    struct input_event ev;
    for (;;) {
        ssize_t r = read(fd, &ev, sizeof ev);
        if (r != (ssize_t)sizeof ev) {
            if (r < 0 && (errno == EINTR || errno == EAGAIN)) continue;
            usleep(500000);
            close(fd);
            fd = open(dev, O_RDONLY);
            if (fd < 0) return 1;
            continue;
        }
        if (ev.type == EV_KEY && ev.code == KEY_POWER && ev.value == 1) {
            registrar("KEY_POWER");
            /* No bloquear el bucle: el script es corto y detached */
            pid_t hijo = fork();
            if (hijo == 0) {
                execl("/usr/local/bin/salami-power", "salami-power", (char *)NULL);
                _exit(127);
            }
            if (hijo < 0) registrar("fork fallo");
        }
    }
    return 0;
}
