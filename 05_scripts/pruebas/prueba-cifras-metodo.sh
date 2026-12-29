#!/usr/bin/env bash
# prueba-cifras-metodo.sh — las cifras marcadas en los textos para personas de /metodo son las de los archivos de Stata,
# y fuera de marcas no queda ningún número que no sea año, código, sección o versión.
# Sin Stata. Corre cifras-metodo.py --check y sus controles negativos: una prueba que no puede fallar no prueba nada.
#   1) el texto tal como está: debe pasar;
#   2) control negativo: un dígito cambiado dentro de una marca debe fallar;
#   3) control negativo: una marca con un nombre que no existe debe fallar;
#   4) control negativo: un número escrito a mano, fuera de marcas, debe fallar, y solo por eso.
# Uso: bash 05_scripts/pruebas/prueba-cifras-metodo.sh   (desde cualquier carpeta)
set -u
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GUION="$RAIZ/05_scripts/publicar/cifras-metodo.py"
TEXTO="02_documentacion/1_como-calcula/1_hogares.md"
fallos=0; casos=0
ok()    { echo "OK     $1"; casos=$((casos + 1)); }
fallo() { echo "FALLO  $1"; casos=$((casos + 1)); fallos=$((fallos + 1)); }

if python3 -I "$GUION" --check; then ok "las marcas traen el valor del archivo de Stata y no hay números fuera de marcas"; else fallo "cifras-metodo.py --check sobre el repo"; fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
copia() {   # copia mínima del repo: el texto y los fixtures que lee el guion
    rm -rf "$TMP/r"; mkdir -p "$TMP/r/$(dirname "$TEXTO")" "$TMP/r/05_scripts/pruebas"
    cp "$RAIZ/$TEXTO" "$TMP/r/$TEXTO"
    cp -R "$RAIZ/05_scripts/pruebas/fixtures" "$TMP/r/05_scripts/pruebas/fixtures"
}

copia
python3 -I - "$TMP/r/$TEXTO" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
m = re.search(r'(<!--c:PIB-->)([^<]*)(<!--/c-->)', s)
v = m.group(2); d = v[-1]; v2 = v[:-1] + ('0' if d != '0' else '1')
open(p, 'w', encoding='utf-8').write(s[:m.start()] + m.group(1) + v2 + m.group(3) + s[m.end():])
PY
if python3 -I "$GUION" --check --raiz "$TMP/r" >"$TMP/neg1.txt" 2>&1; then fallo "control negativo: un dígito cambiado NO hizo fallar la prueba"
elif grep -q "«PIB» dice" "$TMP/neg1.txt"; then ok "control negativo: un dígito cambiado en una marca hace fallar la prueba"
else fallo "control negativo: falló, pero no por la cifra cambiada"; cat "$TMP/neg1.txt"; fi

copia
python3 -I - "$TMP/r/$TEXTO" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
open(p, 'w', encoding='utf-8').write(s.replace('<!--c:PIB-->', '<!--c:NoExiste-->', 1))
PY
if python3 -I "$GUION" --check --raiz "$TMP/r" >"$TMP/neg2.txt" 2>&1; then fallo "control negativo: una marca desconocida NO hizo fallar la prueba"
elif grep -q "«NoExiste» no está en CIFRAS" "$TMP/neg2.txt"; then ok "control negativo: una marca con nombre desconocido hace fallar la prueba"
else fallo "control negativo: falló, pero no por la marca desconocida"; cat "$TMP/neg2.txt"; fi

copia
python3 -I - "$TMP/r/$TEXTO" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
open(p, 'w', encoding='utf-8').write(s.rstrip('\n') + '\n\nUna cifra escrita a mano: 12.5 %.\n')
PY
if python3 -I "$GUION" --check --raiz "$TMP/r" >"$TMP/neg3.txt" 2>&1; then fallo "control negativo: un número fuera de marcas NO hizo fallar la prueba"
elif grep -q "«12.5» es un número fuera de marcas" "$TMP/neg3.txt" && [ "$(grep -c '^FALLO' "$TMP/neg3.txt")" -eq 1 ]; then ok "control negativo: un número fuera de marcas hace fallar la prueba, y solo por eso"
else fallo "control negativo: falló, pero no solo por el número fuera de marcas"; cat "$TMP/neg3.txt"; fi

if [ "$fallos" -eq 0 ]; then echo "RESULTADO: cifras de /metodo OK ($casos casos corridos, 0 fallos)"; else echo "RESULTADO: $fallos fallo(s) en las cifras de /metodo ($casos casos corridos)"; exit 1; fi
