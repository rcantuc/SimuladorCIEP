#!/bin/bash
# prueba-publicador.sh — prueba 05_scripts/publicar/publicador.sh con dobles: un repositorio de juguete,
# publicar.sh y publicar-vps.sh falsos, y correo, revisiones de GitHub y sitio simulados.
# No toca GitHub, el servidor ni ningún correo. Uso: bash 05_scripts/pruebas/prueba-publicador.sh
set -uo pipefail
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
GUION="$RAIZ/05_scripts/publicar/publicador.sh"
BASE="$(mktemp -d "${TMPDIR:-/tmp}/prueba-publicador.XXXXXX")" || exit 2
trap 'rm -rf "${BASE:?}"' EXIT
bien=0; mal=0; caso=""; NL=$'\n'
ok()  { bien=$((bien+1)); }
ko()  { mal=$((mal+1)); echo "  FALLA [$caso] $1"; }
si()  { if eval "$1"; then ok; else ko "$2"; fi; }
git_() { git -c user.name=Prueba -c user.email=prueba@ciep.local -c init.defaultBranch=master -c advice.detachedHead=false "$@"; }

nuevo() {  # arma un mundo limpio: origen, clon de publicación con dobles, fila y casa
    caso="$1"; T="$BASE/$((bien+mal))-$RANDOM"; mkdir -p "$T/fila/publicar" "$T/fila/encargos" "$T/casa" "$T/correos"
    git_ init -q --bare "$T/origen.git"
    git_ clone -q "$T/origen.git" "$T/datos" 2>/dev/null
    (   cd "$T/datos" && git_ checkout -q -b master && mkdir -p 05_scripts/publicar
        printf '{\n  "version": "v9.9.9",\n  "baseline": "v9.9.9"\n}\n' > 05_scripts/manifest.json
        for g in publicar publicar-vps; do
            printf '#!/bin/bash\necho "%s $*" >> "$TESTIGO"\n[[ " $* " == *" --check "* && -e "$TESTIGO.falla-check" ]] && exit 1\n[[ " $* " == *" --dry-run "* && -e "$TESTIGO.falla-ensayo" ]] && exit 1\n[[ " $* " != *" --check "* && " $* " != *" --dry-run "* && -e "$TESTIGO.falla-%s" ]] && exit 1\necho "listo %s"\nexit 0\n' "$g" "$g" "$g" > "05_scripts/publicar/$g.sh"
        done
        printf '#!/bin/bash\necho "ritual $*" >> "$TESTIGO"\n[[ " $* " == *" --hasta baile "* && -e "$TESTIGO.falla-baile" ]] && exit 1\n[[ " $* " != *" --hasta baile "* && -e "$TESTIGO.falla-ritual" ]] && exit 1\necho "listo ritual"\nexit 0\n' > 05_scripts/publicar/ritual.sh
        printf '.clon-desarrollo\n' > .gitignore; : > .clon-desarrollo
        git_ add -A && git_ commit -qm "v9.9.9" && git_ tag -a v9.9.9 -m "v9.9.9" && git_ push -q origin master v9.9.9 2>/dev/null
    )
    H="$(git -C "$T/datos" rev-parse HEAD)"
    printf '#!/bin/bash\n[[ -e "%s/falla-correo" ]] && exit 1\nn=$(ls "%s/correos" | wc -l | tr -d " ")\n{ echo "Asunto: $1"; cat "$2"; } > "%s/correos/$((n+1)).txt"\n' "$T" "$T" "$T" > "$T/correo.sh"
    printf '#!/bin/bash\ncat "%s/checks"\n' "$T" > "$T/checks.sh"; echo "0 12" > "$T/checks"
    printf '#!/bin/bash\ncat "%s/salud"\n' "$T" > "$T/salud.sh"; printf 'OK\nDeployment: Commit: %s\nVersion: v9.9.9\n' "$H" > "$T/salud"
    chmod +x "$T"/*.sh; AHORA=1000000
}
corre() {
    TESTIGO="$T/testigo" FILA="$T/fila" PUB_REPO="$T/datos" PUB_CASA="$T/casa" PUB_AHORA="$AHORA" \
    PUB_CMD_CORREO="$T/correo.sh" PUB_CMD_CHECKS="$T/checks.sh" PUB_CMD_SALUD="$T/salud.sh" bash "$GUION" --ahora >/dev/null 2>&1
}
pide()    { printf 'Orden: %s\nVersión: %s\nHash: %s\nPedido: %s\n' "$1" "$2" "$3" "${4:-2026-12-28 09:00}" > "$T/fila/publicar/SOLICITUD.md"; }
codigo()  { sed -n 's/^Código: //p' "$T/correos/1.txt" 2>/dev/null | head -1; }
da()      { printf '%s\n' "$1" > "$T/fila/publicar/CODIGO.txt"; }
correos() { find "$T/correos" -type f | wc -l | tr -d ' '; }
reporte() { cat "$T"/fila/publicar/REPORTE_*.md 2>/dev/null; }
testigo() { cat "$T/testigo" 2>/dev/null; }
publico() { grep -qE '^publicar v9\.9\.9$' "$T/testigo" 2>/dev/null; }
desplego(){ grep -qE '^publicar-vps v9\.9 --force$' "$T/testigo" 2>/dev/null; }
en_rojo() {  # el caso debe terminar en rojo, sin publicar ni desplegar: control negativo
    si 'reporte | head -1 | grep -q "^Resultado: rojo"' "esperaba rojo: $1"
    si '! publico && ! desplego' "publicó o desplegó pese al rojo: $1"
}

nuevo "sin solicitud"; corre
si '[[ ! -e "$T/testigo" && "$(correos)" == 0 && -z "$(reporte)" ]]' "sin solicitud no debe hacer nada"

nuevo "camino completo"; pide publica v9.9.9 "$H"; corre
si '[[ "$(testigo)" == "publicar v9.9.9 --check${NL}publicar-vps v9.9 --dry-run" ]]' "antes del código solo corren las compuertas y el ensayo"
si '[[ "$(correos)" == 1 && "$(codigo)" =~ ^[0-9]{6}$ ]]' "debe llegar un correo con un código de seis dígitos"
si 'grep -q "Esperando el código" "$T/fila/publicar/ESTADO.md"' "el estado debe decir que espera el código"
C="$(codigo)"; corre
si '! publico' "sin código no publica"
da "$C"; corre
si '[[ "$(testigo | tail -2)" == "publicar v9.9.9${NL}publicar-vps v9.9 --force" ]]' "con el código corre publicar y luego desplegar, en ese orden"
si 'reporte | head -1 | grep -q "^Resultado: verde"' "el reporte debe salir en verde"
si '[[ "$(reporte | grep -cE "^\| (Solicitud|Repositorio|Etiqueta|Manifest|Revisiones de GitHub|publicar-check|desplegar-ensayo|Código|publicar|desplegar|Sitio) \| [^|]+ \| [^|]+ \|$")" == 12 ]]' "el reporte trae una fila por paso, las doce, cada una en su renglón"
si '[[ ! -e "$T/fila/publicar/CODIGO.txt" && ! -e "$T/fila/publicar/SOLICITUD.md" ]]' "al terminar no quedan ni el código ni la solicitud"
si '! grep -rq "$C" "$T/fila" "$T/casa"' "el código no debe quedar escrito en la fila ni en las bitácoras"
pide publica v9.9.9 "$H"; n="$(wc -l < "$T/testigo")"; corre
si '[[ "$(wc -l < "$T/testigo")" == "$n" && "$(correos)" == 2 ]]' "la misma solicitud no se repite"

nuevo "ensayo"; pide ensayo v9.9.9 "$H"; corre; da "$(codigo)"; corre
si 'reporte | head -1 | grep -q "^Resultado: verde" && ! publico && ! desplego' "el ensayo termina en verde sin publicar"

nuevo "código incorrecto y luego correcto"; pide publica v9.9.9 "$H"; corre; C="$(codigo)"
da "$(( (10#$C + 1) % 1000000 ))"; corre
si '! publico && grep -q "incorrecto (1 de 3)" "$T/fila/publicar/ESTADO.md"' "un código incorrecto no publica y cuenta un intento"
da "$C"; corre; si 'publico && desplego' "el código correcto después de un error sí publica"

nuevo "código incorrecto tres veces"; pide publica v9.9.9 "$H"; corre; C="$(codigo)"
for _ in 1 2 3; do da "$(( (10#$C + 7) % 1000000 ))"; corre; done
en_rojo "tres códigos incorrectos"
da "$C"; corre; si '! publico' "después de cancelar, el código correcto ya no sirve"

nuevo "código vencido"; pide publica v9.9.9 "$H"; corre; C="$(codigo)"; AHORA=$((AHORA+1801)); da "$C"; corre
en_rojo "código vencido"

nuevo "código sin solicitud en espera"; da 123456; corre
si '[[ ! -e "$T/testigo" && -z "$(reporte)" ]]' "un código suelto no hace nada"

nuevo "archivo ALTO"; pide publica v9.9.9 "$H"; : > "$T/fila/ALTO"; corre
si '[[ ! -e "$T/testigo" && "$(correos)" == 0 ]]' "con ALTO no revisa ni manda código"

nuevo "orden desconocida"; pide borra v9.9.9 "$H"; corre; en_rojo "orden desconocida"
si '[[ "$(correos)" == 1 ]] && ! grep -q "^Código:" "$T/correos/1.txt"' "un rojo avisa por correo, sin código"
nuevo "versión mal escrita"; pide publica "v9.9" "$H"; corre; en_rojo "versión sin tres números"
nuevo "versión con comando"; pide publica 'v9.9.9; touch x' "$H"; corre; en_rojo "versión con caracteres de más"
nuevo "hash corto"; pide publica v9.9.9 "${H:0:7}"; corre; en_rojo "hash de siete caracteres"

nuevo "master en otro commit"; ( cd "$T/datos" && echo x > otro.txt && git_ add -A && git_ commit -qm otro && git_ push -q origin master 2>/dev/null && git_ reset -q --hard "$H" )
pide publica v9.9.9 "$H"; corre; en_rojo "master avanzó"

nuevo "etiqueta inexistente"; ( cd "$T/datos" && sed -i.bak 's/v9.9.9/v9.9.8/g' 05_scripts/manifest.json && rm -f 05_scripts/manifest.json.bak && git_ commit -qam "v9.9.8 sin etiqueta" && git_ push -q origin master 2>/dev/null )
pide publica v9.9.8 "$(git -C "$T/datos" rev-parse HEAD)"; corre; en_rojo "versión sin etiqueta"

nuevo "manifest de otra versión"; ( cd "$T/datos" && sed -i.bak 's/"version": "v9.9.9"/"version": "v9.9.7"/' 05_scripts/manifest.json && rm -f 05_scripts/manifest.json.bak && git_ commit -qam "manifest distinto" && git_ push -q origin master 2>/dev/null )
pide publica v9.9.9 "$(git -C "$T/datos" rev-parse HEAD)"; corre; en_rojo "manifest que no dice la versión"

nuevo "cambios sin guardar"; echo "{}" > "$T/datos/05_scripts/manifest.json"; pide publica v9.9.9 "$H"; corre; en_rojo "árbol sucio"
nuevo "fuera de master"; git_ -C "$T/datos" checkout -q -b otra; pide publica v9.9.9 "$H"; corre; en_rojo "rama distinta de master"
nuevo "sin marca de clon"; rm -f "$T/datos/.clon-desarrollo"; pide publica v9.9.9 "$H"; corre; en_rojo "clon sin .clon-desarrollo"

nuevo "revisiones en rojo"; echo "1 12" > "$T/checks"; pide publica v9.9.9 "$H"; corre; en_rojo "una revisión de GitHub sin verde"
nuevo "sin revisiones"; echo "0 0" > "$T/checks"; pide publica v9.9.9 "$H"; corre; en_rojo "ninguna revisión de GitHub"
nuevo "revisiones ilegibles"; : > "$T/checks"; pide publica v9.9.9 "$H"; corre; en_rojo "GitHub no contestó"

nuevo "compuertas en rojo"; : > "$T/testigo.falla-check"; pide publica v9.9.9 "$H"; corre; en_rojo "publicar.sh --check falla"
si '! grep -q "^Código:" "$T"/correos/*.txt' "con las compuertas en rojo no se manda código"
nuevo "ensayo del despliegue en rojo"; : > "$T/testigo.falla-ensayo"; pide publica v9.9.9 "$H"; corre; en_rojo "publicar-vps.sh --dry-run falla"

nuevo "el correo no sale"; : > "$T/falla-correo"; pide publica v9.9.9 "$H"; corre; en_rojo "no se pudo enviar el código"
si '[[ -z "$(find "$T/casa/estado" -name "*.codigo")" ]]' "si el correo no sale, no queda ningún código vivo"

nuevo "master se mueve después del código"; pide publica v9.9.9 "$H"; corre; C="$(codigo)"
( cd "$T/datos" && git_ clone -q "$T/origen.git" "$T/otro" 2>/dev/null && cd "$T/otro" && git_ checkout -q master && echo y > y.txt && git_ add -A && git_ commit -qm y && git_ push -q origin master 2>/dev/null )
da "$C"; corre; en_rojo "master cambió entre el código y la publicación"

nuevo "publicar.sh falla"; : > "$T/testigo.falla-publicar"; pide publica v9.9.9 "$H"; corre; da "$(codigo)"; corre
si 'reporte | head -1 | grep -q "^Resultado: rojo" && ! desplego' "si publicar.sh falla, no se despliega"
nuevo "el despliegue falla"; : > "$T/testigo.falla-publicar-vps"; pide publica v9.9.9 "$H"; corre; da "$(codigo)"; corre
si 'reporte | head -1 | grep -q "^Resultado: rojo"' "si el despliegue falla, el reporte sale en rojo"
nuevo "el sitio reporta otro commit"; printf 'OK\nCommit: %040d\nVersion: v9.9.9\n' 0 > "$T/salud"; pide publica v9.9.9 "$H"; corre; da "$(codigo)"; corre
si 'reporte | head -1 | grep -q "^Resultado: rojo" && reporte | grep -q "el sitio no reporta"' "si el sitio no reporta el commit, rojo"

nuevo "interrumpido a medias"; pide publica v9.9.9 "$H"; corre
id="$(shasum -a 256 < "$T/fila/publicar/SOLICITUD.md" | cut -c1-16)"; echo publicando > "$T/casa/estado/$id.fase"; n="$(wc -l < "$T/testigo")"; corre
si 'reporte | head -1 | grep -q "^Resultado: rojo" && [[ "$(wc -l < "$T/testigo")" == "$n" ]]' "una publicación interrumpida no se repite sola"

# --- orden «prepara»: corre ritual.sh sobre una versión que master ya declara y que aún no tiene etiqueta; no pide código ---
version_nueva() {  # master pasa a declarar v9.10.0, sin etiqueta
    ( cd "$T/datos" && sed -i.bak 's/"version": "v9.9.9"/"version": "v9.10.0"/' 05_scripts/manifest.json && rm -f 05_scripts/manifest.json.bak && git_ commit -qam "v9.10.0" && git_ push -q origin master 2>/dev/null )
    H="$(git -C "$T/datos" rev-parse HEAD)"
}
con() { printf '%s\n' "$@" >> "$T/fila/publicar/SOLICITUD.md"; }

nuevo "prepara completa"; version_nueva; pide prepara v9.10.0 "$H"; corre
si '[[ "$(testigo)" == "ritual v9.10.0 --hash $H --desde merge --hasta baile --si${NL}ritual v9.10.0 --hash $H --desde sim --hasta listo --si" ]]' "prepara corre merge y baile, y luego el resto, con el hash literal"
si 'reporte | head -1 | grep -q "^Resultado: verde" && reporte | grep -q "lista para publicar"' "prepara termina en verde y dice que falta la orden de publicar"
si '! grep -q "^Código:" "$T"/correos/*.txt && [[ "$(correos)" == 1 ]]' "prepara no pide código: solo avisa el resultado"
si '! grep -q "^publicar" "$T/testigo"' "prepara no publica ni despliega"

nuevo "prepara por tramos"; version_nueva; pide prepara v9.10.0 "$H"; con "Hasta: c32" "Base nueva: sí" "Mensaje: v9.10.0 — prueba"; corre
si '[[ "$(testigo | tail -1)" == "ritual v9.10.0 --hash $H --desde sim --hasta c32 --baseline-nuevo --mensaje v9.10.0 — prueba --si" ]]' "«Hasta», «Base nueva» y «Mensaje» llegan a ritual.sh"
si 'reporte | grep -q "hasta el paso «c32»"' "el reporte dice hasta qué paso llegó"
nuevo "prepara desde un paso"; version_nueva; pide prepara v9.10.0 "$H"; con "Desde: precache"; corre
si '[[ "$(testigo)" == "ritual v9.10.0 --hash $H --desde precache --hasta listo --si" ]]' "con «Desde» corre un solo tramo, sin merge ni baile"

nuevo "prepara con etiqueta ya creada"; pide prepara v9.9.9 "$H"; corre; en_rojo "la versión ya tiene etiqueta"
si '[[ ! -e "$T/testigo" ]]' "con la etiqueta ya creada no corre ritual.sh"
nuevo "prepara sin cambio de versión"; pide prepara v9.10.0 "$H"; corre; en_rojo "master no declara esa versión"
nuevo "prepara con revisiones en rojo"; version_nueva; echo "2 12" > "$T/checks"; pide prepara v9.10.0 "$H"; corre; en_rojo "revisiones sin verde"
nuevo "prepara con paso inventado"; version_nueva; pide prepara v9.10.0 "$H"; con "Desde: borrar"; corre; en_rojo "«Desde» que no es un paso"
si '[[ ! -e "$T/testigo" ]]' "con un paso inventado no corre nada"
nuevo "prepara: falla el baile"; version_nueva; : > "$T/testigo.falla-baile"; pide prepara v9.10.0 "$H"; corre; en_rojo "baile en rojo"
si '[[ "$(wc -l < "$T/testigo" | tr -d " ")" == 1 ]]' "si el baile falla, no corre Stata"
nuevo "prepara: falla la corrida"; version_nueva; : > "$T/testigo.falla-ritual"; pide prepara v9.10.0 "$H"; corre; en_rojo "ritual en rojo"
nuevo "prepara interrumpida"; version_nueva; pide prepara v9.10.0 "$H"
id="$(shasum -a 256 < "$T/fila/publicar/SOLICITUD.md" | cut -c1-16)"; mkdir -p "$T/casa/estado"; echo preparando > "$T/casa/estado/$id.fase"; corre
si 'reporte | head -1 | grep -q "^Resultado: rojo" && [[ ! -e "$T/testigo" ]]' "una preparación interrumpida no se repite sola"
nuevo "prepara y luego publica"; version_nueva; pide prepara v9.10.0 "$H"; corre
( cd "$T/datos" && git_ tag -a v9.10.0 -m "v9.10.0" && git_ push -q origin v9.10.0 2>/dev/null ); printf 'OK\nCommit: %s\nVersion: v9.10.0\n' "$H" > "$T/salud"
pide publica v9.10.0 "$H" "2026-12-28 11:00"; corre; da "$(sed -n 's/^Código: //p' "$T"/correos/*.txt | head -1)"; corre
si 'grep -qE "^publicar v9\.10\.0$" "$T/testigo" && grep -qE "^publicar-vps v9\.10 --force$" "$T/testigo"' "después de preparar, «publica» pide código y publica"

echo "prueba-publicador: $bien comprobaciones en verde, $mal en rojo."
(( mal == 0 )) || exit 1
exit 0
