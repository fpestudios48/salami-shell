#!/usr/bin/env python3
"""Genera el fondo del prototipo (1080x2412) y la version para bloqueo."""
import math, random
from PIL import Image, ImageDraw, ImageFilter

W, H = 1080, 2412

def fondo():
    img = Image.new('RGB', (W, H), (11, 12, 16))
    px = img.load()
    # gradiente vertical muy suave + halo calido abajo a la derecha
    for y in range(H):
        t = y / H
        for x in range(0, W, 3):
            dx = (x - W * 0.78) / (W * 0.9)
            dy = (y - H * 0.80) / (H * 0.55)
            d = math.sqrt(dx * dx + dy * dy)
            glow = max(0.0, 1.0 - d)
            glow = glow * glow * 0.55
            r = int(13 + 20 * t + 88 * glow)
            g = int(14 + 16 * t + 56 * glow)
            b = int(18 + 12 * t + 16 * glow)
            c = (min(r, 255), min(g, 255), min(b, 255))
            px[x, y] = c
            if x + 1 < W: px[x + 1, y] = c
            if x + 2 < W: px[x + 2, y] = c
    # arcos minerales tenues (marca salami)
    capa = Image.new('L', (W, H), 0)
    dib = ImageDraw.Draw(capa)
    cx, cy = int(-0.12 * W), int(1.06 * H)
    for i, r in enumerate((760, 940, 1120, 1320)):
        grosor = 2 if i % 2 == 0 else 1
        dib.arc([cx - r, cy - r, cx + r, cy + r], start=279, end=352, fill=58 - i * 9, width=grosor)
    capa = capa.filter(ImageFilter.GaussianBlur(1.2))
    calido = Image.new('RGB', (W, H), (232, 182, 76))
    img = Image.composite(calido, img, capa)
    # grano fino (resolucion completa y desenfocado: evita bandas)
    rnd = random.Random(20261202)
    ruido = Image.new('L', (W, H))
    ruido.putdata([128 + rnd.randrange(-9, 10) for _ in range(W * H)])
    ruido = ruido.filter(ImageFilter.GaussianBlur(0.7))
    img = Image.blend(img, Image.merge('RGB', (ruido, ruido, ruido)), 0.06)
    # vignette suave para que los bordes no compitan con la UI
    vin = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(vin)
    d.ellipse([-W * 0.25, -H * 0.10, W * 1.25, H * 1.10], fill=255)
    vin = vin.filter(ImageFilter.GaussianBlur(150))
    img = Image.composite(img, Image.new('RGB', (W, H), (7, 8, 11)), vin)
    return img

def bloqueo(img):
    b = img.filter(ImageFilter.GaussianBlur(7))
    b = Image.eval(b, lambda v: int(v * 0.62))
    # sello tipografico (swaylock 1.8 no dibuja reloj; la marca va en la imagen)
    d = ImageDraw.Draw(b)
    try:
        from PIL import ImageFont
        f1 = ImageFont.truetype("/usr/share/fonts/noto/NotoSans-Regular.ttf", 34)
        f2 = ImageFont.truetype("/usr/share/fonts/noto/NotoSans-Regular.ttf", 20)
        texto = "s a l a m i"
        ancho = d.textlength(texto, font=f1)
        d.text(((W - ancho) / 2, H - 210), texto, font=f1, fill=(236, 233, 226, 66))
        sub = "Alpine Linux · mainline 7.3 · OnePlus 11"
        ancho2 = d.textlength(sub, font=f2)
        d.text(((W - ancho2) / 2, H - 150), sub, font=f2, fill=(236, 233, 226, 34))
    except Exception:
        pass
    vin = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(vin)
    d.ellipse([-W * 0.35, -H * 0.15, W * 1.35, H * 1.15], fill=255)
    vin = vin.filter(ImageFilter.GaussianBlur(240))
    negro = Image.new('RGB', (W, H), (5, 6, 9))
    return Image.composite(b, negro, vin)

if __name__ == '__main__':
    f = fondo()
    f.save('fondo-salami.png', optimize=True)
    bloqueo(f).save('fondo-bloqueo.png', optimize=True)
    print('ok', f.size)