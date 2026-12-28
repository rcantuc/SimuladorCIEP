#!/bin/bash
# publicador.sh — publica y despliega una versión del Simulador Fiscal CIEP cuando Ricardo la autoriza.
#
# No es un agente: es un guion fijo que no decide nada. Corre en la MacBook Pro; launchd lo llama cada minuto.
#
#   1. Ricardo escribe «publica vX.Y.Z» en el chat y Claude deja la solicitud en «fila devin/publicar/SOLICITUD.md».
#   2. El publicador revisa todo sin tocar producción. Con un rojo se detiene y lo reporta.
#   3. Con todo en verde le manda a Ricardo un código por correo. Vence en 30 minutos y sirve una vez.
#   4. Ricardo da el código en el chat y Claude lo deja en «fila devin/publicar/CODIGO.txt».
#   5. Con el código correcto corre publicar.sh y publicar-vps.sh, revisa el sitio y deja el reporte.
#
# Uso:  bash publicador.sh --ahora            lo que llama launchd
#       bash publicador.sh --prueba           dice en qué va, sin hacer nada
#       bash publicador.sh --correo-prueba    manda un correo de prueba
#
# La solicitud:
#     Orden: publica             publica; ensayo (hace todo menos publicar y desplegar); o prepara (abajo)
#     Versión: v8.21.0
#     Hash: los 40 caracteres del commit de master que se publica
#     Pedido: 2026-12-28 09:15   cuándo lo pidió Ricardo
#
# Orden «prepara»: deja la versión lista para publicar. Corre ritual.sh (la corrida de Stata, las compuertas y la etiqueta)
# sobre el commit de master que ya trae la versión en su manifest. No publica ni despliega, y por eso no pide código:
# solo ejecuta lo que master ya declara. Campos opcionales: «Desde:» y «Hasta:» (un paso de ritual.sh), «Base nueva: sí»
# (cuando la versión cambia las cifras) y «Mensaje:» (el título de la etiqueta).
#
# Se detiene si existe el archivo ALTO en la fila, salvo que ya esté publicando: un despliegue a medias no se corta.
# El código nunca se escribe en Dropbox ni en una bitácora: aquí solo se guarda su huella.
set -uo pipefail
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"

if [[ -z "${FILA:-}" ]]; then
    for d in "$HOME/CIEP Dropbox" "$HOME/Library/CloudStorage/Dropbox-CIEP"; do
        FILA="$d/Ricardo Cantú/CIEP_Simuladores/fila devin"; [[ -d "$FILA/publicar" ]] && break
    done
fi
PUB="$FILA/publicar"; SOL="$PUB/SOLICITUD.md"
REPO="${PUB_REPO:-$HOME/CIEP_Simuladores/SimuladorCIEP-datos}"
CASA="${PUB_CASA:-$HOME/CIEP_Simuladores/publicador}"
EST="$CASA/estado"; BIT="$CASA/bitacora"
GH_REPO="${PUB_GH_REPO:-rcantuc/SimuladorCIEP}"
SALUD_URL="${PUB_SALUD_URL:-https://simuladorfiscal.ciep.mx/health.php}"
VIGENCIA="${PUB_VIGENCIA:-1800}"   # segundos que vive el código
INTENTOS="${PUB_INTENTOS:-3}"
LLAVERO="ciep-publicador"          # nombre de la contraseña de correo en el Llavero de la Mac
CORREO_DE=""; CORREO_PARA=""; SMTP_URL="smtps://smtp.gmail.com:465"
# shellcheck disable=SC1091
[[ -f "$CASA/config.sh" ]] && . "$CASA/config.sh"
MODO="${1:---prueba}"

