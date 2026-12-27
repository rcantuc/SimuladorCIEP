#!/usr/bin/env bash
# preview-servidor.sh — parte del servidor del preview. La invoca preparar-preview.sh con sudo; no se corre sola.
# Uso: sudo bash preview-servidor.sh "<llave pública>"
#
# Crea, fuera de `current`: la carpeta /var/www/preview, el usuario `preview` (solo puede recibir archivos en esa
# carpeta), la contraseña de la página y un sitio de Apache en el puerto 8443. No modifica ningún archivo existente
# de Apache. Si algo falla, deshace el sitio nuevo y recarga Apache como estaba. Se puede repetir.
set -Eeuo pipefail

LLAVE="${1:-}"
PUERTO=8443
DOMINIO="simuladorfiscal.ciep.mx"
DIR="/var/www/preview"
USUARIO="preview"
CLAVES="/etc/apache2/preview.htpasswd"
CONF="/etc/apache2/sites-available/preview-simulador.conf"
CERT="/etc/letsencrypt/live/$DOMINIO"

alto() { echo "ALTO: $*" >&2; exit 1; }
[[ $EUID -eq 0 ]] || alto "necesita sudo."
[[ "$LLAVE" =~ ^ssh-ed25519\ [A-Za-z0-9+/=]+\ preview-github$ ]] || alto "falta la llave pública o tiene otra forma."
[[ -f "$CERT/fullchain.pem" ]] || alto "no encuentro el certificado en $CERT."
command -v htpasswd >/dev/null || alto "falta htpasswd (paquete apache2-utils)."
apache2ctl configtest 2>/dev/null || alto "la configuración actual de Apache ya trae un error. No toqué nada."

RRSYNC="$(command -v rrsync || true)"
if [[ -z "$RRSYNC" ]]; then
    for f in /usr/share/doc/rsync/scripts/rrsync /usr/share/doc/rsync/scripts/rrsync.gz; do
        [[ -f "$f" ]] || continue
        case "$f" in *.gz) gunzip -c "$f" > /usr/local/bin/rrsync ;; *) cp "$f" /usr/local/bin/rrsync ;; esac
        chmod 755 /usr/local/bin/rrsync; RRSYNC=/usr/local/bin/rrsync; break
    done
fi
[[ -n "$RRSYNC" ]] || alto "falta rrsync, que viene con rsync. Sin él la llave no se puede limitar a una carpeta."

permitidos="$(sshd -T 2>/dev/null | grep -iE '^(allowusers|allowgroups) ' || true)"
[[ -z "$permitidos" ]] || alto "el servidor limita quién entra por SSH ($permitidos). Hay que agregar a «$USUARIO» a mano. No toqué nada."

if [[ ! -e "$CONF" ]] && ss -Hltn "sport = :$PUERTO" | grep -q .; then alto "otro programa ya usa el puerto $PUERTO."; fi

codigo() { curl --noproxy '*' -sk -o /dev/null -w '%{http_code}' --max-time 15 --resolve "$DOMINIO:$1:127.0.0.1" "https://$DOMINIO:$1$2" || true; }
ANTES="$(codigo 443 /)"   # cómo responde hoy la página pública; al final debe responder igual

