#!/bin/sh
# validar.sh: valida el prototipo en el host, sin tocar el movil.
set -u
cd "$(dirname "$0")" || exit 1
echo "== validacion estructural"
python3 validar.py || exit 1
echo
echo "== scripts ejecutables (solo comprueba; no cambia modos)"
for f in scripts/*; do
    [ -f "$f" ] || continue
    [ -x "$f" ] || echo "aviso: no ejecutable: $f"
done
echo
echo "OK: prototipo listo para copiar (no se ha tocado el movil)"
