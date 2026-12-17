#!/usr/bin/env python3
"""Maquetas del prototipo SALAMI 2026-12-02 (1080x2412 px = 432x965 dp a 2.5x).

No son capturas del movil: son renders del diseno propuesto con las mismas
tokens (paleta, tamanos, tipografia) que los ficheros de configuracion.
Sirven para comparar variantes antes de instalar nada.
"""
import os
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1080, 2412
S = 2.5

FNOTO = "/usr/share/fonts/noto/NotoSans-{}.ttf"
FDEJA = "/usr/share/fonts/TTF/DejaVuSans.ttf"


def dp(v):
    return int(round(v * S))


def fnt(size, peso="Regular"):
    ruta = FNOTO.format(peso)
    if not os.path.exists(ruta):
        ruta = FNOTO.format("Regular")
    return ImageFont.truetype(ruta, dp(size))


def glifo(size):
    return ImageFont.truetype(FDEJA, dp(size))


FONDO = (11, 12, 16)
SUP = (22, 25, 34)
SUP2 = (32, 36, 48)
TEXTO = (236, 233, 226)
TEXTO2 = (185, 182, 174)
TEXTO3 = (143, 143, 154)
LINEA = (38, 41, 50)
AMBAR = (232, 182, 76)
SALVIA = (168, 216, 185)
AZUL = (155, 184, 255)
VERDE = (123, 209, 168)
ROJO = (224, 108, 90)
ACENTOS = {"A": AMBAR, "B": SALVIA, "C": AZUL}


def base(fondo="fondo-salami.png"):
    img = Image.open(os.path.join(RAIZ, "assets", fondo)).convert("RGBA")
    if img.size != (W, H):
        img = img.resize((W, H), Image.Resampling.LANCZOS)
    return img


