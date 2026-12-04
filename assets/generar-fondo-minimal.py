#!/usr/bin/env python3
"""Genera un fondo minimalista original para SALAMI (sin fotos ni material de terceros).

Salida:
  fondo-minimal-full.png   1080x2412, fondo del compositor y de las paginas a sangre
  fondo-minimal-ui.jpg      540x1206, fondo de las paginas QML (se oscurece en QML)
  fondo-minimal-bloqueo.png 1080x2412, fondo de swaylock (desenfocado y oscurecido)

Diseno: degradado vertical frio, dos halos radiales muy tenues (menta y ambar) y una
linea de arco fina; grano fino y vinneta. Todo procedural, numpy/PIL.
"""
import math
import random
from PIL import Image, ImageDraw, ImageFilter

W, H = 1080, 2412
MINT = (127, 230, 192)
AMBER = (232, 182, 76)


def _radial(W, H, cx, cy, rx, ry, color, strength):
    """Halo radial suave como capa RGB y mascara."""
    capa = Image.new("L", (W, H), 0)
    px = capa.load()
    for y in range(0, H, 2):
        dy = (y - cy) / ry
        for x in range(0, W, 2):
            dx = (x - cx) / rx
            d = math.sqrt(dx * dx + dy * dy)
            v = 0.0 if d >= 1.0 else (1.0 - d) ** 2
            px[x, y] = int(255 * v * strength)
            if x + 1 < W:
                px[x + 1, y] = px[x, y]
        if y + 1 < H:
            for x in range(W):
                px[x, y + 1] = px[x, y]
    capa = capa.filter(ImageFilter.GaussianBlur(90))
    return Image.new("RGB", (W, H), color), capa


def fondo_full():
    # 1) degradado vertical frio
    img = Image.new("RGB", (W, H), (0, 0, 0))
    px = img.load()
    top = (17, 20, 26)
    bot = (33, 39, 47)
    for y in range(H):
        t = y / (H - 1)
        r = int(top[0] + (bot[0] - top[0]) * t)
        g = int(top[1] + (bot[1] - top[1]) * t)
        b = int(top[2] + (bot[2] - top[2]) * t)
        for x in range(W):
            px[x, y] = (r, g, b)
    # 2) halos muy tenues: menta arriba-derecha, ambar abajo-izquierda
    for (cx, cy, rx, ry, color, k) in (
        (W * 0.92, H * 0.10, W * 0.95, H * 0.42, MINT, 0.38),
        (W * 0.06, H * 0.92, W * 0.90, H * 0.40, AMBER, 0.24),
    ):
        capa, mascara = _radial(W, H, cx, cy, rx, ry, color, k)
        img = Image.composite(Image.blend(img, capa, 0.55), img, mascara)
    # 3) arco fino (marca grafica, sin texto)
    capa = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(capa)
    cx, cy, radio = int(-0.18 * W), int(1.12 * H), int(1.45 * W)
    d.arc([cx - radio, cy - radio, cx + radio, cy + radio], start=278, end=352,
          fill=96, width=2)
    capa = capa.filter(ImageFilter.GaussianBlur(0.8))
    img = Image.composite(Image.new("RGB", (W, H), MINT), img, capa.point(lambda v: v // 3))
    # 4) grano fino
    rnd = random.Random(20261204)
    ruido = Image.new("L", (W // 2, H // 2))
    ruido.putdata([128 + rnd.randrange(-7, 8) for _ in range((W // 2) * (H // 2))])
    ruido = ruido.resize((W, H), Image.BILINEAR).filter(ImageFilter.GaussianBlur(0.6))
    img = Image.blend(img, Image.merge("RGB", (ruido, ruido, ruido)), 0.045)
    # 5) vinneta
    vin = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(vin)
    d.ellipse([-W * 0.30, -H * 0.12, W * 1.30, H * 1.12], fill=255)
    vin = vin.filter(ImageFilter.GaussianBlur(160))
    img = Image.composite(img, Image.new("RGB", (W, H), (7, 8, 11)), vin)
    return img


def main():
    full = fondo_full()
    full.save("assets/fondo-salami.png", optimize=True)
    # variante UI: mitad de resolucion y algo mas clara, porque las paginas QML
    # ponen encima un velo oscuro (~70 %). Asi el degradado sigue viendose.
    ui = full.resize((540, 1206), Image.LANCZOS)
    ui = ui.point(lambda v: min(255, int(v * 1.45 + 8)))
    ui.save("variantes/D-cristal/assets/fondo-ui.jpg", quality=84, optimize=True)
    # fondo del compositor y de las paginas a sangre (mismo diseno, a resolucion nativa)
    full.save("variantes/D-cristal/assets/fondo-foto.jpg", quality=88, optimize=True)
    # bloqueo: desenfocado y oscurecido
    blo = full.filter(ImageFilter.GaussianBlur(9))
    blo = Image.eval(blo, lambda v: int(v * 0.55))
    blo.save("assets/fondo-bloqueo.png", optimize=True)
    print("fondo minimalista generado")


if __name__ == "__main__":
    main()
