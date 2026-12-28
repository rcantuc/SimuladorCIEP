#!/bin/bash
# instalar-publicador.sh — instala el publicador del Simulador en la MacBook Pro. Lo corre Ricardo, una vez.
#
# Uso, desde SimuladorCIEP-datos:   bash 05_scripts/publicar/instalar-publicador.sh
#
# Se puede repetir: lo que ya está bien, lo deja igual. No publica ni despliega nada.
# Pregunta dos correos y una contraseña de aplicación, que se guarda en el Llavero de esta Mac, nunca en un archivo.
# El guion que queda instalado es una copia: un cambio en el repositorio no lo altera hasta volver a correr este archivo.
set -uo pipefail
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
AQUI="$(cd "$(dirname "$0")" && pwd)"
CASA="$HOME/CIEP_Simuladores/publicador"; REPO="$HOME/CIEP_Simuladores/SimuladorCIEP-datos"
LLAVERO="ciep-publicador"; AGENTE="mx.ciep.publicador"
falta=0
ok()  { echo "  bien    $1"; }
mal() { echo "  FALTA   $1"; falta=$((falta+1)); }

echo "1. Esta Mac"
[[ "$(uname)" == Darwin ]] && ok "macOS" || { mal "esto se instala en la MacBook Pro"; exit 1; }
if git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1 && [[ -e "$REPO/.clon-desarrollo" ]]; then ok "repositorio de publicación: $REPO"; else mal "no encuentro el repositorio de publicación en $REPO"; fi
gh auth status >/dev/null 2>&1 && ok "sesión de GitHub" || mal "sesión de GitHub: gh auth login"
for p in curl shasum python3; do command -v "$p" >/dev/null && ok "$p" || mal "$p"; done

echo "2. Fila en Dropbox"
FILA=""
for d in "$HOME/CIEP Dropbox" "$HOME/Library/CloudStorage/Dropbox-CIEP"; do
    [[ -d "$d/Ricardo Cantú/CIEP_Simuladores/fila devin/encargos" ]] && FILA="$d/Ricardo Cantú/CIEP_Simuladores/fila devin"
done
if [[ -n "$FILA" ]]; then mkdir -p "$FILA/publicar/hechas" && ok "$FILA/publicar"; else mal "no encuentro la carpeta «fila devin»"; fi

echo "3. Guion"
mkdir -p "$CASA" && chmod 700 "$CASA"
if cp "$AQUI/publicador.sh" "$CASA/publicador.sh"; then ok "instalado en $CASA/publicador.sh (huella $(shasum -a 256 < "$CASA/publicador.sh" | cut -c1-12))"; else mal "no pude copiar el guion"; fi

echo "4. Correo del código"
DE=""; PARA=""
# shellcheck disable=SC1091
if [[ -f "$CASA/config.sh" ]]; then . "$CASA/config.sh"; DE="${CORREO_DE:-}"; PARA="${CORREO_PARA:-}"; fi
if [[ -n "$DE" && -n "$PARA" ]]; then
    printf '  Ya está configurado: envía %s y recibe %s. ¿Lo dejo así? [S/n] ' "$DE" "$PARA"; read -r r
    [[ "$r" =~ ^[nN] ]] && { DE=""; PARA=""; }
fi
if [[ -z "$DE" || -z "$PARA" ]]; then
    printf '  Cuenta de Google que envía el código (por ejemplo, la del libro): '; read -r DE
    printf '  Correo donde quieres recibirlo: '; read -r PARA
    printf 'CORREO_DE="%s"\nCORREO_PARA="%s"\n' "$DE" "$PARA" > "$CASA/config.sh"; chmod 600 "$CASA/config.sh"
fi
if security find-generic-password -s "$LLAVERO" -a "$DE" >/dev/null 2>&1; then ok "contraseña de aplicación de $DE, en el Llavero"
else
    echo "  Escribe la contraseña de aplicación de $DE. No se ve al teclear y se guarda solo en el Llavero."
    echo "  Se crea en https://myaccount.google.com/apppasswords, con esa cuenta."
    if security add-generic-password -U -s "$LLAVERO" -a "$DE" -T /usr/bin/security -w; then ok "contraseña guardada en el Llavero"; else mal "no se guardó la contraseña de aplicación"; fi
