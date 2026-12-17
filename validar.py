#!/usr/bin/env python3
"""Valida el prototipo SALAMI 2026-12-02 SIN tocar el movil.

Comprueba: JSON/JSONC de waybar y swaync (contra el esquema real de
swaync 0.12.6), sintaxis del mapa lisgd (0.4.0), CSS (llaves y comillas),
foot.ini, directivas de sway.config, scripts sh (sh -n y bashismos) y
scripts python (compilacion). Devuelve 0 si todo pasa.
"""
import json
import os
import py_compile
import re
import shutil
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.abspath(__file__))
ERRORES = []
AVISOS = []


def error(msg):
    ERRORES.append(msg)


def aviso(msg):
    AVISOS.append(msg)


def leer(ruta):
    with open(os.path.join(RAIZ, ruta), encoding="utf-8") as f:
        return f.read()


# ---------------------------------------------------------------- JSONC ---
def quitar_comentarios_jsonc(texto):
    salida = []
    i, n = 0, len(texto)
    dentro_cadena = False
    escape = False
    while i < n:
        c = texto[i]
        if dentro_cadena:
            salida.append(c)
            if escape:
                escape = False
            elif c == "\\":
                escape = True
            elif c == '"':
                dentro_cadena = False
            i += 1
            continue
        if c == '"':
            dentro_cadena = True
            salida.append(c)
            i += 1
        elif texto.startswith("//", i) and not texto.startswith("//*", i):
            while i < n and texto[i] != "\n":
                i += 1
        elif texto.startswith("/*", i):
            fin = texto.find("*/", i + 2)
            i = n if fin < 0 else fin + 2
        else:
            salida.append(c)
            i += 1
    limpio = "".join(salida)
    # comas finales (waybar no las admite, pero ayudan a diagnosticar)
    limpio = re.sub(r",(\s*[}\]])", r"\1", limpio)
    return limpio


def validar_jsonc(rutas):
    for ruta in rutas:
        texto = leer(ruta)
        try:
            json.loads(quitar_comentarios_jsonc(texto))
        except Exception as e:
            error(f"{ruta}: JSON invalido: {e}")


# --------------------------------------------------------------- swaync ---
def validar_esquema_swaync(ruta, esquema):
    props = esquema.get("properties", {})
    try:
        datos = json.loads(quitar_comentarios_jsonc(leer(ruta)))
    except Exception as e:
        error(f"{ruta}: no se puede cargar: {e}")
        return
    for clave, valor in datos.items():
        if clave == "$schema":
            continue
        if clave not in props:
            error(f"{ruta}: clave desconocida para swaync 0.12.6: {clave}")
            continue
        p = props[clave]
        if "enum" in p and valor not in p["enum"]:
            error(f"{ruta}: {clave}={valor!r} fuera de {p['enum']}")
        tipo = p.get("type")
        if tipo == "integer" and not isinstance(valor, int):
            error(f"{ruta}: {clave} deberia ser entero")
        if tipo == "boolean" and not isinstance(valor, bool):
            error(f"{ruta}: {clave} deberia ser booleano")
        if tipo == "array" and not isinstance(valor, list):
            error(f"{ruta}: {clave} deberia ser lista")


# ----------------------------------------------------------------- lisgd ---
GESTOS = {"LR", "RL", "DU", "UD", "DLUR", "URDL", "ULDR", "DRUL"}
BORDES = {"*", "N", "L", "R", "T", "B", "TL", "TR", "BL", "BR"}
DISTANCIAS = {"*", "S", "M", "L"}
MODOS = {"R", "P"}


