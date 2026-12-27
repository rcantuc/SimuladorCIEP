#!/usr/bin/env bash
# preparar-preview.sh — deja listo el preview del sitio. Lo corre Ricardo UNA vez, desde la terminal de la Mac.
# Uso: bash preparar-preview.sh        (preview-servidor.sh debe estar en la misma carpeta)
#
# Hace: crea una llave SSH nueva que solo puede escribir en /var/www/preview; prepara el servidor (pide la
# contraseña de sudo y la que quieras para la página); guarda la llave en los secretos de GitHub, y comprueba.
# No toca la versión publicada. Runbook: 02_governance/runbook-deploys-ciep.md §17.
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
AQUI="$(cd "$(dirname "$0")" && pwd)"
ADMIN="${VPS_USER:-ciepmx}"; HOST="${VPS_HOST:-66.179.250.191}"
REPO="rcantuc/SimuladorCIEP"; URL="https://simuladorfiscal.ciep.mx"

alto() { echo "ALTO: $*" >&2; exit 1; }
[[ -f "$AQUI/preview-servidor.sh" ]] || alto "falta preview-servidor.sh junto a este archivo."
gh auth status >/dev/null 2>&1 || alto "GitHub no tiene sesión en esta terminal: gh auth login"
CONOCIDO="$(ssh-keygen -F "$HOST" 2>/dev/null | grep -v '^#' || true)"
[[ -n "$CONOCIDO" ]] || alto "esta Mac no tiene registrada la huella del servidor. Entra una vez con: ssh $ADMIN@$HOST"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
ssh-keygen -q -t ed25519 -N '' -C preview-github -f "$TMP/llave"

echo "Entro al servidor como $ADMIN. Te va a pedir la contraseña de sudo."
REMOTO="/tmp/preview-servidor-$$.sh"
scp -q "$AQUI/preview-servidor.sh" "$ADMIN@$HOST:$REMOTO"
ssh -t "$ADMIN@$HOST" "sudo bash $REMOTO '$(cat "$TMP/llave.pub")'; r=\$?; rm -f $REMOTO; exit \$r" || alto "el servidor no quedó listo. No guardé nada en GitHub."

echo "5. La llave solo puede recibir archivos"
r="$(ssh -i "$TMP/llave" -o IdentitiesOnly=yes -o IdentityAgent=none -o BatchMode=yes "preview@$HOST" id 2>&1 || true)"
case "$r" in
    *uid=*)    alto "la llave pudo ejecutar comandos en el servidor. No la guardé en GitHub." ;;
    *[Rr]sync*) echo "   bien: rechazó un comando que no era copiar archivos" ;;
    *)         alto "la llave no pudo entrar. No la guardé en GitHub. Dijo: $r" ;;
esac

echo "6. Secretos y etiqueta en GitHub"
gh secret set PREVIEW_SSH_KEY -R "$REPO" < "$TMP/llave"
printf '%s\n' "$CONOCIDO" | gh secret set PREVIEW_KNOWN_HOSTS -R "$REPO"
printf '%s' "$HOST" | gh secret set PREVIEW_HOST -R "$REPO"
gh label create preview -R "$REPO" --description "Muestra este PR en la liga de preview" --color 5319e7 --force >/dev/null

echo "7. Desde internet"
c="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$URL:8443/" || true)"
p="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$URL/health.php" || true)"
echo "   página pública: $p (debe ser 200)"
if [[ "$c" == 401 ]]; then echo "   preview: pide contraseña. LISTO: $URL:8443/  usuario: ciep"
else echo "   preview: no se alcanza desde fuera (respuesta $c). Falta abrir el puerto TCP 8443 en el cortafuegos del panel de IONOS."; fi
