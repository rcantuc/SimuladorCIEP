#!/usr/bin/env bash
# franja-preview.sh — pone una franja de aviso en las páginas de una COPIA del sitio. La usa .github/workflows/preview.yml.
# Uso: franja-preview.sh <carpeta del sitio> <número de PR> <commit>
set -euo pipefail
sitio="$1"; pr="$2"; commit="$3"
[[ "$pr" =~ ^[0-9]+$ && "$commit" =~ ^[0-9a-f]{7}$ ]] || { echo "PR o commit con otra forma"; exit 2; }
export FRANJA="<div style=\"position:fixed;left:0;right:0;bottom:0;z-index:99999;background:#5319e7;color:#fff;font:14px/1.4 sans-serif;padding:6px 12px;text-align:center\">Avance del PR #$pr ($commit). No es la versión publicada. «Calcular» está apagado.</div>"
n=0
for f in index.php index-en.php plantilla-metodo.php; do
    perl -0pi -e 's/(<body\b[^>]*>)/$1$ENV{FRANJA}/' "$sitio/$f"
    grep -q 'No es la versión publicada' "$sitio/$f" || { echo "No pude poner la franja en $f"; exit 1; }
    n=$((n+1))
done
echo "Franja puesta en $n páginas"