def validar_lisgd(ruta):
    for num, linea in enumerate(leer(ruta).splitlines(), 1):
        s = linea.strip()
        if not s or s.startswith("#"):
            continue
        campos = s.split(",")
        if len(campos) not in (5, 6):
            error(f"{ruta}:{num}: se esperaban 5 o 6 campos y hay {len(campos)}")
            continue
        dedos, direccion, borde, distancia = campos[:4]
        if not dedos.isdigit() or not 1 <= int(dedos) <= 5:
            error(f"{ruta}:{num}: dedos invalidos ({dedos})")
        if direccion not in GESTOS:
            error(f"{ruta}:{num}: direccion invalida ({direccion})")
        if borde not in BORDES:
            error(f"{ruta}:{num}: borde invalido ({borde})")
        if distancia not in DISTANCIAS:
            error(f"{ruta}:{num}: distancia invalida ({distancia})")
        if len(campos) == 6:
            if campos[4] not in MODOS:
                error(f"{ruta}:{num}: modo invalido ({campos[4]})")
            comando = campos[5]
        else:
            comando = campos[4]
        if not comando.startswith("/usr/local/bin/"):
            error(f"{ruta}:{num}: el comando debe ser una ruta absoluta a un script")
        elif not os.path.exists(os.path.join(RAIZ, "scripts", os.path.basename(comando))):
            aviso(f"{ruta}:{num}: {comando} no esta en scripts/ (revisar si es existente en el movil)")


# ------------------------------------------------------------------- CSS ---
def validar_css(rutas):
    for ruta in rutas:
        texto = leer(ruta)
        if texto.count("{") != texto.count("}"):
            error(f"{ruta}: llaves desbalanceadas")
        if texto.count('"') % 2 != 0:
            error(f"{ruta}: comillas dobles sin cerrar")
        for prop in ("backdrop-filter", "transition"):
            if re.search(r"^\s*" + prop + r"\s*:", texto, re.M):
                aviso(f"{ruta}: {prop} no lo implementa GTK3 (se ignora)")


# ------------------------------------------------------------------ sway ---
PERMITIDAS = {
    "output", "input", "seat", "default_border", "default_floating_border",
    "gaps", "xwayland", "focus_follows_mouse", "mouse_warping", "for_window",
    "bindsym", "set", "exec", "include", "workspace", "font", "titlebar_border_thickness",
    "titlebar_padding", "smart_gaps", "smart_borders",
}
INTERNAS = {"map_to_output", "xkb_layout", "repeat_delay", "repeat_rate",
            "hide_cursor", "fullscreen", "enable", "disable"}


def validar_sway(ruta):
    texto = leer(ruta)
    if texto.count("{") != texto.count("}"):
        error(f"{ruta}: llaves desbalanceadas")
    for num, linea in enumerate(texto.splitlines(), 1):
        s = linea.strip()
        if not s or s.startswith("#"):
            continue
        if s in ("{", "}"):
            continue
        primera = s.split()[0]
        if primera in PERMITIDAS or primera in INTERNAS:
            continue
        if s.startswith(("xkb_", "repeat_", "map_to_", "hide_", "fullscreen")):
            continue
        error(f"{ruta}:{num}: directiva no reconocida: {s.split()[0]}")
    # scripts referenciados
    for m in re.findall(r"/usr/local/bin/(salami-[a-z0-9-]+)", texto):
        if not os.path.exists(os.path.join(RAIZ, "scripts", m)) and m not in ("salami-shot", "salami-wifi", "salami-ui"):
            error(f"{ruta}: referencia a /usr/local/bin/{m} que no se entrega")


# ------------------------------------------------------------------ foot ---
def validar_foot(ruta):
    seccion = None
    for num, linea in enumerate(leer(ruta).splitlines(), 1):
        s = linea.strip()
        if not s or s.startswith("#"):
            continue
        if s.startswith("[") and s.endswith("]"):
            seccion = s[1:-1]
            continue
        if "=" not in s:
            error(f"{ruta}:{num}: se esperaba clave=valor")
        if seccion is None:
            error(f"{ruta}:{num}: clave fuera de seccion")