echo "1. Contraseña de la página (usuario: ciep)"
while :; do
    read -r -s -p "   Escribe una contraseña nueva, de 12 letras o más: " c1; echo
    [[ ${#c1} -ge 12 ]] || { echo "   Es muy corta."; continue; }
    read -r -s -p "   Repítela: " c2; echo
    [[ "$c1" == "$c2" ]] && break
    echo "   No coinciden."
done

echo "2. Carpeta y usuario"
id "$USUARIO" >/dev/null 2>&1 || useradd --create-home --shell /bin/sh "$USUARIO"
passwd -l "$USUARIO" >/dev/null
mkdir -p "$DIR"; chown "$USUARIO:$USUARIO" "$DIR"; chmod 755 "$DIR"
[[ -n "$(ls -A "$DIR")" ]] || install -o "$USUARIO" -g "$USUARIO" -m 644 /dev/stdin "$DIR/index.html" <<< '<!doctype html><meta charset="utf-8"><title>Preview</title><p>El preview está listo. Todavía no hay ningún cambio que mostrar.</p>'
casa="$(getent passwd "$USUARIO" | cut -d: -f6)"
# root es dueño de la llave: quien entre como `preview` no puede quitarse el límite
install -d -o root -g "$USUARIO" -m 750 "$casa/.ssh"
printf 'restrict,command="%s -wo %s" %s\n' "$RRSYNC" "$DIR" "$LLAVE" > "$casa/.ssh/authorized_keys"
chown root:"$USUARIO" "$casa/.ssh/authorized_keys"; chmod 640 "$casa/.ssh/authorized_keys"

echo "3. Sitio de Apache en el puerto $PUERTO"
printf '%s' "$c1" | htpasswd -iBc "$CLAVES" ciep 2>/dev/null
# el grupo con que corre Apache no es el mismo en todos los servidores: se le pregunta
grupo="$(apache2ctl -t -D DUMP_RUN_CFG 2>/dev/null | sed -n 's/^Group: name="\([^"]*\)".*/\1/p')"
[[ -n "$grupo" ]] || alto "no pude saber con qué grupo corre Apache."
chown "root:$grupo" "$CLAVES"; chmod 640 "$CLAVES"
[[ -e "$CONF" ]] && cp -p "$CONF" "$CONF.anterior"
deshacer() {
    trap - ERR
    echo "Algo falló: quito el sitio de preview y dejo Apache como estaba." >&2
    a2dissite -q preview-simulador >/dev/null 2>&1 || true
    apache2ctl configtest 2>/dev/null && systemctl reload apache2
    exit 1
}
trap deshacer ERR
a2enmod -q headers >/dev/null
cat > "$CONF" <<FIN
# Preview del Simulador Fiscal. Lo crea 05_scripts/publicar/vps/preview-servidor.sh.
# Para apagarlo: sudo a2dissite preview-simulador && sudo systemctl reload apache2
Listen $PUERTO
<VirtualHost *:$PUERTO>
    ServerName $DOMINIO
    DocumentRoot $DIR
    DirectoryIndex index.php index.html
    ErrorLog \${APACHE_LOG_DIR}/error_preview.log
    CustomLog \${APACHE_LOG_DIR}/access_preview.log combined

    SSLEngine on
    SSLCertificateFile $CERT/fullchain.pem
    SSLCertificateKeyFile $CERT/privkey.pem

    Header always set X-Robots-Tag "noindex, nofollow"
    Header always set Cache-Control "no-store"

    <Directory $DIR>
        AllowOverride None
        Options None
        AuthType Basic
        AuthName "Preview del Simulador"
        AuthBasicProvider file
        AuthUserFile $CLAVES
        Require valid-user
        # «Calcular» corre Stata y escribe en la carpeta de producción: aquí no.
        <FilesMatch "^(calculaStata|checkStataStatus|logCalcular)\.php">
            Require all denied
        </FilesMatch>
    </Directory>
    # PHP solo abre archivos del preview y los datos del Simulador
    <IfModule mod_php.c>
        php_admin_value open_basedir "$DIR/:/SIM/OUT/:/tmp/"
    </IfModule>
    <IfModule mod_php7.c>
        php_admin_value open_basedir "$DIR/:/SIM/OUT/:/tmp/"
    </IfModule>
</VirtualHost>
FIN
a2ensite -q preview-simulador >/dev/null
apache2ctl configtest 2>/dev/null
systemctl reload apache2
sleep 2
[[ "$(codigo 443 /)" == "$ANTES" ]] || { echo "La página pública dejó de responder como antes ($ANTES)." >&2; deshacer; }
[[ "$(codigo $PUERTO /)" == 401 ]] || { echo "El preview no pidió contraseña." >&2; deshacer; }
# con la contraseña tiene que abrir; va por la entrada estándar para que no quede a la vista en la lista de procesos
esc="${c1//\\/\\\\}"; esc="${esc//\"/\\\"}"
con_clave="$(printf 'user = "ciep:%s"\n' "$esc" | curl --noproxy '*' -sk -K - -o /dev/null -w '%{http_code}' --max-time 15 --resolve "$DOMINIO:$PUERTO:127.0.0.1" "https://$DOMINIO:$PUERTO/" || true)"
unset c1 c2 esc
if [[ ! "$con_clave" =~ ^200$ ]]; then
    echo "Con la contraseña correcta el preview respondió $con_clave. Lo último de su bitácora:" >&2
    grep ':error\]' /var/log/apache2/error_preview.log | tail -n 3 >&2 || true
    deshacer
fi
trap - ERR

echo "4. Cortafuegos del servidor"
if command -v ufw >/dev/null && ufw status | grep -q 'Status: active'; then ufw allow "$PUERTO/tcp" >/dev/null && echo "   ufw: puerto $PUERTO abierto"; else echo "   ufw no está activo: nada que abrir"; fi
echo "SERVIDOR LISTO: la página pública responde igual y el preview abre con la contraseña."
