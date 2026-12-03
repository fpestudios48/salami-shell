#!/bin/sh
# validar.sh: valida el prototipo en el host, sin tocar el movil.
set -u
cd "$(dirname "$0")" || exit 1
echo "== validacion estructural"
python3 validar.py || exit 1
echo
echo "== scripts ejecutables"
for f in scripts/*; do
    [ -f "$f" ] || continue
    chmod +x "$f" 2>/dev/null
    case "$f" in
        *.py) ;;
    esac
done
ls -l scripts | head -3
echo
echo "OK: prototipo listo para copiar (no se ha tocado el movil)"