# --------------------------------------------------------------- scripts ---
def validar_scripts():
    carpeta = os.path.join(RAIZ, "scripts")
    for nombre in sorted(os.listdir(carpeta)):
        ruta = os.path.join(carpeta, nombre)
        if not os.path.isfile(ruta):
            continue
        texto = open(ruta, encoding="utf-8").read()
        if texto.startswith("#!/bin/sh"):
            r = subprocess.run(["sh", "-n", ruta], capture_output=True, text=True)
            if r.returncode != 0:
                error(f"scripts/{nombre}: sh -n falla: {r.stderr.strip()}")
            # Los patrones van acotados a proposito (2026-12-10): `\[\[` a pelo marcaba
            # las clases POSIX de sed y grep (`[[:space:]]`, `[[:alpha:]]`), que son
            # correctas en ash, y `function` marcaba funciones de awk y de JavaScript
            # metidas en un bloque entrecomillado. Una alarma que salta 5 de 6 veces
            # enseña a ignorar las alarmas.
            # Los bloques entre comillas simples (awk '...', sed '...') no son shell:
            # se quitan antes de buscar. Un bashismo escrito dentro de una cadena
            # tampoco se ejecuta como shell, asi que no se pierde nada.
            sin_cadenas = re.sub(r"'[^']*'", "''", texto, flags=re.S)
            for pat, razon in ((r"\[\[(?!:)", "[[ ]] es bash, no ash"),
                               (r"^\s*function\s+[\w.-]+\s*(\(\s*\))?\s*\{?\s*$", "function es bash"),
                               (r"\$'", "$'...' es bash")):
                if re.search(pat, sin_cadenas, re.M):
                    aviso(f"scripts/{nombre}: posible bashismo ({razon})")
        elif texto.startswith("#!/usr/bin/env python3"):
            fd, tmp = tempfile.mkstemp()
            os.close(fd)
            try:
                py_compile.compile(ruta, cfile=tmp, doraise=True)
            except Exception as e:
                error(f"scripts/{nombre}: python invalido: {e}")
            finally:
                try:
                    os.unlink(tmp)
                except OSError:
                    pass


# ------------------------------------------------- referencias entregadas ---
# Comandos que la UI/sesión invoca y que no son un fichero de scripts/ pero se
# instalan desde este repo (compilados o generados por el instalador).
GENERADOS = {
    "salami-ui", "salami-ui-bin", "salami-ui-enviar", "salami-ajustes",
    "salami-encendido", "salami-vibra",
}
# Dependencias externas declaradas (ver README/docs/INSTALL): no se entregan en
# este repo, las instala el stack de sensores/camara.
EXTERNOS = {
    "salami-ssc-accel",
    # Lo instala el repo taller (salamid/salamid-instalar.sh); los scripts de
    # este repo son clientes que hablan con el helper root.
    "salami-ctl",
    # Lanzador Landlock opcional; lo instala el taller. Si falta, salami-apps
    # cae al lanzamiento sin sandbox.
    "salami-app-run",
}


def inventario_comandos():
    nombres = set(GENERADOS)
    carpeta = os.path.join(RAIZ, "scripts")
    for nombre in os.listdir(carpeta):
        nombres.add(nombre)
        if nombre.endswith(".sh") or nombre.endswith(".py"):
            nombres.add(nombre.rsplit(".", 1)[0])
    return nombres