ahora()   { echo "${PUB_AHORA:-$(date +%s)}"; }
fecha()   { date '+%Y-%m-%d %H:%M'; }
hora_de() { date -r "$1" '+%H:%M' 2>/dev/null || date -d "@$1" '+%H:%M' 2>/dev/null || echo "$1"; }
huella()  { shasum -a 256 | cut -c1-64; }
campo()   { sed -n "s/^$2:[[:space:]]*//p" "$1" | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//'; }
limpia()  { grep -viE 'token|password|contraseñ|secret|app.?pass' | sed -E 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/[servidor]/g'; }
estado()  { printf 'Desde: %s\n%s\n' "$(fecha)" "$1" > "$PUB/ESTADO.md"; }
temporal() { mktemp "${TMPDIR:-/tmp}/publicador.XXXXXX"; }

enviar_correo() {  # asunto, archivo con el cuerpo
    if [[ -n "${PUB_CMD_CORREO:-}" ]]; then "$PUB_CMD_CORREO" "$1" "$2"; return; fi
    [[ -n "$CORREO_DE" && -n "$CORREO_PARA" ]] || return 1
    local clave msg rc asunto
    clave="$(security find-generic-password -s "$LLAVERO" -a "$CORREO_DE" -w 2>/dev/null)" || return 1
    asunto="$(printf '%s' "$1" | base64 | tr -d '\n')"
    msg="$(temporal)" || return 1
    {   printf 'From: Publicador CIEP <%s>\r\nTo: <%s>\r\nSubject: =?UTF-8?B?%s?=\r\n' "$CORREO_DE" "$CORREO_PARA" "$asunto"
        printf 'MIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\nContent-Transfer-Encoding: 8bit\r\n\r\n'
        awk '{printf "%s\r\n", $0}' "$2"
    } > "$msg"
    curl -sS --ssl-reqd --max-time 60 --url "$SMTP_URL" --mail-from "$CORREO_DE" --mail-rcpt "$CORREO_PARA" \
        -K <(printf 'user = "%s:%s"\n' "$CORREO_DE" "$clave") -T "$msg" >/dev/null 2>>"$BIT/correo.log"; rc=$?
    rm -f "${msg:?}"; return $rc
}
checks_verdes() {  # imprime «malos total» de las revisiones de GitHub del commit
    if [[ -n "${PUB_CMD_CHECKS:-}" ]]; then "$PUB_CMD_CHECKS" "$1"; return; fi
    gh api "repos/$GH_REPO/commits/$1/check-runs?per_page=100" \
        --jq '[([.check_runs[]|select(.status!="completed" or (.conclusion!="success" and .conclusion!="skipped"))]|length),(.check_runs|length)]|@tsv' | tr '\t' ' '
}
sitio_dice() {
    if [[ -n "${PUB_CMD_SALUD:-}" ]]; then "$PUB_CMD_SALUD"; return; fi
    curl -sL --max-time 20 "$SALUD_URL?r=$(date +%s)"
}

mkdir -p "$EST/hechas" "$BIT"; chmod 700 "$CASA" "$EST" "$BIT" 2>/dev/null
[[ -d "$PUB" ]] || { echo "No encuentro la carpeta de solicitudes: $PUB"; exit 2; }

if [[ "$MODO" == "--correo-prueba" ]]; then
    c="$(temporal)" || exit 1
    printf 'Prueba del publicador del Simulador Fiscal CIEP.\n\nSi lees esto, el correo funciona. No hay nada que hacer.\n' > "$c"
    if enviar_correo "Simulador: prueba del publicador" "$c"; then rm -f "${c:?}"; echo "Correo de prueba enviado a $CORREO_PARA."; exit 0; fi
    rm -f "${c:?}"; echo "No pude enviar el correo de prueba. Detalle en $BIT/correo.log"; exit 1
fi

[[ -e "$FILA/ALTO" && ! -d "$EST/publicando" ]] && { echo "Alto: existe el archivo ALTO."; exit 0; }
if [[ ! -f "$SOL" ]]; then [[ "$MODO" == "--prueba" ]] && echo "Sin solicitud. Nada que publicar."; exit 0; fi
id="$(huella < "$SOL" | cut -c1-16)"
[[ "$id" =~ ^[0-9a-f]{16}$ ]] || { echo "No pude leer la solicitud."; exit 2; }
if [[ -f "$EST/hechas/$id" ]]; then [[ "$MODO" == "--prueba" ]] && echo "Esa solicitud ya se atendió. No se repite."; exit 0; fi
E="$EST/$id"   # prefijo de los archivos de estado de esta solicitud
fase="$(cat "$E.fase" 2>/dev/null || echo nueva)"
ORDEN="$(campo "$SOL" Orden)"; V="$(campo "$SOL" Versión)"; HASH="$(campo "$SOL" Hash)"; VNM="${V%.*}"
DESDE="$(campo "$SOL" Desde)"; HASTA="$(campo "$SOL" Hasta)"; BASE_NUEVA="$(campo "$SOL" "Base nueva")"; MENSAJE="$(campo "$SOL" Mensaje)"
PASOS_RITUAL=" merge baile sim web c32 precache sidecar release-commit tag check listo "
if [[ "$MODO" == "--prueba" ]]; then echo "Solicitud: $ORDEN $V ($HASH). Fase: $fase. No hice nada."; exit 0; fi
[[ "$MODO" == "--ahora" ]] || { echo "Uso: bash publicador.sh --ahora | --prueba | --correo-prueba"; exit 2; }

# Una sola corrida a la vez.
CANDADO="$CASA/en-curso"
if ! mkdir "$CANDADO" 2>/dev/null; then
    viejo="$(cat "$CANDADO/pid" 2>/dev/null || echo 0)"
    if [[ "$viejo" != 0 ]] && kill -0 "$viejo" 2>/dev/null; then exit 0; fi
    rm -f "${CANDADO:?}/pid"; rmdir "$CANDADO" 2>/dev/null; mkdir "$CANDADO" || exit 2
fi
echo $$ > "$CANDADO/pid"
trap 'rm -f "${CANDADO:?}/pid"; rmdir "$CANDADO" 2>/dev/null' EXIT

mkdir -p "$BIT/$id"
# Los pasos se anotan en un archivo, una fila por paso: «paso» corre en un subshell y una variable no saldría de ahí.
anota() { printf '| %s | %s | %s |\n' "$1" "$2" "$3" >> "$E.pasos"; }
paso() {  # nombre, comando…: corre, guarda la bitácora y anota el resultado
    local nombre="$1" n log rc t0; shift
    n="$(find "$BIT/$id" -name '*.log' | wc -l | tr -d ' ')"; log="$BIT/$id/$(printf '%02d' $((n+1)))-$nombre.log"; t0="$(date +%s)"
    "$@" > "$log" 2>&1 < /dev/null; rc=$?
    if (( rc == 0 )); then anota "$nombre" "verde" "$(( $(date +%s) - t0 )) s"; else anota "$nombre" "ROJO" "salió con $rc"; fi
    return $rc
}
terminar() {  # verde|rojo, qué pasó
    local rep f x
    rep="$PUB/REPORTE_${V:-sin-version}_$(date +%Y-%m-%d_%H%M%S).md"
    {   printf 'Resultado: %s\n\n# %s %s\n\n' "$1" "${ORDEN:-solicitud}" "${V:-}"
        printf -- '- **Qué pasó:** %s\n- **Commit:** `%s`\n- **Terminó:** %s\n' "$2" "${HASH:-}" "$(fecha)"
        printf -- '- **Bitácoras completas, en la Pro:** `%s`\n\n| Paso | Resultado | Detalle |\n|---|---|---|\n%s\n' "$BIT/$id" "$(cat "$E.pasos" 2>/dev/null)"
        for f in "$BIT/$id"/*.log; do
            [[ -f "$f" ]] || continue
            printf '## Final de %s\n\n```\n' "$(basename "$f")"; tail -n 15 "$f" | limpia; printf '```\n\n'
        done
    } > "$rep"
    for x in codigo sal vence intentos fase pasos; do rm -f "${E:?}.$x"; done
    rm -f "${PUB:?}/CODIGO.txt"
    rmdir "$EST/publicando" 2>/dev/null
    : > "$EST/hechas/$id"
    mkdir -p "$PUB/hechas" && mv "$SOL" "$PUB/hechas/SOLICITUD_${V:-sin-version}_$(date +%Y-%m-%d_%H%M%S).md" 2>/dev/null
    estado "Libre. Lo último: ${ORDEN:-solicitud} ${V:-}, en $1. $2"
    if f="$(temporal)"; then
        printf '%s %s: %s.\n\n%s\n\nEl reporte está en la fila, carpeta publicar.\n' "${ORDEN:-solicitud}" "${V:-}" "$1" "$2" > "$f"
        enviar_correo "Simulador: ${ORDEN:-solicitud} ${V:-}, en $1" "$f" || true
        rm -f "${f:?}"
    fi
    exit 0
}
rojo() { anota "$1" "ROJO" "$2"; terminar rojo "$1: $2"; }
en_master() {  # el repositorio de publicación está limpio y master sigue en el commit pedido
    git -C "$REPO" fetch -q origin master || { echo "no pude consultar GitHub"; return 1; }
    [[ "$(git -C "$REPO" rev-parse origin/master)" == "$HASH" ]] || { echo "master está en $(git -C "$REPO" rev-parse --short origin/master), no en el commit pedido"; return 1; }
    [[ -z "$(git -C "$REPO" status --porcelain --untracked-files=no)" ]] || { echo "hay cambios sin guardar en el repositorio de publicación"; return 1; }
}

case "$fase" in
nueva)
    estado "Revisando la solicitud: $ORDEN $V."
    [[ "$ORDEN" == publica || "$ORDEN" == ensayo || "$ORDEN" == prepara ]] || rojo "Solicitud" "la orden debe ser «publica», «prepara» o «ensayo»"
    [[ "$V" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || rojo "Solicitud" "la versión no tiene la forma vX.Y.Z"
    [[ "$HASH" =~ ^[0-9a-f]{40}$ ]] || rojo "Solicitud" "el hash no trae 40 caracteres"
    anota "Solicitud" "verde" "$ORDEN $V"
    git -C "$REPO" rev-parse --git-dir >/dev/null 2>&1 || rojo "Repositorio" "no encuentro el repositorio de publicación"
    [[ -e "$REPO/.clon-desarrollo" ]] || rojo "Repositorio" "no es el clon desde el que se publica"
    [[ "$(git -C "$REPO" rev-parse --abbrev-ref HEAD)" == master ]] || rojo "Repositorio" "no está en master"
    m="$(en_master)" || rojo "Repositorio" "$m"
    anota "Repositorio" "verde" "limpio; master en ${HASH:0:7}"
    if [[ "$ORDEN" == prepara ]]; then
        [[ -z "$DESDE" || "$PASOS_RITUAL" == *" $DESDE "* ]] || rojo "Solicitud" "«Desde» no es un paso de ritual.sh"
        [[ -z "$HASTA" || "$PASOS_RITUAL" == *" $HASTA "* ]] || rojo "Solicitud" "«Hasta» no es un paso de ritual.sh"
        [[ -z "$BASE_NUEVA" || "$BASE_NUEVA" == sí || "$BASE_NUEVA" == si || "$BASE_NUEVA" == no ]] || rojo "Solicitud" "«Base nueva» debe ser sí o no"
        (( ${#MENSAJE} <= 120 )) || rojo "Solicitud" "el mensaje de la etiqueta pasa de 120 caracteres"
        mv_="$(git -C "$REPO" show "$HASH:05_scripts/manifest.json" 2>/dev/null | sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)"
        [[ "$mv_" == "$V" ]] || rojo "Manifest" "dice «$mv_», no $V: falta fusionar el cambio de versión"
        anota "Manifest" "verde" "$V"
        read -r malos total <<< "$(checks_verdes "$HASH" 2>/dev/null)"
        [[ "${total:-x}" =~ ^[0-9]+$ && "${malos:-x}" =~ ^[0-9]+$ ]] || rojo "Revisiones de GitHub" "no pude leerlas"
        (( total > 0 && malos == 0 )) || rojo "Revisiones de GitHub" "$malos de $total sin verde"
        anota "Revisiones de GitHub" "verde" "$total de $total"
        if [[ -z "$DESDE" || "$DESDE" == merge ]]; then
            hay="$(git -C "$REPO" ls-remote --tags origin "refs/tags/$V" 2>/dev/null)" || rojo "Etiqueta" "no pude consultar GitHub"
            [[ -z "$hay" ]] || rojo "Etiqueta" "$V ya existe: esa versión ya está preparada. Para repetir un tramo, usa «Desde»"
            anota "Etiqueta" "verde" "$V todavía no existe"
        fi
        extra=(); [[ "$BASE_NUEVA" == sí || "$BASE_NUEVA" == si ]] && extra+=(--baseline-nuevo); [[ -n "$MENSAJE" ]] && extra+=(--mensaje "$MENSAJE")
        echo preparando > "$E.fase"; mkdir -p "$EST/publicando"
        estado "Preparando $V: corrida de Stata, compuertas y etiqueta. Tarda cerca de hora y media."
        ultimo="${HASTA:-listo}"
        if [[ -z "$DESDE" || "$DESDE" == merge || "$DESDE" == baile ]]; then
            # merge y baile aparte: baile trae al clon el ritual.sh de la versión, y el resto debe correr con ese
            ( cd "$REPO" && paso "ritual-merge-baile" bash 05_scripts/publicar/ritual.sh "$V" --hash "$HASH" --desde "${DESDE:-merge}" --hasta baile --si ) || terminar rojo "La preparación falló al poner el repositorio en el commit. No se corrió Stata ni se creó la etiqueta."
            DESDE=sim
        fi
        if [[ "$ultimo" != merge && "$ultimo" != baile ]]; then
            ( cd "$REPO" && paso "ritual" bash 05_scripts/publicar/ritual.sh "$V" --hash "$HASH" --desde "$DESDE" --hasta "$ultimo" ${extra[@]+"${extra[@]}"} --si ) || terminar rojo "La preparación de $V falló. El final de la bitácora dice en qué paso; nada se publicó."
        fi
        if [[ "$ultimo" == listo ]]; then terminar verde "$V quedó lista para publicar. Falta la orden «publica $V» de Ricardo."; fi
        terminar verde "La preparación de $V llegó en verde hasta el paso «$ultimo». Falta el resto."
    fi
    git -C "$REPO" fetch -q origin "refs/tags/$V:refs/tags/$V" 2>/dev/null || rojo "Etiqueta" "$V no existe en GitHub o difiere de la local"
    T="$(git -C "$REPO" rev-parse -q --verify "refs/tags/$V^{commit}")" || rojo "Etiqueta" "$V no existe"
    git -C "$REPO" merge-base --is-ancestor "$T" "$HASH" || rojo "Etiqueta" "$V no está en la historia del commit pedido"
    despues="$(git -C "$REPO" rev-list --count "$T..$HASH")"; archivos="$(git -C "$REPO" diff --name-only "$T" "$HASH" | wc -l | tr -d ' ')"
    anota "Etiqueta" "verde" "$V en ${T:0:7}; $despues commits y $archivos archivos después"
    mv_="$(git -C "$REPO" show "$HASH:05_scripts/manifest.json" 2>/dev/null | sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)"
    [[ "$mv_" == "$V" ]] || rojo "Manifest" "dice «$mv_», no $V"
    anota "Manifest" "verde" "$V"
    read -r malos total <<< "$(checks_verdes "$HASH" 2>/dev/null)"
    [[ "${total:-x}" =~ ^[0-9]+$ && "${malos:-x}" =~ ^[0-9]+$ ]] || rojo "Revisiones de GitHub" "no pude leerlas"
    (( total > 0 && malos == 0 )) || rojo "Revisiones de GitHub" "$malos de $total sin verde"
    anota "Revisiones de GitHub" "verde" "$total de $total"
    git -C "$REPO" merge -q --ff-only "$HASH" >/dev/null 2>&1
    [[ "$(git -C "$REPO" rev-parse HEAD)" == "$HASH" ]] || rojo "Repositorio" "no pude avanzar al commit pedido sin mezclar"
    ( cd "$REPO" && paso "publicar-check" bash 05_scripts/publicar/publicar.sh "$V" --check ) || terminar rojo "Las compuertas de publicar.sh no pasaron. No se publicó nada."
    ( cd "$REPO" && paso "desplegar-ensayo" bash 05_scripts/publicar/publicar-vps.sh "$VNM" --dry-run ) || terminar rojo "El ensayo del despliegue no pasó. No se publicó nada."
    codigo="$(printf '%06d' $(( $(od -An -N4 -tu4 /dev/urandom | tr -d ' \n') % 1000000 )))"
    sal="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
    vence=$(( $(ahora) + VIGENCIA ))
    c="$(temporal)" || rojo "Código" "no pude preparar el correo"
    {   printf 'Pediste: %s %s del Simulador Fiscal CIEP.\n\n' "$ORDEN" "$V"
        printf 'Commit: %s\nEtiqueta %s: %s commits y %s archivos después de ella.\nRevisiones de GitHub: %s de %s en verde.\n' "$HASH" "$V" "$despues" "$archivos" "$total" "$total"
        printf 'Compuertas de publicar.sh y ensayo del despliegue: en verde.\n\n'
        printf 'Código: %s\n\nVence a las %s y sirve una sola vez. Dáselo a Claude en el chat.\n' "$codigo" "$(hora_de "$vence")"
        printf 'Si tú no pediste esto, no des el código: sin él no se publica nada.\n'
    } > "$c"
    if ! enviar_correo "Simulador: código para $ORDEN $V" "$c"; then rm -f "${c:?}"; rojo "Código" "no pude enviarlo por correo"; fi
    rm -f "${c:?}"
    printf '%s:%s' "$sal" "$codigo" | huella > "$E.codigo"; echo "$sal" > "$E.sal"; echo "$vence" > "$E.vence"; echo 0 > "$E.intentos"
    codigo=""; chmod 600 "$E".* 2>/dev/null
    anota "Código" "enviado" "vence a las $(hora_de "$vence")"
    echo esperando > "$E.fase"
    estado "Todo en verde. Esperando el código de Ricardo para: $ORDEN $V. Vence a las $(hora_de "$vence")."
    ;;
esperando)
    (( $(ahora) > $(cat "$E.vence") )) && terminar rojo "El código venció sin usarse. No se publicó nada."
    [[ -f "$PUB/CODIGO.txt" ]] || exit 0
    dado="$(tr -dc 0-9 < "$PUB/CODIGO.txt" | cut -c1-12)"; rm -f "${PUB:?}/CODIGO.txt"
    if [[ "$(printf '%s:%s' "$(cat "$E.sal")" "$dado" | huella)" != "$(cat "$E.codigo")" ]]; then
        n=$(( $(cat "$E.intentos") + 1 )); echo "$n" > "$E.intentos"
        (( n >= INTENTOS )) && terminar rojo "Código incorrecto $n veces. No se publicó nada."
        estado "Código incorrecto ($n de $INTENTOS). Sigo esperando el código para: $ORDEN $V."; exit 0
    fi
    rm -f "${E:?}.codigo" "${E:?}.sal"   # sirve una vez
    anota "Código" "verde" "correcto"
    [[ "$ORDEN" == ensayo ]] && terminar verde "Ensayo completo: todo en verde y el código llegó. No se publicó ni se desplegó nada."
    m="$(en_master)" || rojo "Repositorio" "$m"
    [[ "$(git -C "$REPO" rev-parse HEAD)" == "$HASH" ]] || rojo "Repositorio" "ya no está en el commit pedido"
    echo publicando > "$E.fase"; mkdir -p "$EST/publicando"
    estado "Publicando $V. Tarda cerca de una hora si el despliegue es nuevo."
    ( cd "$REPO" && paso "publicar" bash 05_scripts/publicar/publicar.sh "$V" ) || terminar rojo "publicar.sh falló. El sitio no se tocó."
    ( cd "$REPO" && paso "desplegar" bash 05_scripts/publicar/publicar-vps.sh "$VNM" --force ) || terminar rojo "El despliegue falló. publicar-vps.sh regresa solo a la versión anterior; el final de su bitácora dice en qué quedó."
    s="$(sitio_dice 2>/dev/null)"
    if grep -q "Commit: $HASH" <<< "$s" && grep -q "Version: $V" <<< "$s"; then anota "Sitio" "verde" "reporta $V y ${HASH:0:7}"
    else rojo "Sitio" "el despliegue terminó, pero el sitio no reporta $V con ${HASH:0:7}"; fi
    terminar verde "$V quedó publicada y desplegada."
    ;;
preparando)
    rojo "Preparación" "se interrumpió a medias (¿la Mac se apagó?). No la repito sola: vuelve a pedirla, con «Desde» si un tramo ya terminó"
    ;;
publicando)
    rojo "Publicación" "se interrumpió a medias (¿la Mac se apagó?). No la repito sola: revisa el sitio y vuelve a pedirla"
    ;;
*)  rojo "Estado" "fase desconocida: $fase" ;;
esac
exit 0
