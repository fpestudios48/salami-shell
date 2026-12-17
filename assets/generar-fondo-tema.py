#!/usr/bin/env python3
"""Genera las variantes de fondo-ui.png para los temas (turquesa, rojo, fucsia).

Mismo algoritmo que generar-fondo-minimal.py, parametrizando el color del halo
superior y del arco. Los tres focos de luz (arriba-derecha, abajo-derecha y
abajo-izquierda) usan el acento del tema; antes el de abajo-izquierda era ambar
fijo y se veia verdoso en los temas frios. Salida:
variantes/D-cristal/assets/tema/fondo-<color>.png (1080x2412).
"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1080, 2412
SS = 4
TEMAS = {
    'turquesa': (127.0, 230.0, 192.0),
    'rojo': (255.0, 138.0, 138.0),
    'fucsia': (233.0, 166.0, 255.0),
}

def malla():
    y = np.arange(H, dtype=np.float32)[:, None]
    x = np.arange(W, dtype=np.float32)[None, :]
    return y, x

def halo(base, x, y, cx, cy, rx, ry, color, fuerza):
    dx = (x - cx) / rx
    dy = (y - cy) / ry
    d = np.sqrt(dx * dx + dy * dy)
    a = np.clip(1.0 - d, 0.0, 1.0)
    a = a * a * fuerza
    for i in range(3):
        base[..., i] = base[..., i] * (1.0 - a) + color[i] * a

def fondo(acento):
    y, x = malla()
    t = np.broadcast_to(y / (H - 1), (H, W)).astype(np.float32)
    ini = np.array([20.0, 24.0, 31.0], np.float32)
    fin = np.array([38.0, 46.0, 57.0], np.float32)
    img = ini[None, None, :] + (fin - ini)[None, None, :] * t[..., None]
    halo(img, x, y, W * 0.92, H * 0.10, W * 1.05, H * 0.48, acento, 0.62)
    halo(img, x, y, W * 0.10, H * 0.94, W * 0.95, H * 0.42, acento, 0.20)
    halo(img, x, y, W * 0.86, H * 0.66, W * 0.75, H * 0.34, acento, 0.30)
    capa = Image.new('L', (W * SS, H * SS), 0)
    d = ImageDraw.Draw(capa)
    cx, cy, radio = int(-0.18 * W * SS), int(1.12 * H * SS), int(1.45 * W * SS)
    d.arc([cx - radio, cy - radio, cx + radio, cy + radio], start=278, end=352, fill=255, width=2 * SS)
    capa = capa.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6))
    mascara = np.asarray(capa, np.float32) / 255.0 * 0.50
    color = np.array(acento, np.float32)
    img = img * (1.0 - mascara[..., None]) + color[None, None, :] * mascara[..., None]
    dxv = (x - W / 2) / (W * 0.78)
    dyv = (y - H / 2) / (H * 0.62)
    dv = np.sqrt(dxv * dxv + dyv * dyv)
    vin = np.clip(dv - 0.55, 0.0, 1.0) ** 2
    img = img * (1.0 - 0.30 * vin[..., None]) + np.array([7.0, 8.0, 11.0])[None, None, :] * (0.30 * vin[..., None])
    rng = np.random.default_rng(20261204)
    img = img + rng.uniform(-0.5, 0.5, img.shape).astype(np.float32)
    img = np.clip(img, 0.0, 255.0)
    full = Image.fromarray(np.round(img).astype(np.uint8), 'RGB')
    return Image.fromarray(np.clip(np.asarray(full, np.float32) * 1.30 + 4.0, 0, 255).astype(np.uint8), 'RGB')

def main():
    por_defecto = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                               '..', 'variantes', 'D-cristal', 'assets', 'tema')
    out = sys.argv[1] if len(sys.argv) > 1 else por_defecto
    os.makedirs(out, exist_ok=True)
    for nombre, acento in TEMAS.items():
        ruta = os.path.join(out, 'fondo-%s.png' % nombre)
        fondo(acento).save(ruta, optimize=True)
        print(ruta)

if __name__ == '__main__':
    main()