def validar_referencias():
    entregados = inventario_comandos()
    texto_ext = (".sh", ".py", ".qml", ".cpp", ".h", ".c", ".md", ".config", ".conf", ".json", ".ini", ".css")
    for base, dirs, ficheros in os.walk(RAIZ):
        dirs[:] = [d for d in dirs if d not in (".git", "__pycache__", "capturas", "_artifacts")]
        for nombre in ficheros:
            ruta = os.path.join(base, nombre)
            rel = os.path.relpath(ruta, RAIZ)
            if rel == "SHA256SUMS" or nombre.endswith((".png", ".jpg", ".pdf", ".pyc")):
                continue
            if not (nombre.endswith(texto_ext) or rel.startswith("scripts/") or
                    rel in ("sway.config", "variantes/D-cristal/sway.config")):
                continue
            try:
                with open(ruta, encoding="utf-8", errors="replace") as f:
                    texto = f.read()
            except OSError:
                continue
            for m in re.finditer(r"/usr/local/bin/(salami-[A-Za-z0-9_-]+)", texto):
                cmd = m.group(1)
                if cmd not in entregados and cmd not in EXTERNOS:
                    error(f"{rel}: referencia a /usr/local/bin/{cmd} que no se entrega")
            # H-02: el puente ya no ejecuta cadenas de shell; si vuelve la API
            # vieja (puente.cmd/ejecutar/ejecutarAsync) se avisa como error.
            if rel.startswith("ajustes/") and nombre.endswith(".qml"):
                for viejo in ("puente.cmd(", "puente.ejecutar(", "puente.ejecutarAsync("):
                    if viejo in texto:
                        error(f"{rel}: usa la API vieja del puente {viejo[:-1]}; usar orden()/ordenSync()/ordenAsync()")
    main_cpp = os.path.join(RAIZ, "ajustes", "main.cpp")
    if os.path.exists(main_cpp):
        with open(main_cpp, encoding="utf-8") as f:
            if '"/bin/sh"' in f.read():
                error("ajustes/main.cpp: vuelve a aparecer /bin/sh en el puente")


# ------------------------------------------------------------------ main ---
def main():
    requeridos = [
        "sway.config", "lisgd.conf", "waybar/config", "waybar/style.css",
        "swaync/config.json", "swaync/style.css", "wofi/config",
        "wofi/config-busqueda", "wofi/style.css", "foot/foot.ini",
        "swaylock/config",
        "assets/fondo-salami.png", "assets/fondo-bloqueo.png",
    ]
    for r in requeridos:
        if not os.path.exists(os.path.join(RAIZ, r)):
            error(f"falta {r}")

    validar_jsonc(["waybar/config", "variantes/B-pulgar/waybar/config",
                   "variantes/C-lienzo/waybar/config"])
    esquema_ruta = os.path.join(RAIZ, "pruebas/configSchema-swaync-0.12.6.json")
    if os.path.exists(esquema_ruta):
        with open(esquema_ruta, encoding="utf-8") as f:
            esquema = json.load(f)
        validar_esquema_swaync("swaync/config.json", esquema)
        validar_esquema_swaync("variantes/B-pulgar/swaync/config.json", esquema)
        validar_esquema_swaync("variantes/C-lienzo/swaync/config.json", esquema)
    else:
        aviso("pruebas/configSchema-swaync-0.12.6.json no existe; se omite la validacion del esquema swaync")

    validar_lisgd("lisgd.conf")
    validar_lisgd("variantes/B-pulgar/lisgd.conf")
    validar_lisgd("variantes/C-lienzo/lisgd.conf")

    validar_css(["waybar/style.css", "variantes/B-pulgar/waybar/style.css",
                 "variantes/C-lienzo/waybar/style.css", "swaync/style.css",
                 "variantes/B-pulgar/swaync/style.css", "variantes/C-lienzo/swaync/style.css",
                 "wofi/style.css", "variantes/B-pulgar/wofi/style.css",
                 "variantes/C-lienzo/wofi/style.css"])
    validar_sway("sway.config")
    validar_foot("foot/foot.ini")
    validar_scripts()
    validar_referencias()

    # JSON de los config de wofi: no son JSON, se avisa si faltan claves
    for r in ("wofi/config", "wofi/config-busqueda"):
        if "columns=" not in leer(r):
            aviso(f"{r}: sin columns= (cuadricula)")

    print(f"Errores: {len(ERRORES)}  Avisos: {len(AVISOS)}")
    for e in ERRORES:
        print("  ERROR  " + e)
    for a in AVISOS:
        print("  aviso  " + a)
    return 1 if ERRORES else 0


if __name__ == "__main__":
    sys.exit(main())
