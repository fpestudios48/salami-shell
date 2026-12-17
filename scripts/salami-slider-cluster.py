#!/usr/bin/env python3
"""Agrupa las muestras de /home/slider.log y escribe los umbrales del slider.

Uso: salami-slider-cluster.py [--aplicar]
Imprime los grupos y, con --aplicar, escribe /home/salami/.config/salami/slider.conf
y reinicia el daemon (el supervisor lo relanza con el mapeo nuevo).
"""
import os
import re
import sys
import time
LOG = '/home/slider.log'
CONF = '/home/salami/.config/salami/slider.conf'
SEP_MIN = 12

def muestras():
    vals = []
    if not os.path.exists(LOG):
        return vals
    for line in open(LOG):
        m = re.search(r'd=(-?\d+)', line)
        if m:
            vals.append(int(m.group(1)))
    return vals

def grupos(vals, n=3):
    vals = sorted(vals)
    gaps = [(vals[i+1]-vals[i], i) for i in range(len(vals)-1)]
    gaps.sort(reverse=True)
    buenos = [g for g in gaps if g[0] >= SEP_MIN]
    if len(buenos) < n-1:
        return []
    cortes = sorted(i for _, i in buenos[:n-1])
    out, ini = [], 0
    for c in cortes:
        out.append(vals[ini:c+1]); ini = c+1
    out.append(vals[ini:])
    return [g for g in out if g]

def main():
    aplicar = '--sin-aplicar' not in sys.argv
    vals = muestras()
    if len(vals) < 10:
        print('pocas muestras (%d): mueve el slider con el daemon activo' % len(vals))
        return 1
    gs = grupos(vals)
    print('grupos: %d' % len(gs))
    centros = []
    for g in gs:
        print('  n=%4d  d: %4d..%4d  centro=%6.1f' % (len(g), g[0], g[-1], sum(g)/len(g)))
        centros.append(sum(g)/len(g))
    if len(gs) < 3 or any(len(g) < 5 for g in gs):
        print('faltan posiciones: necesito 3 grupos separados (>=%d) y con >=5 muestras' % SEP_MIN)
        return 2
    centros.sort()
    down_diff = int(round((centros[0]+centros[1])/2))
    up_diff = int(round((centros[1]+centros[2])/2))
    print('down_diff=%d up_diff=%d' % (down_diff, up_diff))
    if aplicar:
        os.makedirs(os.path.dirname(CONF), exist_ok=True)
        open(CONF, 'w').write('down_diff=%d\nup_diff=%d\n' % (down_diff, up_diff))
        os.system("pkill -f '^/home/salami-slider' 2>/dev/null")
        time.sleep(1)
        if not os.popen("pgrep -f '^/home/salami-slider'").read().strip():
            os.system('setsid /usr/local/bin/salami-slider-supervise </dev/null >/dev/null 2>&1 &')
        print('escrito %s y daemon reiniciado' % CONF)
    return 0

if __name__ == '__main__':
    sys.exit(main())
