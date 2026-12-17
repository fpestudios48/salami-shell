/* SPDX-License-Identifier: GPL-2.0 */
/* salami-vibra.c - vibracion de prueba por evdev (FF_RUMBLE), sin dependencias.
 * Uso: salami-vibra [dispositivo] [ms] [fuerte] [debil]
 * Sin dispositivo: busca el input cuyo name es qcom-hv-haptics y usa su eventN
 * (el orden inputN/eventN cambia con el DT/ha sonido; antes era event5 y ahora
 * puede ser event4). 300 ms, 0x8000 y 0x8000 por defecto.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <dirent.h>
#include <sys/ioctl.h>
#include <linux/input.h>

/* Devuelve 0 y escribe /dev/input/eventN si encuentra el input de hapticos. */
static int detectar_haptics(char *out, size_t n) {
    DIR *d = opendir("/sys/class/input");
    if (!d) return -1;
    struct dirent *de;
    char ruta[300], buf[160];
    while ((de = readdir(d))) {
        if (strncmp(de->d_name, "input", 5) != 0) continue;
        snprintf(ruta, sizeof ruta, "/sys/class/input/%s/name", de->d_name);
        FILE *f = fopen(ruta, "r");
        if (!f) continue;
        if (!fgets(buf, sizeof buf, f)) { fclose(f); continue; }
        fclose(f);
        if (!strstr(buf, "qcom-hv-haptics")) continue;
        snprintf(ruta, sizeof ruta, "/sys/class/input/%s", de->d_name);
        DIR *d2 = opendir(ruta);
        if (!d2) continue;
        struct dirent *e2;
        while ((e2 = readdir(d2))) {
            if (strncmp(e2->d_name, "event", 5) == 0) {
                snprintf(out, n, "/dev/input/%s", e2->d_name);
                closedir(d2);
                closedir(d);
                return 0;
            }
        }
        closedir(d2);
    }
    closedir(d);
    return -1;
}

int main(int argc, char **argv) {
    char auto_dev[64];
    const char *dev = "/dev/input/event4";
    int argi = 1;
    if (argc > 1 && (argv[1][0] < '0' || argv[1][0] > '9')) { dev = argv[1]; argi = 2; }
    else if (detectar_haptics(auto_dev, sizeof auto_dev) == 0) { dev = auto_dev; }
    int ms = argc > argi ? atoi(argv[argi]) : 300;
    int strong = argc > argi + 1 ? (int)strtol(argv[argi + 1], NULL, 0) : 0x8000;
    int weak = argc > argi + 2 ? (int)strtol(argv[argi + 2], NULL, 0) : 0x8000;
    if (ms < 1) ms = 1;
    if (ms > 60000) ms = 60000;
    if (strong < 0) strong = 0;
    if (strong > 0xffff) strong = 0xffff;
    if (weak < 0) weak = 0;
    if (weak > 0xffff) weak = 0xffff;
    int fd = open(dev, O_RDWR);
    if (fd < 0) { fprintf(stderr, "no puedo abrir %s: %s\n", dev, strerror(errno)); return 1; }
    struct ff_effect efe;
    memset(&efe, 0, sizeof efe);
    efe.type = FF_RUMBLE;
    efe.id = -1;
    efe.direction = 0;
    efe.replay.length = (unsigned short)ms;
    efe.replay.delay = 0;
    efe.u.rumble.strong_magnitude = (unsigned short)strong;
    efe.u.rumble.weak_magnitude = (unsigned short)weak;
    /* El driver puede no soportar FF_RUMBLE: se prueban en orden los tipos habituales. */
    int tipos[] = { FF_RUMBLE, FF_CONSTANT, FF_PERIODIC };
    int rc = -1;
    for (unsigned i = 0; i < sizeof(tipos) / sizeof(tipos[0]); i++) {
        memset(&efe, 0, sizeof efe);
        efe.type = tipos[i];
        efe.id = -1;
        efe.direction = 0;
        efe.replay.length = (unsigned short)ms;
        efe.replay.delay = 0;
        if (efe.type == FF_RUMBLE) {
            efe.u.rumble.strong_magnitude = (unsigned short)strong;
            efe.u.rumble.weak_magnitude = (unsigned short)weak;
        } else if (efe.type == FF_CONSTANT) {
            efe.u.constant.level = (short)(strong > 0x7fff ? 0x7fff : strong);
        } else {
            efe.u.periodic.waveform = FF_SINE;
            efe.u.periodic.period = 20;      /* 50 Hz */
            efe.u.periodic.magnitude = (short)(strong > 0x7fff ? 0x7fff : strong);
            efe.u.periodic.envelope.attack_length = 20;
            efe.u.periodic.envelope.fade_length = 20;
        }
        if (ioctl(fd, EVIOCSFF, &efe) == 0) {
            fprintf(stderr, "efecto aceptado: tipo 0x%x (id %d)\n", efe.type, efe.id);
            rc = 0; break;
        }
        fprintf(stderr, "tipo 0x%x rechazado: %s\n", efe.type, strerror(errno));
    }
    if (rc < 0) return 2;
    struct input_event ev;
    memset(&ev, 0, sizeof ev);
    ev.type = EV_FF; ev.code = efe.id; ev.value = 1;
    if (write(fd, &ev, sizeof ev) != (ssize_t)sizeof ev) { fprintf(stderr, "EV_FF: %s\n", strerror(errno)); return 3; }
    printf("vibra: %s %d ms (id=%d)\n", dev, ms, efe.id);
    usleep((useconds_t)ms * 1000 + 80000);
    ev.value = 0;
    write(fd, &ev, sizeof ev);
    close(fd);
    return 0;
}