def rect(img, caja, radio, color):
    """Rectangulo redondeado con alfa real (compone sobre RGBA)."""
    x0, y0, x1, y1 = [int(v) for v in caja]
    w, h = max(1, x1 - x0), max(1, y1 - y0)
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    r = min(radio, w // 2, h // 2)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=color)
    img.alpha_composite(ov, (x0, y0))


def txt(img, xy, s, font, color, anchor="la"):
    # dibuja sobre capa local para respetar el alfa si lo hay
    x, y = [int(v) for v in xy]
    caja = img.getbbox() or (0, 0, W, H)
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(ov).text((x, y), s, font=font, fill=color, anchor=anchor)
    img.alpha_composite(ov, (0, 0))


def texto_ancho(s, font):
    return font.getlength(s)


def capsula_a(img, acento=AMBAR):
    alto = dp(44)
    y0 = H - alto
    pildoras = [("21:07", fnt(16, "Medium"), 92, TEXTO),
                ("84 %", fnt(13), 70, TEXTO2),
                ("···", fnt(19), 44, acento)]
    ancho = sum(p[2] for p in pildoras) + dp(3) * (len(pildoras) - 1)
    x = (W - dp(ancho)) // 2
    for texto, font, ancho_dp, color in pildoras:
        rect(img, (x, y0 + dp(8), x + dp(ancho_dp), y0 + dp(8) + dp(28)),
             dp(14), (13, 15, 20, 224))
        txt(img, (x + dp(ancho_dp / 2), y0 + dp(8) + dp(14)), texto, font,
            color + (255,), anchor="mm")
        x += dp(ancho_dp) + dp(3)


def dock_b(img):
    alto = dp(64)
    y0 = H - alto
    rect(img, (0, y0, W, H), 0, (12, 14, 18, 240))
    rect(img, (0, y0, W, y0 + dp(1)), 0, (38, 41, 50, 255))
    txt(img, (dp(14), y0 + dp(30)), "21:07", fnt(13), SALVIA + (255,), anchor="lm")
    txt(img, (W - dp(14), y0 + dp(30)), "84 %", fnt(12), TEXTO2 + (255,), anchor="rm")
    destinos = ["Atrás", "Inicio", "Apps", "Panel", "Ventanas"]
    ancho, sep = dp(58), dp(2)
    total = len(destinos) * ancho + (len(destinos) - 1) * sep
    x = (W - total) // 2
    for i, d in enumerate(destinos):
        destacado = d in ("Apps", "Panel")
        relleno = (27, 36, 31, 255) if destacado else (22, 25, 34, 255)
        borde = (168, 216, 185, 115) if destacado else (236, 233, 226, 15)
        rect(img, (x, y0 + dp(9), x + ancho, y0 + dp(55)), dp(16), relleno)
        rect(img, (x, y0 + dp(9), x + ancho, y0 + dp(55)), dp(16), borde)
        color = SALVIA if destacado else (228, 225, 218)
        tam = 10.5 if d == "Ventanas" else 11.5
        txt(img, (x + ancho // 2, y0 + dp(32)), d, fnt(tam),
            color + (255,), anchor="mm")
        x += ancho + sep


def pulso_c(img, acento=AZUL):
    ancho, alto = dp(56), dp(3)
    rect(img, ((W - ancho) // 2, H - dp(13), (W + ancho) // 2, H - dp(13) + alto),
         dp(2), acento + (255,))


def hoja(img, alto_dp, radio_dp=26, color=(12, 14, 19, 248)):
    y0 = H - dp(alto_dp)
    rect(img, (-dp(2), y0, W + dp(2), H + dp(60)), dp(radio_dp), color)
    rect(img, (0, y0, W, y0 + dp(1)), 0, (236, 233, 226, 16))
    return y0


def rejilla_apps(img, acento=AMBAR, alto_dp=520):
    y0 = hoja(img, alto_dp)
    margen = dp(18)
    sep = dp(10)
    cols = 3
    ancho = (W - 2 * margen - (cols - 1) * sep) // cols
    alto = dp(88)
    apps = [
        (">_", "Foot", AMBAR),
        ("◍", "Web", (120, 160, 235)),
        ("▤", "Archivos", VERDE),
        ("✎", "Notas", (125, 205, 200)),
        ("▶", "Media", (180, 150, 235)),
        ("⚙", "Ajustes", TEXTO3),
    ]
    for i, (g, nombre, tono) in enumerate(apps):
        fila, col = divmod(i, cols)
        x = margen + col * (ancho + sep)
        y = y0 + dp(22) + fila * (alto + sep)
        rect(img, (x, y, x + ancho, y + alto), dp(18), (22, 25, 34, 255))
        rect(img, (x, y, x + ancho, y + alto), dp(18), (236, 233, 226, 14))
        # icono: cuadro tintado + glifo
        lado = dp(44)
        ix, iy = x + dp(12), y + (alto - lado) // 2
        tono_rgba = tono + (48,)
        rect(img, (ix, iy, ix + lado, iy + lado), dp(13), tono_rgba)
        txt(img, (ix + lado // 2, iy + lado // 2), g, glifo(20),
            tono + (255,), anchor="mm")
        txt(img, (ix + lado + dp(12), y + alto // 2), nombre, fnt(12.5),
            TEXTO + (255,), anchor="lm")


def panel(img, alto_dp, acento):
    y0 = hoja(img, alto_dp)
    txt(img, (dp(22), y0 + dp(34)), "Panel", fnt(20, "Bold"), TEXTO + (255,), anchor="lm")
    rect(img, (W - dp(96), y0 + dp(18), W - dp(20), y0 + dp(50)), dp(16),
         (236, 233, 226, 16))
    txt(img, (W - dp(58), y0 + dp(34)), "Limpiar", fnt(11), TEXTO2 + (255,), anchor="mm")

    botones = ["Brillo −", "Brillo +", "Vol −", "Vol +",
               "WiFi", "Bluetooth", "Teclado", "Rotar",
               "Apps", "Captura", "Bloquear", "Energía"]
    margen = dp(16)
    sep = dp(8)
    cols = 4
    ancho = (W - 2 * margen - (cols - 1) * sep) // cols
    alto = dp(52)
    y = y0 + dp(64)
    for i, etiqueta in enumerate(botones):
        fila, col = divmod(i, cols)
        x = margen + col * (ancho + sep)
        yy = y + fila * (alto + sep)
        destacado = etiqueta in ("Brillo +", "WiFi")
        relleno = (acento[0] // 5 + 10, acento[1] // 5 + 8, acento[2] // 5 + 6, 255) if destacado else (22, 25, 34, 255)
        rect(img, (x, yy, x + ancho, yy + alto), dp(16), relleno)
        rect(img, (x, yy, x + ancho, yy + alto), dp(16), (236, 233, 226, 14))
        if destacado:
            rect(img, (x, yy, x + ancho, yy + alto), dp(16), acento + (60,))
        txt(img, (x + ancho // 2, yy + alto // 2), etiqueta, fnt(11.5),
            TEXTO + (255,), anchor="mm")

    # notificaciones de ejemplo
    ynotif = y + 3 * (alto + sep) + dp(14)
    avisos = [
        ("foot", "Compilacion terminada", "make -j8: 0 errores, 128 avisos", "ahora"),
        ("Web", "Pagina cargada", "linux-mobile.org — 1,2 s", "hace 2 min"),
    ]
    for app, resumen, cuerpo, cuando in avisos:
        alto_n = dp(78)
        rect(img, (margen, ynotif, W - margen, ynotif + alto_n), dp(18), SUP + (255,))
        rect(img, (margen, ynotif, W - margen, ynotif + alto_n), dp(18), (236, 233, 226, 12))
        txt(img, (margen + dp(16), ynotif + dp(20)), app, fnt(10), acento + (255,), anchor="lm")
        txt(img, (margen + dp(16), ynotif + dp(40)), resumen, fnt(13.5, "Bold"), TEXTO + (255,), anchor="lm")
        txt(img, (margen + dp(16), ynotif + dp(60)), cuerpo, fnt(11), TEXTO2 + (255,), anchor="lm")
        txt(img, (W - margen - dp(14), ynotif + dp(20)), cuando, fnt(9.5), TEXTO3 + (255,), anchor="rm")
        ynotif += alto_n + dp(10)


def bloqueo():
    img = base("fondo-bloqueo.png")
    d = ImageDraw.Draw(img)
    cx, cy = W // 2, int(H * 0.50)
    r = dp(76)
    grosor = dp(5)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(15, 17, 22, 232), width=grosor)
    # anillo exterior tenue + arco de acento (estado de espera)
    r2 = r + dp(10)
    d.ellipse([cx - r2, cy - r2, cx + r2, cy + r2], outline=(58, 63, 75, 255), width=dp(1))
    d.arc([cx - r2, cy - r2, cx + r2, cy + r2], start=205, end=290,
          fill=(232, 182, 76, 255), width=dp(2))
    # marcas de teclado (puntos del PIN) discretas
    for i in range(4):
        x = cx - dp(30) + i * dp(20)
        d.ellipse([x - dp(1.5), cy - dp(1.5), x + dp(1.5), cy + dp(1.5)],
                  fill=(143, 143, 154, 255))
    return img


def comparativa():
    imgs = []
    for v in ("A", "B", "C"):
        im = Image.open(os.path.join(RAIZ, "capturas", f"{v}-inicio.png"))
        imgs.append(im.convert("RGBA").resize((540, 1206), Image.Resampling.LANCZOS))
    ancho = 3 * 540 + 4 * 45
    alto = 1206 + 320
    lienzo = Image.new("RGBA", (ancho, alto), (6, 7, 10, 255))
    d = ImageDraw.Draw(lienzo)
    f_tit = fnt(20, "Bold")
    f_sub = fnt(10)
    d.text((45, 40), "SALAMI · prototipo de interfaz 2026-12-02", font=f_tit, fill=(236, 233, 226, 255),
           anchor="lm")
    d.text((45, 90), "Tres modelos de una mano sobre Sway + waybar + swaync + wofi (432x965 dp)",
           font=f_sub, fill=(143, 143, 154, 255), anchor="lm")
    nombres = [
        ("A · Canto", "gesto primero, capsula de estado"),
        ("B · Pulgar", "dock de 5 destinos, todo a un toque"),
        ("C · Lienzo", "cero cromo, pulso de 3 px"),
    ]
    for i, im in enumerate(imgs):
        x = 45 + i * (540 + 45)
        lienzo.alpha_composite(im, (x, 130))
        d.rectangle([x, 130, x + 539, 130 + 1205], outline=(38, 41, 50, 255), width=2)
        d.text((x, 1372), nombres[i][0], font=fnt(14, "Bold"), fill=(236, 233, 226, 255),
               anchor="lm")
        d.text((x, 1412), nombres[i][1], font=f_sub, fill=(143, 143, 154, 255), anchor="lm")
        d.text((x, 1446), "maqueta · no es captura del movil", font=fnt(8.5),
               fill=(110, 110, 122, 255), anchor="lm")
    return lienzo


def main():
    destino = os.path.join(RAIZ, "capturas")
    os.makedirs(destino, exist_ok=True)
    for v in ("A", "B", "C"):
        acento = ACENTOS[v]
        # inicio
        img = base()
        if v == "A":
            capsula_a(img, acento)
        elif v == "B":
            dock_b(img)
        else:
            pulso_c(img, acento)
        img.convert("RGB").save(os.path.join(destino, f"{v}-inicio.png"))
        # apps (el mismo lanzador en las tres variantes)
        img = base()
        rejilla_apps(img, acento)
        img.convert("RGB").save(os.path.join(destino, f"{v}-apps.png"))
        # panel
        alto = {"A": 620, "B": 700, "C": 660}[v]
        img = base()
        rect(img, (0, 0, W, H), 0, (4, 5, 8, 140))
        panel(img, alto, acento)
        img.convert("RGB").save(os.path.join(destino, f"{v}-panel.png"))
        # bloqueo (mismo tema en las tres; acento ambar del sistema)
        bloqueo().convert("RGB").save(os.path.join(destino, f"{v}-bloqueo.png"))
    comparativa().convert("RGB").save(os.path.join(destino, "comparativa.png"))
    print("maquetas:", sorted(os.listdir(destino)))


if __name__ == "__main__":
    main()