fi
if bash "$CASA/publicador.sh" --correo-prueba; then ok "correo de prueba enviado: revisa que te llegó"; else mal "el correo de prueba no salió"; fi

echo "5. Entrada al servidor sin teclear"
CRED="$REPO/05_scripts/publicar/credenciales-vps.sh"
entra() { ( set +u; . "$CRED" >/dev/null 2>&1; ssh -o BatchMode=yes -o ConnectTimeout=10 ${SSH_KEY_PATH:+-i "$SSH_KEY_PATH"} "${VPS_USER}@${VPS_HOST}" true ) >/dev/null 2>&1; }
if [[ ! -f "$CRED" ]]; then mal "no existe credenciales-vps.sh en el repositorio de publicación"
elif entra; then ok "el servidor del sitio deja entrar con llave"
else
    echo "  El servidor del sitio pide contraseña. El publicador corre solo, así que necesita una llave."
    echo "  Puedo crear una llave nueva, solo para esto, e instalarla en el servidor. Te pedirá la contraseña del servidor una vez."
    echo "  Ojo: quien tenga esta Mac desbloqueada podrá entrar al servidor con esa llave, sin contraseña."
    printf '  ¿La creo e instalo? [s/N] '; read -r r
    if [[ "$r" =~ ^[sS] ]]; then
        LLAVE="$HOME/.ssh/ciep_publicador"
        [[ -f "$LLAVE" ]] || ssh-keygen -q -t ed25519 -N "" -C "publicador-ciep" -f "$LLAVE"
        ( set +u; . "$CRED" >/dev/null 2>&1; ssh-copy-id -i "$LLAVE.pub" "${VPS_USER}@${VPS_HOST}" )
        grep -q '^export SSH_KEY_PATH=' "$CRED" || { chmod u+w "$CRED"; printf '\nexport SSH_KEY_PATH="%s"   # llave del publicador\n' "$LLAVE" >> "$CRED"; }
        entra && ok "el servidor del sitio deja entrar con la llave nueva" || mal "la llave no quedó: el servidor sigue pidiendo contraseña"
    else mal "sin llave, el publicador no puede desplegar solo"; fi
fi
if ( set +u; . "$REPO/05_scripts/publicar/credenciales-endpoint.sh" >/dev/null 2>&1; ssh -o BatchMode=yes -o ConnectTimeout=10 "${SSH_ALIAS}" true ) >/dev/null 2>&1; then ok "el servidor del canal de Stata deja entrar con llave"
else mal "el servidor del canal de Stata (publicar-endpoint.sh) no deja entrar sin teclear"; fi

echo "6. Revisión cada minuto"
if (( falta > 0 )); then echo; echo "Faltan $falta cosas. No activé nada. Corrige y vuelve a correr este archivo."; exit 1; fi
LA="$HOME/Library/LaunchAgents"; mkdir -p "$LA"
cat > "$LA/$AGENTE.plist" <<FIN_PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$AGENTE</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$CASA/publicador.sh</string><string>--ahora</string></array>
  <key>StartInterval</key><integer>60</integer>
  <key>StandardOutPath</key><string>$CASA/launchd.log</string>
  <key>StandardErrorPath</key><string>$CASA/launchd.log</string>
</dict></plist>
FIN_PLIST
launchctl bootout "gui/$(id -u)/$AGENTE" 2>/dev/null
launchctl bootstrap "gui/$(id -u)" "$LA/$AGENTE.plist" && ok "el publicador revisa la carpeta de solicitudes cada minuto" || { mal "no pude activar la revisión"; exit 1; }
echo; bash "$CASA/publicador.sh" --prueba
echo; echo "Listo. No se publicó nada. Dile a Claude «publicador instalado» para que haga el ensayo completo."
echo "Para apagarlo:  launchctl bootout gui/$(id -u)/$AGENTE"
exit 0
