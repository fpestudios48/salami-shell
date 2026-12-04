#!/usr/bin/env python3
"""Genera fondos minimalistas originales para SALAMI (sin material de terceros).

Se calcula todo en coma flotante a resolucion nativa y se cuantiza con dithering
de +-0,5 LSB para que el degradado no muestre bandas ni bloques de tono. El arco
se dibuja a 4x y se baja con filtro; no hay grano visible.

Salida (todas a resolucion nativa 1080x2412 salvo la variante UI, tambien nativa):
  assets/fondo-salami.png                        fondo del compositor (PNG)
  assets/fondo-bloqueo.png                       bloqueo (desenfocado, PNG)
  variantes/D-cristal/assets/fondo-foto.jpg      fondo a sangre (JPEG 4:4:4)
  variantes/D-cristal/assets/fondo-ui.png        fondo QML, mas claro (PNG)
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1080, 2412
SS = 4  # supermuestreo del arco


def _malla():
    y = np.arange(H, dtype=np.float32)[:, None]
    x = np.arange(W, dtype=np.float32)[None, :]
    return y, x


def _halo(base, x, y, cx, cy, rx, ry, color, fuerza):
    dx = (x - cx) / rx
    dy = (y - cy) / ry
    d = np.sqrt(dx * dx + dy * dy)
    a = np.clip(1.0 - d, 0.0, 1.0)
    a = a * a * fuerza
    for i in range(3):
        base[..., i] = base[..., i] * (1.0 - a) + color[i] * a


def fondo_full():
    y, x = _malla()
    t = np.broadcast_to(y / (H - 1), (H, W)).astype(np.float32)
    ini = np.array([17.0, 20.0, 26.0], np.float32)
    fin = np.array([33.0, 39.0, 47.0], np.float32)
    img = ini[None, None, :] + (fin - ini)[None, None, :] * t[..., None]
    # halos muy suaves (menta arriba-derecha, ambar abajo-izquierda)
    _halo(img, x, y, W * 0.92, H * 0.10, W * 0.95, H * 0.42,
          (127.0, 230.0, 192.0), 0.34)
    _halo(img, x, y, W * 0.06, H * 0.92, W * 0.90, H * 0.40,
          (232.0, 182.0, 76.0), 0.20)
    # arco fino, dibujado a 4x para no salir a bloques
    capa = Image.new("L", (W * SS, H * SS), 0)
    d = ImageDraw.Draw(capa)
    cx, cy, radio = int(-0.18 * W * SS), int(1.12 * H * SS), int(1.45 * W * SS)
    d.arc([cx - radio, cy - radio, cx + radio, cy + radio], start=278, end=352,
          fill=255, width=2 * SS)
    capa = capa.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6))
    mascara = np.asarray(capa, np.float32) / 255.0 * 0.34
    verde = np.array([127.0, 230.0, 192.0], np.float32)
    img = img * (1.0 - mascara[..., None]) + verde[None, None, :] * mascara[..., None]
    # vineta suave
    dxv = (x - W / 2) / (W * 0.78)
    dyv = (y - H / 2) / (H * 0.62)
    dv = np.sqrt(dxv * dxv + dyv * dyv)
    vin = np.clip(dv - 0.55, 0.0, 1.0) ** 2
    img = img * (1.0 - 0.30 * vin[..., None]) + np.array([7.0, 8.0, 11.0])[None, None, :] * (0.30 * vin[..., None])
    # dithering de +-0,5 LSB: rompe las bandas sin grano perceptible
    rng = np.random.default_rng(20261204)
    img = img + rng.uniform(-0.5, 0.5, img.shape).astype(np.float32)
    img = np.clip(img, 0.0, 255.0)
    return Image.fromarray(np.round(img).astype(np.uint8), "RGB")


def main():
    full = fondo_full()
    full.save("assets/fondo-salami.png", optimize=True)
    full.save("variantes/D-cristal/assets/fondo-foto.jpg", quality=95, subsampling=0, optimize=True)
    # variante QML: algo mas clara (las paginas ponen un velo oscuro del ~70 %)
    ui = Image.fromarray(np.clip(np.asarray(full, np.float32) * 1.42 + 6.0, 0, 255).astype(np.uint8), "RGB")
    ui.save("variantes/D-cristal/assets/fondo-ui.png", optimize=True)
    bloqueo = full.filter(ImageFilter.GaussianBlur(10))
    bloqueo = Image.fromarray(np.clip(np.asarray(bloqueo, np.float32) * 0.55, 0, 255).astype(np.uint8), "RGB")
    bloqueo.save("assets/fondo-bloqueo.png", optimize=True)
    print("fondos generados a resolucion nativa con dithering")


if __name__ == "__main__":
    main()
