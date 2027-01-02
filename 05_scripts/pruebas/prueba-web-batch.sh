#!/usr/bin/env bash
# =============================================================================
# prueba-web-batch.sh — paridad web/batch del «Calcular» default (FLAG-5, v8.14)
# =============================================================================
# El sitio arma el escenario default con users/ricardo/output.txt (lo que escribió SIM.do con
# nographs + output) y Web.Stata.do lo devuelve al motor como {{llaves}}. La promesa es que ese
# «Calcular» default reproduce EXACTAMENTE el output.txt del batch: las 47 llaves que publica
# output.do, idénticas como cadena. En v8.12.4 diferían 5 (CRECPIB/CRECDEF redondeados a un decimal,
# la tasa efectiva a tres, y el `if k != 0` de SIM.do §7 que el web no tenía). SIM.do es canónico;
# el web se alinea; este gate lo mide.
#
# Qué hace (lo mismo que calculaStata.php, sin PHP; receta de perfilar-web.sh):
#   1. escenario.json = el formulario default leído de <root>/users/ricardo/output.txt
#      (perfilar-web.py escenario: mismo mapeo que stataCalcula.js y mismo lee_numero del PHP);
#   2. <root>/users/<id>/<id>.do = Web.Stata.do con las {{llaves}} sustituidas en el orden del PHP
#      (perfilar-web.py generar) y el SITE apuntando a <root>;
#   3. cd users/<id> && stata -b do <id>.do  (TOUCH-DOWN obligatorio);
#   4. compara users/<id>/output.txt con users/ricardo/output.txt llave por llave (misma unión de
#      continuaciones que cargaDefault.php): mismo conjunto de llaves y cada vector idéntico como
#      cadena. Escribe <evidencia>/test-web-batch.md con la tabla (llave, posiciones distintas,
#      Δ relativo máximo).
#
# Uso: bash 05_scripts/pruebas/prueba-web-batch.sh [--root <clon con master/, raw/, users/ricardo/>] [--id <usuario web>]
#        [--stata <ruta stata-se>] [--evidencia <dir>] [--conservar] [--regla-de-tres [--solo-medir]]
#   --root       default: este clon. Exige users/ricardo/{output.txt, bootstraps/<B>/*RECprom.dta, cache/sello.txt}
#                y master/ (una corrida completa de SIM.do, como la del ritual).
#   --id         usuario de la corrida web (default webbatch); se borra al final salvo --conservar.
#   --evidencia  default <root>/users/_perf/test-web-batch-<fecha>/ (con --regla-de-tres, test-regla-de-tres-<fecha>/).
# Exit 0 = 47/47 llaves idénticas (46 + CUADRATURA desde v8.15.0; v8.15.1: Web.Stata.do §7.3 carga master/<anioenigh>/cuadratura.do); 1 = alguna difiere o la corrida no llegó al TOUCH-DOWN; 2 = faltan insumos.
# Gate de sesión (runbook §11): necesita Stata; no corre en CI.
#
# --regla-de-tres — los submódulos del sitio, ISR (01_modulos/ISR_Mod.do) e IVA (01_modulos/IVA_Mod.do), con los cocientes de
#   master/isr-cocientes.do y master/iva-cociente.do
#   Qué hace: en vez de la paridad de las 47 llaves, corre «Calcular» con un submódulo encendido (moduloCambio o moduloCambioIva = 1)
#   y comprueba la regla de tres: resultado = módulo con los parámetros de la persona × (cifra de Hacienda / módulo con los
#   parámetros por omisión). Diecinueve casos: uno estático y dieciocho que salen de quince corridas de Stata; escribe <evidencia>/regla-de-tres.md.
#     0  estático, sin Stata: las tasas por omisión del formulario (value= de ISRTASA0..10 en index.php e index-en.php)
#        son las que usa esta prueba (ISRTASA_HTML de perfilar-web.py). Si alguien cambia una y no la otra, falla aquí.
#        Desde el 30-dic-2026 también los límites y las cuotas fijas que pinta el formulario, contra 01_modulos/ISR_Tarifa.do:
#        la página traía los límites de una tarifa anterior y nada lo acusaba.
#     1  sin cambios: ISR de salarios, de personas físicas y de personas morales, y cuotas del IMSS, dan la cifra de
#        Hacienda a 1e-9 antes de redondear (línea ISRMOD del log) e iguales a tres decimales (INGRESOS de output.txt).
#     3  con un cambio: la última tasa de la tarifa pasa a 36. El ISR de salarios y el de personas físicas suben; las
#        cuotas no se mueven y el ISR de personas morales no se mueve más de lo que se mueva el subsidio al empleo.
#     4a control negativo: sin el archivo de cocientes, el módulo se detiene con su mensaje.
#     4b control negativo: con el cociente del ISR de salarios alterado en 1 %, el caso 1 sale en rojo.
#     4c control negativo: con el año de otro Paquete en el archivo, el módulo se detiene con su mensaje.
#     5  IVA sin cambios: da la cifra de la Ley de Ingresos a 1e-9 antes de redondear (línea IVAMOD del log), y todas las
#        llaves de output.txt son las del batch.
#     6  IVA con la tasa general en 17; 7 con «Consumo fuera del hogar» a tasa cero; 8 con cinco puntos menos de
#        informalidad. La recaudación se mueve en la proporción que se calcula aparte, sin el módulo, y el ISR y las cuotas no
#        se mueven. Tolerancia 1e-9; en el 7, 1e-6, porque la parte de esa categoría sale de un cuadro con tres decimales.
#     9a, 9b y 9c: los controles negativos de 4a, 4b y 4c, sobre iva-cociente.do. El 9b altera el cociente del IVA en 1 %.
#     10a y 11a tasa tope del IVA, con 16 y con 10: todo gravado y sin informalidad, el IVA entre el gasto da t/(1+t), a 1e-9. Antes del cociente.
#     10b y 11b ISR de salarios con una tasa pareja, de 30 y de 20, sin deducciones personales, cuotas, subsidio ni informalidad: entre su base
#        gravable da la tasa, a 1e-9. Antes del cociente, y sin contar los centavos que la tarifa deja sin gravar entre renglones.
#     12a y 12b controles negativos: con una categoría exenta (Mascotas), el 10a sale en rojo por debajo; con la última tasa en 31, el 10b, por arriba.
#   Pruebas apagadas: las mismas dos propiedades donde hoy no se cumplen: después del cociente, en personas físicas, con los juegos adentro y con los
#     centavos. Se miden y se imprimen con su razón, y no deciden. --con-apagadas las cuenta como casos. Mide prueba-tasa-tope.do. Lo pidió
#     Ricardo Cantú el 2-ene-2027.
#   Los controles corren sobre una raíz espejo temporal (enlaces simbólicos a <root>, con una copia propia del archivo):
#   nunca tocan los cocientes de master/. Un control que truena por otra causa no cuenta como corrido, y la prueba es
#   roja. No hay caso 2: «sin cambios y con el submódulo apagado» es la paridad de 47 llaves, la prueba sin esta opción.
#   Cuándo cambió y quién lo aprobó: 29-dic-2026; método aprobado por Ricardo Cantú el 28-dic-2026. Los casos del IVA, 1-ene-2027,
#   con la misma decisión.
#   Dónde se usa: ritual.sh, paso web, siempre después de la paridad. Si falla, no hay versión.
#   Exit 0 = los diecinueve casos corrieron y pasaron; 1 = alguno falló o no corrió; 2 = faltan insumos.
# --con-apagadas (solo con --regla-de-tres, sin --solo-medir): las pruebas apagadas también deciden. Sirve para encenderlas cuando cambie el módulo.
# --a-la-vez <1 a 3> (solo con --regla-de-tres; default 3): cuántas corridas de Stata van al mismo tiempo. Son independientes: cada
#   una escribe en su carpeta de users/. Con 1 van en fila, para comparar los segundos entre versiones. 1-ene-2027.
# --solo-medir (solo con --regla-de-tres): corre únicamente «Calcular» sin cambios y con los dos submódulos encendidos, imprime
#   las cinco cifras contra las de Hacienda y los segundos que tardó, y no decide: exit 0 si llegó al TOUCH-DOWN. No
#   exige los archivos de cocientes, así que mide también un módulo anterior a la regla de tres.
# --cambio llave=valor[,llave=valor...] (solo con --solo-medir; se puede repetir): una corrida más por cada --cambio, con esos
#   campos del formulario cambiados. Ej.: --cambio ISRMORA0=35 --cambio CSSIMSS15=6.15
#   Qué hace: imprime cada cifra antes de redondear, sin el cambio y con él. La evidencia queda en <evidencia>/m1, m2, ...
#   Por qué: para comparar el sitio antes y después de tocar el motor hay que correr los mismos cambios las dos veces.
#   Cuándo cambió y quién lo aprobó: 31-dic-2026, con el retiro de la informalidad de personas morales, que decidió Ricardo Cantú el
#   30-dic-2026.
#   Dónde se usa: a mano, en las sesiones que tocan ISR_Mod.do. ritual.sh no la llama.
# =============================================================================
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git -C "$HERE" rev-parse --show-toplevel 2>/dev/null || dirname "$(dirname "$HERE")")"
ROOT="$REPO_ROOT"; ID="webbatch"; EVID=""; CONSERVAR=false; REGLA=false; MEDIR=false; CAMBIOS=(); A_LA_VEZ=3; APAGADAS=0
STATA="${STATA:-/Applications/StataNow/StataSE.app/Contents/MacOS/stata-se}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --root) ROOT="$2"; shift 2 ;;
        --id) ID="$2"; shift 2 ;;
        --stata) STATA="$2"; shift 2 ;;
        --evidencia) EVID="$2"; shift 2 ;;
        --conservar) CONSERVAR=true; shift ;;
        --regla-de-tres) REGLA=true; shift ;;
        --solo-medir) MEDIR=true; shift ;;
        --cambio) CAMBIOS+=("$2"); shift 2 ;;
        --a-la-vez) A_LA_VEZ="$2"; shift 2 ;;
        --con-apagadas) APAGADAS=1; shift ;;
        *) echo "Argumento desconocido: $1" >&2; exit 2 ;;
    esac
done
if $MEDIR && ! $REGLA; then echo "--solo-medir solo vale con --regla-de-tres" >&2; exit 2; fi
if (( APAGADAS )) && { ! $REGLA || $MEDIR; }; then echo "--con-apagadas solo vale con --regla-de-tres, sin --solo-medir" >&2; exit 2; fi
[[ "$A_LA_VEZ" =~ ^[1-3]$ ]] || { echo "--a-la-vez va de 1 a 3 (con más, las corridas de Stata compiten por la memoria)" >&2; exit 2; }
if (( ${#CAMBIOS[@]} )) && ! $MEDIR; then echo "--cambio solo vale con --solo-medir" >&2; exit 2; fi
ROOT="$(cd "$ROOT" && pwd)"
PY="$HERE/perfilar-web.py"
TEMPLATE="$ROOT/01_modulos/Web.Stata.do"
die() { echo "test-web-batch: $*" >&2; exit 2; }
[[ -x "$STATA" ]] || die "no hay Stata en $STATA (usa --stata o la variable STATA)"
[[ -f "$TEMPLATE" ]] || die "no existe $TEMPLATE"
[[ -f "$ROOT/master/LIF.dta" && -f "$ROOT/master/perfiles2027.dta" ]] || die "falta master/ en $ROOT (LIF.dta, perfiles2027.dta): corre SIM.do completo primero"
BATCH="$ROOT/users/ricardo/output.txt"
[[ -s "$BATCH" ]] || die "falta $BATCH (el output.txt del batch; SIM.do con nographs + output)"
B_WEB="$(sed -nE 's/^global bootstrap "([0-9]+)".*/\1/p' "$TEMPLATE" | head -1)"
N_PROM="$(find "$ROOT/users/ricardo/bootstraps/${B_WEB:-250}" -maxdepth 1 -name '*RECprom.dta' 2>/dev/null | wc -l | tr -d ' ')"
[[ "$N_PROM" -gt 0 ]] || die "no hay $ROOT/users/ricardo/bootstraps/${B_WEB:-250}/*RECprom.dta (escenario base de FiscalGap)"
[[ -f "$ROOT/users/ricardo/cache/sello.txt" ]] || die "no hay $ROOT/users/ricardo/cache/sello.txt (Precache, SIM.do §5.1b)"
[[ "$ID" != "ricardo" ]] || die "--id no puede ser ricardo (es el batch de referencia)"
if [[ -z "$EVID" ]]; then
    if $REGLA; then EVID="$ROOT/users/_perf/test-regla-de-tres-$(date +%Y-%m-%d)"; else EVID="$ROOT/users/_perf/test-web-batch-$(date +%Y-%m-%d)"; fi
fi
mkdir -p "$EVID"
EVID="$(cd "$EVID" && pwd)"
log() { echo "[test-web-batch $(date +%H:%M:%S)] $*"; }
log "root=$ROOT  id=$ID  evidencia=$EVID  RECprom=$N_PROM  stata=$STATA"

python3 "$PY" escenario "$BATCH" > "$EVID/escenario.json" || die "no se pudo construir el escenario default desde $BATCH"

# =============================================================================
# --regla-de-tres (qué comprueba, caso por caso: encabezado de este archivo)
# =============================================================================
if $REGLA; then
    COC="$ROOT/master/isr-cocientes.do"
    COCIVA="$ROOT/master/iva-cociente.do"
    SITIO="$ROOT/04_1_simuladorfiscal.ciep.mx"
    $MEDIR || [[ -s "$COC" ]] || die "falta $COC (cocientes de la regla de tres; los escribe SIM.do §4.4b): corre SIM.do completo primero"
    $MEDIR || [[ -s "$COCIVA" ]] || die "falta $COCIVA (cociente del IVA; lo escribe SIM.do §4.5b): corre SIM.do completo primero"
    variante() {   # variante <salida.json> [llave=valor ...]: el escenario default con el submódulo ISR encendido y los cambios pedidos; moduloCambio=0 lo apaga y moduloCambioIva=1 enciende el del IVA
        python3 - "$EVID/escenario.json" "$@" <<'PYEOF'
import json, sys
e = json.load(open(sys.argv[1], encoding='utf-8'))
e['moduloCambio'] = '1'                       # lo que stataCalcula.js pone en el campo oculto al tocar un parámetro del ISR o de las cuotas
for kv in sys.argv[3:]:
    k, v = kv.split('=', 1)
    if k not in e:
        sys.exit('llave desconocida en el escenario: ' + k)
    e[k] = v
json.dump(e, open(sys.argv[2], 'w', encoding='utf-8'), indent=1, sort_keys=True)
PYEOF
    }
    correr_web() {   # correr_web <caso> <sufijo del id> <escenario.json> [raíz] [tope]: lo que hace calculaStata.php; evidencia en <evidencia>/<caso>/. Con tope, al final mide la tasa (prueba-tasa-tope.do)
        local caso="$1" id="$ID$2" esc="$3" raiz="${4:-$ROOT}" dir t0
        dir="$ROOT/users/$id"
        rm -rf "$dir" "$EVID/$caso"; mkdir -p "$dir" "$EVID/$caso"
        python3 "$PY" generar "$TEMPLATE" "$dir/$id.do" "$raiz" "$id" "$esc" || die "generar $id"
        if [[ "${5:-}" == tope ]]; then printf '\nnoisily run "%s/prueba-tasa-tope.do"\n' "$HERE" >> "$dir/$id.do"; fi
        t0=$(date +%s)
        ( cd "$dir" && "$STATA" -b do "$id.do" < /dev/null >/dev/null 2>&1 )
        echo "$(( $(date +%s) - t0 ))" > "$EVID/$caso/segundos.txt"
        cp "$dir/$id.do" "$EVID/$caso/corrida.do" 2>/dev/null
        cp "$dir/$id.log" "$EVID/$caso/corrida.log" 2>/dev/null
        cp "$dir/output.txt" "$EVID/$caso/output.txt" 2>/dev/null
        $CONSERVAR || rm -rf "$dir"
        log "$caso: $(cat "$EVID/$caso/segundos.txt") s de pared"
    }
    lanzar() {   # lanzar <argumentos de correr_web>: la corrida va aparte; espera si ya hay A_LA_VEZ corriendo. Cada una escribe solo en users/<id>/ y en su carpeta de evidencia
        while (( $(jobs -rp | wc -l) >= A_LA_VEZ )); do sleep 1; done
        correr_web "$@" &
    }
    raiz_espejo() {   # raiz_espejo <dir> <archivo>: enlaces a todo <root> salvo master/, que es una carpeta propia con enlaces a todo salvo <archivo>, el de cocientes
        local d="$1" f="$2" e
        mkdir -p "$d/master" || return 1
        for e in "$ROOT"/*; do [[ "$(basename "$e")" == master ]] || ln -s "$e" "$d/" || return 1; done
        for e in "$ROOT"/master/*; do [[ "$(basename "$e")" == "$f" ]] || ln -s "$e" "$d/master/" || return 1; done
    }
    alterar() {   # alterar <archivo> <escalar del cociente> <escalar del año> <copia con el cociente 1 % arriba> <copia con el Paquete del año anterior>
        python3 - "$PY" "$@" <<'PYEOF'
import importlib.util, re, sys
py, src, coc, anio, alterado, otro_anio = sys.argv[1:7]
s = importlib.util.spec_from_file_location('pw', py); pw = importlib.util.module_from_spec(s); s.loader.exec_module(pw)
t = open(src, encoding='utf-8').read()
m = re.search(r'^scalar %s = (\S+)' % coc, t, re.M)
a = re.search(r'^scalar %s = (\d+)' % anio, t, re.M)
if not m or not a:
    sys.exit('%s no trae %s o %s' % (src, coc, anio))
open(alterado, 'w', encoding='utf-8').write(t[:m.start(1)] + repr(pw.hex_stata(m.group(1)) * 1.01) + t[m.end(1):])
open(otro_anio, 'w', encoding='utf-8').write(t[:a.start(1)] + str(int(a.group(1)) - 1) + t[a.end(1):])
PYEOF
    }

    cp "$BATCH" "$EVID/output-batch.txt"
    if $MEDIR; then ENCENDIDO=(moduloCambioIva=1); else ENCENDIDO=(moduloCambioIva=0); fi   # al medir, los dos submódulos; en la prueba, cada uno por su lado
    variante "$EVID/escenario-sin-cambios.json" "${ENCENDIDO[@]}" || die "no pude armar el escenario sin cambios"
    lanzar 1-sin-cambios rt1 "$EVID/escenario-sin-cambios.json"
    if (( ${#CAMBIOS[@]} )); then   # --cambio: una corrida por cada uno, m1, m2, ...
        for i in "${!CAMBIOS[@]}"; do
            m="m$((i + 1))"
            IFS=',' read -r -a KV <<< "${CAMBIOS[$i]}"
            variante "$EVID/escenario-$m.json" "${ENCENDIDO[@]}" "${KV[@]}" || die "no pude armar el escenario ${CAMBIOS[$i]}"
            lanzar "$m" "rt$m" "$EVID/escenario-$m.json"
        done
    fi
    if ! $MEDIR; then
        cp "$COC" "$COCIVA" "$EVID/"
        variante "$EVID/escenario-tasa-36.json" ISRTASA10=36.00 || die "no pude armar el escenario con la tasa de 36"
        # IVA: el submódulo del ISR apagado y el del IVA encendido. La informalidad parte de la que trae el formulario (IVAT12)
        INF_MENOS="$(python3 -c 'import json, sys; print("%.1f" % (float(json.load(open(sys.argv[1]))["IVAT12"]) - 5))' "$EVID/escenario.json")" || die "el escenario no trae la informalidad del IVA (IVAT12)"
        IVA_SOLO=(moduloCambio=0 moduloCambioIva=1)
        variante "$EVID/escenario-iva-sin-cambios.json" "${IVA_SOLO[@]}" || die "no pude armar el escenario del IVA sin cambios"
        variante "$EVID/escenario-iva-tasa-17.json" "${IVA_SOLO[@]}" IVAT0=17.00 || die "no pude armar el escenario del IVA con la tasa de 17"
        variante "$EVID/escenario-iva-fuera-del-hogar.json" "${IVA_SOLO[@]}" IVAT5=1 || die "no pude armar el escenario del consumo fuera del hogar a tasa cero"
        variante "$EVID/escenario-iva-informalidad.json" "${IVA_SOLO[@]}" "IVAT12=$INF_MENOS" || die "no pude armar el escenario de la informalidad del IVA"
        # Tasa tope (casos 10 a 12): los dos submódulos encendidos, todo gravado, una sola tasa en la tarifa y en cero lo demás que pide el formulario
        tope() {   # tope <salida.json> <tasa del IVA> <tasa pareja del ISR> [llave=valor ...]: el escenario de tasa tope; lo último cambia una llave
            local sale="$1" iva="$2" isr="$3" i; shift 3
            local kv=(moduloCambioIva=1 "IVAT0=$iva" IVAT12=0 DED0=0 DED1=0 DED2=0 DED3=0)
            for i in {1..11}; do kv+=("IVAT$i=3"); done
            for i in {0..10}; do kv+=("ISRTASA$i=$isr" "SE$i=0"); done
            for i in {0..20}; do kv+=("CSSIMSS$i=0"); done
            for i in {0..23}; do kv+=("CSSISSSTE$i=0"); done
            variante "$sale" "${kv[@]}" "$@"
        }
        tope "$EVID/escenario-tope-16-30.json" 16 30 || die "no pude armar el escenario de tasa tope, 16 y 30"
        tope "$EVID/escenario-tope-10-20.json" 10 20 || die "no pude armar el escenario de tasa tope, 10 y 20"
        tope "$EVID/escenario-tope-control.json" 16 30 IVAT6=2 ISRTASA10=31 || die "no pude armar el control de la tasa tope"
        # Controles negativos: cada uno en su raíz espejo, con su propia copia (o sin copia) del archivo de cocientes que le toca
        ESPEJOS="$(mktemp -d "${TMPDIR:-/tmp}/regla-de-tres.XXXXXX")" || die "no pude crear la carpeta temporal de los controles"
        trap 'wait; rm -rf "$ESPEJOS"' EXIT
        for c in 4a-sin-archivo 4b-cociente-alterado 4c-anio-distinto; do raiz_espejo "$ESPEJOS/$c" isr-cocientes.do || die "no pude armar la raíz espejo de $c"; done
        for c in 9a-iva-sin-archivo 9b-iva-cociente-alterado 9c-iva-anio-distinto; do raiz_espejo "$ESPEJOS/$c" iva-cociente.do || die "no pude armar la raíz espejo de $c"; done
        alterar "$COC" ISRCocISRAS ISRCocAnio "$ESPEJOS/4b-cociente-alterado/master/isr-cocientes.do" "$ESPEJOS/4c-anio-distinto/master/isr-cocientes.do" || die "no pude alterar las copias del archivo de cocientes"
        alterar "$COCIVA" IVACoc IVACocAnio "$ESPEJOS/9b-iva-cociente-alterado/master/iva-cociente.do" "$ESPEJOS/9c-iva-anio-distinto/master/iva-cociente.do" || die "no pude alterar las copias del cociente del IVA"
        cp "$ESPEJOS/4b-cociente-alterado/master/isr-cocientes.do" "$EVID/isr-cocientes-4b-cociente-alterado.do"
        cp "$ESPEJOS/4c-anio-distinto/master/isr-cocientes.do" "$EVID/isr-cocientes-4c-anio-distinto.do"
        cp "$ESPEJOS/9b-iva-cociente-alterado/master/iva-cociente.do" "$EVID/iva-cociente-9b-cociente-alterado.do"
        cp "$ESPEJOS/9c-iva-anio-distinto/master/iva-cociente.do" "$EVID/iva-cociente-9c-anio-distinto.do"
        lanzar 3-tasa-36 rt3 "$EVID/escenario-tasa-36.json"
        lanzar 4a-sin-archivo rt4a "$EVID/escenario-sin-cambios.json" "$ESPEJOS/4a-sin-archivo"
        lanzar 4b-cociente-alterado rt4b "$EVID/escenario-sin-cambios.json" "$ESPEJOS/4b-cociente-alterado"
        lanzar 4c-anio-distinto rt4c "$EVID/escenario-sin-cambios.json" "$ESPEJOS/4c-anio-distinto"
        lanzar 5-iva-sin-cambios rt5 "$EVID/escenario-iva-sin-cambios.json"
        lanzar 6-iva-tasa-17 rt6 "$EVID/escenario-iva-tasa-17.json"
        lanzar 7-iva-fuera-del-hogar rt7 "$EVID/escenario-iva-fuera-del-hogar.json"
        lanzar 8-iva-informalidad rt8 "$EVID/escenario-iva-informalidad.json"
        lanzar 9a-iva-sin-archivo rt9a "$EVID/escenario-iva-sin-cambios.json" "$ESPEJOS/9a-iva-sin-archivo"
        lanzar 9b-iva-cociente-alterado rt9b "$EVID/escenario-iva-sin-cambios.json" "$ESPEJOS/9b-iva-cociente-alterado"
        lanzar 9c-iva-anio-distinto rt9c "$EVID/escenario-iva-sin-cambios.json" "$ESPEJOS/9c-iva-anio-distinto"
        lanzar 10-tope-16-30 rt10 "$EVID/escenario-tope-16-30.json" "$ROOT" tope
        lanzar 11-tope-10-20 rt11 "$EVID/escenario-tope-10-20.json" "$ROOT" tope
        lanzar 12-tope-control rt12 "$EVID/escenario-tope-control.json" "$ROOT" tope
    fi
    wait   # todas las corridas terminan antes de leer la evidencia

    CON_APAGADAS="$APAGADAS" python3 - "$PY" "$EVID" "$COC" "$SITIO" "$($MEDIR && echo 1 || echo 0)" "$COCIVA" "$A_LA_VEZ" ${CAMBIOS[@]+"${CAMBIOS[@]}"} <<'PYEOF'
import importlib.util, json, os, re, sys
py, evid, coc, sitio, medir = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5] == '1'
cociva, a_la_vez = sys.argv[6], sys.argv[7]
cambios = sys.argv[8:]   # --cambio, en orden: el primero es la corrida m1
s = importlib.util.spec_from_file_location('pw', py); pw = importlib.util.module_from_spec(s); s.loader.exec_module(pw)
TOL = 1e-9
# (escalar del motor, rótulo, posición en la llave INGRESOS de output.txt)
CONCEPTOS = [('ISRAS', 'ISR de salarios', 0), ('ISRPF', 'ISR de personas físicas', 1),
             ('ISRPM', 'ISR de personas morales', 4), ('CUOTAS', 'Cuotas del IMSS', 2)]
CON_IVA = CONCEPTOS + [('IVA', 'IVA', 7)]
MARCA_SIN_ARCHIVO = 'ISR_Mod: sin archivo de cocientes'
MARCA_OTRO_ANIO = 'ISR_Mod: cocientes de otro Paquete'
MARCA_IVA_SIN_ARCHIVO = 'IVA_Mod: sin archivo de cociente'
MARCA_IVA_OTRO_ANIO = 'IVA_Mod: cociente de otro Paquete'

def corrida(caso):
    d = os.path.join(evid, caso)
    r = {'caso': caso, 'log': '', 'out': None, 'mod': {}, 'segs': None, 'segs_mod': None, 'segs_iva': None, 'pared': None, 'rc': None}
    p = os.path.join(d, 'corrida.log')
    if os.path.isfile(p):
        r['log'] = open(p, encoding='utf-8', errors='replace').read()
    po = os.path.join(d, 'output.txt')
    r['td'] = 'TOUCH-DOWN' in r['log'] and os.path.isfile(po) and os.path.getsize(po) > 0
    if r['td']:
        r['out'] = pw.leer_output(po)
    for m in re.finditer(r'^\s*(?:ISRMOD|IVAMOD)\|(\w+)\|(\S+)\|(\S+)\s*$', r['log'], re.M):   # ISRMOD|concepto|resultado|módulo sin cociente, en %21x; IVAMOD, igual
        r['mod'][m.group(1)] = (pw.hex_stata(m.group(2)), pw.hex_stata(m.group(3)))
    m = re.search(r'TOUCH-DOWN!!!\s+([\d.]+)\s+segs', r['log'])
    r['segs'] = float(m.group(1)) if m else None
    for clave, marca in (('segs_mod', 'MODULO: ISR'), ('segs_iva', 'MODULO: IVA')):
        i = r['log'].find(marca)
        m = re.search(r'([\d.]+)\s+segs', r['log'][i:]) if i >= 0 else None
        r[clave] = float(m.group(1)) if m else None
    m = re.search(r'^r\((\d+)\);', r['log'], re.M)
    r['rc'] = int(m.group(1)) if m else None
    ps = os.path.join(d, 'segundos.txt')
    if os.path.isfile(ps):
        r['pared'] = open(ps).read().strip()
    return r

def por_que_no(r):
    if not r['log']:
        return 'Stata no dejó log'
    return 'sin TOUCH-DOWN' + (', r(%d)' % r['rc'] if r['rc'] else '')

def tabla(cab, filas, der):
    """Tabla de markdown con columnas alineadas; der = columnas numéricas (a la derecha)."""
    an = [max(len(str(x)) for x in col) for col in zip(cab, *filas)]
    def linea(f):
        return '| ' + ' | '.join(str(x).rjust(an[i]) if i in der else str(x).ljust(an[i]) for i, x in enumerate(f)) + ' |'
    sep = '|' + '|'.join(('-' * (an[i] + 1) + ':') if i in der else ('-' * (an[i] + 2)) for i in range(len(cab))) + '|'
    return [linea(cab), sep] + [linea(f) for f in filas]

def tiempos(rs):
    f = [(r['caso'], r['pared'] or '—', '%.1f' % r['segs'] if r['segs'] is not None else '—',
          '%.1f' % r['segs_mod'] if r['segs_mod'] is not None else '—',
          '%.1f' % r['segs_iva'] if r['segs_iva'] is not None else '—') for r in rs]
    return tabla(['Caso', 'Pared, s', 'Calcular, s ^1', 'Submódulo ISR, s ^2', 'Submódulo IVA, s ^2'], f, {1, 2, 3, 4}) + ['',
        'Corridas a la vez, como máximo: %s. Para comparar segundos entre versiones, `--a-la-vez 1`.' % a_la_vez, '',
        '^1 Lo que Stata reporta al llegar al TOUCH-DOWN. Un caso que se detiene no llega.',
        '^2 Lo que `ISR_Mod.do` o `IVA_Mod.do` reporta al terminar.']

batch = pw.leer_output(os.path.join(evid, 'output-batch.txt'))
r1 = corrida('1-sin-cambios')
L = []

# ---------------------------------------------------------------- --solo-medir: no decide
if medir:
    L += ['# «Calcular» sin cambios y con los submódulos ISR e IVA encendidos: solo medición', '']
    if not r1['td']:
        print('ROJO   la corrida no llegó al TOUCH-DOWN: %s (ver %s/1-sin-cambios/corrida.log)' % (por_que_no(r1), evid))
        sys.exit(1)
    filas = []
    for k, rot, i in CON_IVA:
        h, w = batch['INGRESOS'][i], r1['out']['INGRESOS'][i]
        fila = [rot, h, w, '%+.3f' % (float(w) - float(h))]
        if r1['mod']:
            fila.append('%.9f' % r1['mod'][k][0] if k in r1['mod'] else '—')
        filas.append(fila)
    cab = ['Concepto', 'Hacienda ^1', 'Sitio ^2', 'Diferencia']
    if r1['mod']:
        cab.append('Sitio antes de redondear')
    L += ['Cifras en % del PIB.', ''] + tabla(cab, filas, {1, 2, 3, 4}) + ['',
          '^1 Llave `INGRESOS` del `output.txt` del batch: lo que el sitio muestra antes de «Calcular».',
          '^2 Llave `INGRESOS` del `output.txt` de «Calcular» con `moduloCambio = 1`, `moduloCambioIva = 1` y ningún parámetro cambiado.', '']
    rs = [r1]
    for n, cambio in enumerate(cambios, 1):
        r = corrida('m%d' % n)
        if not r['td'] or any(k not in r['mod'] or k not in r1['mod'] for k, _, _ in CONCEPTOS):
            print('ROJO   el cambio %s no dejó medición: %s (ver %s/m%d/corrida.log)' % (cambio, por_que_no(r) if not r['td'] else 'faltan líneas ISRMOD', evid, n))
            sys.exit(1)
        rs.append(r)
        L += ['## m%d. Cambio: `%s`' % (n, cambio), '']
        L += tabla(['Concepto', 'Sin cambios', 'Con el cambio', 'Diferencia', 'Sitio, tres decimales'],
                   [[rot, '%.12f' % r1['mod'][k][0], '%.12f' % r['mod'][k][0], '%+.6f' % (r['mod'][k][0] - r1['mod'][k][0]),
                     r['out']['INGRESOS'][i]] for k, rot, i in CON_IVA if k in r['mod'] and k in r1['mod']], {1, 2, 3, 4}) + ['']   # un módulo del IVA anterior a su regla de tres no deja línea IVAMOD
    L += tiempos(rs)
    open(os.path.join(evid, 'regla-de-tres-medicion.md'), 'w', encoding='utf-8').write('\n'.join(L) + '\n')
    print('\n'.join(L))
    print('RESULTADO: medición hecha, sin veredicto (%s/regla-de-tres-medicion.md)' % evid)
    sys.exit(0)

# ---------------------------------------------------------------- la prueba: diecinueve casos; seis del ISR, siete del IVA y seis de la tasa tope de los dos
esc = pw.leer_escalares_do(coc)
H = {k: esc.get('ISRCocHacienda' + k) for k, _, _ in CONCEPTOS}
casos = []   # (caso, corrió, pasó, detalle)

def caso_sin_cambios(r):
    """-> (corrió, pasó, filas, por qué no corrió). Pasa si los cuatro conceptos dan la cifra de Hacienda a 1e-9 y a tres decimales."""
    if not r['td']:
        return False, False, [], por_que_no(r)
    filas, ok = [], True
    for k, rot, i in CONCEPTOS:
        if k not in r['mod'] or H[k] is None:
            return False, False, [], 'falta la línea ISRMOD|%s del log o ISRCocHacienda%s del archivo de cocientes' % (k, k)
        res, web3, bat3 = r['mod'][k][0], r['out']['INGRESOS'][i], batch['INGRESOS'][i]
        bien = abs(res - H[k]) <= TOL and web3 == bat3
        ok = ok and bien
        filas.append([rot, '%.9f' % H[k], '%.12f' % res, '%.1e' % (res - H[k]), '%s y %s' % (web3, bat3), 'sí' if bien else 'NO'])
    return True, ok, filas, ''

CAB1 = ['Concepto', 'Hacienda ^1', 'Sitio sin cambios ^2', 'Diferencia', 'A tres decimales ^3', 'Pasa']
NOTAS1 = ['', '^1 Del archivo de cocientes: la cifra con la que se calcularon.',
          '^2 Resultado del submódulo antes de redondear, de la línea `ISRMOD` del log.',
          '^3 Llave `INGRESOS` del `output.txt` de «Calcular» y del batch, en ese orden.', '']

# Caso 0: tasas por omisión del formulario = las de esta prueba
def tasas_html(path):
    t = open(path, encoding='utf-8', errors='replace').read()
    d = {int(i): v for i, v in re.findall(r'<input[^>]*\bid="ISRTASA(\d+)"[^>]*\bvalue="([^"]*)"', t)}
    return [d.get(i) for i in range(11)]
def tarifa_html(path):
    """Límite inferior, límite superior y cuota fija de los once renglones que pinta el formulario; el último no tiene límite superior."""
    t = open(path, encoding='utf-8', errors='replace').read()
    n = lambda s: float(s.replace(',', '')) if re.match(r'^[\d,.]+$', s) else None
    return [tuple(n(x) for x in f) for f in re.findall(r'<td>([\d,.]+)</td>\s*<td>([^<]+)</td>\s*<td class="ISRCUFI">([\d,.]+)</td>', t)]
def tarifa_do(path):
    """Lo mismo, de la matriz ISR de 01_modulos/ISR_Tarifa.do (los límites inferiores van escritos como «superior+.01»)."""
    t = open(path, encoding='utf-8').read()
    t = t[t.index('matrix ISR ='):]
    n = lambda s: sum(float(x) for x in re.split(r'(?<!E)\+', s))
    num = r'([\d.]+(?:E\+\d+|\+[\d.]+)?)'
    r = [tuple(n(x) for x in f) for f in re.findall(num + r',\s*' + num + r',\s*' + num + r',\s*[\d.]+\s*(?:\\|\))', t)][:11]
    return [(a, b if b < 1e12 else None, c) for a, b, c in r]
def misma_tarifa(a, b):
    igual = lambda x, y: x is y if None in (x, y) else abs(x - y) < 0.005
    return len(a) == len(b) == 11 and all(igual(x, y) for f, g in zip(a, b) for x, y in zip(f, g))
L += ['# Regla de tres de los submódulos ISR e IVA', '', 'Cifras en % del PIB. Tolerancia: 1e-9.', '',
      '## Caso 0. La tarifa del formulario es la del módulo', '']
paginas = [os.path.join(sitio, f) for f in ('index.php', 'index-en.php')]
if all(os.path.isfile(p) for p in paginas):
    tarifa = tarifa_do(os.path.join(os.path.dirname(sitio), '01_modulos', 'ISR_Tarifa.do'))
    dif = [os.path.basename(p) + ' (tasas)' for p in paginas if tasas_html(p) != list(pw.ISRTASA_HTML)]
    dif += [os.path.basename(p) + ' (límites o cuotas fijas)' for p in paginas if not misma_tarifa(tarifa_html(p), tarifa)]
    casos.append(('0 tarifa del formulario', True, not dif, 'tasas, límites y cuotas fijas, iguales en index.php e index-en.php' if not dif else 'difieren en ' + ', '.join(dif)))
    L += ['Tasas de la prueba: ' + ', '.join(pw.ISRTASA_HTML) + '. Límites y cuotas fijas: `01_modulos/ISR_Tarifa.do`.', '', 'Resultado: ' + casos[-1][3] + '.', '']
else:
    casos.append(('0 tarifa del formulario', False, False, 'no encuentro index.php o index-en.php en ' + sitio))
    L += ['No corrió: ' + casos[-1][3] + '.', '']

# Caso 1: sin cambios
corrio1, paso1, filas1, motivo = caso_sin_cambios(r1)
casos.append(('1 sin cambios', corrio1, paso1, 'los cuatro conceptos dan la cifra de Hacienda' if paso1 else (motivo or 'algún concepto no da la cifra de Hacienda')))
L += ['## Caso 1. Sin cambios, con el submódulo encendido', '']
L += (tabla(CAB1, filas1, {1, 2, 3}) + NOTAS1) if corrio1 else ['No corrió: ' + motivo + '.', '']

# Caso 3: la última tasa pasa de 35 a 36
r3 = corrida('3-tasa-36')
L += ['## Caso 3. La última tasa de la tarifa pasa de 35 a 36', '']
if not corrio1 or not r3['td'] or any(k not in r3['mod'] for k in ('ISRAS', 'ISRPF', 'ISRPM', 'CUOTAS', 'SE')) or 'SE' not in r1['mod']:
    motivo3 = 'el caso 1 no corrió' if not corrio1 else (por_que_no(r3) if not r3['td'] else 'faltan líneas ISRMOD en el log')
    casos.append(('3 tasa de 36', False, False, motivo3))
    L += ['No corrió: ' + motivo3 + '.', '']
else:
    d = {k: r3['mod'][k][0] - r1['mod'][k][0] for k, _, _ in CONCEPTOS}
    dse = r3['mod']['SE'][0] - r1['mod']['SE'][0]
    espera = {'ISRAS': d['ISRAS'] > TOL, 'ISRPF': d['ISRPF'] > TOL, 'CUOTAS': abs(d['CUOTAS']) <= TOL,
              'ISRPM': abs(d['ISRPM']) <= esc.get('ISRCocISRPM', 1) * abs(dse) + TOL}
    regla = {'ISRAS': 'sube', 'ISRPF': 'sube', 'CUOTAS': 'no se mueve', 'ISRPM': 'no se mueve más que el subsidio'}
    filas3 = [[rot, '%.6f' % r1['mod'][k][0], '%.6f' % r3['mod'][k][0], '%+.6f' % d[k], regla[k], 'sí' if espera[k] else 'NO'] for k, rot, _ in CONCEPTOS]
    filas3.append(['Subsidio al empleo ^1', '%.6f' % r1['mod']['SE'][0], '%.6f' % r3['mod']['SE'][0], '%+.6f' % dse, 'dato', '—'])
    ok3 = all(espera.values())
    casos.append(('3 tasa de 36', True, ok3, 'suben los dos ISR de personas; lo demás no se mueve' if ok3 else 'no se cumple lo esperado: ver el cuadro del caso 3'))
    L += tabla(['Concepto', 'Sin cambios', 'Tasa de 36', 'Cambio', 'Se espera', 'Pasa'], filas3, {1, 2, 3}) + ['',
          '^1 Sin cociente: el subsidio que el submódulo resta al ISR de personas morales.', '']

# Casos 4a y 4c: el módulo se detiene con su mensaje
def detenido(nombre, caso, marca):
    r = corrida(caso)
    if r['td']:
        return (nombre, True, False, 'llegó al TOUCH-DOWN: el módulo no se detuvo'), r
    if marca in r['log']:
        return (nombre, True, True, 'se detuvo%s: %s' % (' con r(%d)' % r['rc'] if r['rc'] else '', marca)), r
    return (nombre, False, False, 'tronó por otra causa (%s): no cuenta' % por_que_no(r)), r
c4a, r4a = detenido('4a sin archivo', '4a-sin-archivo', MARCA_SIN_ARCHIVO)

# Caso 4b: con un cociente alterado en 1 %, el caso 1 sale en rojo
r4b = corrida('4b-cociente-alterado')
corrio, paso, filas4b, motivo = caso_sin_cambios(r4b)
if not corrio:
    c4b = ('4b cociente alterado', False, False, 'tronó (%s): no cuenta' % motivo)
elif paso:
    c4b = ('4b cociente alterado', True, False, 'el caso 1 siguió en verde con el cociente alterado')
else:
    razon = r4b['mod']['ISRAS'][0] / H['ISRAS']
    solo_salarios = [f[5] for f in filas4b] == ['NO', 'sí', 'sí', 'sí'] and abs(razon - 1.01) < 1e-6
    c4b = ('4b cociente alterado', True, solo_salarios, ('caso 1 en rojo: salarios da %.6f veces Hacienda' % razon) if solo_salarios else 'caso 1 en rojo, pero no solo salarios o no por 1 %')
c4c, r4c = detenido('4c año distinto', '4c-anio-distinto', MARCA_OTRO_ANIO)
casos += [c4a, c4b, c4c]
L += ['## Caso 4. Controles negativos', '', 'Sobre copias temporales del archivo de cocientes; el de `master/` no se toca.', '']
L += tabla(['Control', 'Corrió', 'Resultado'], [[c[0], 'sí' if c[1] else 'NO', c[3]] for c in (c4a, c4b, c4c)], set()) + ['']
if filas4b:
    L += ['Caso 1 evaluado con el cociente del ISR de salarios alterado en 1 %:', ''] + tabla(CAB1, filas4b, {1, 2, 3}) + NOTAS1

# ---- IVA: casos 5 a 9, con el submódulo ISR apagado
escv = pw.leer_escalares_do(cociva)
HV, KV = escv.get('IVACocHacienda'), escv.get('IVACoc')
form = json.load(open(os.path.join(evid, 'escenario.json'), encoding='utf-8'))
tasa0, inf0 = float(form['IVAT0']), float(form['IVAT12'])

def iva_sin_cambios(r):
    """-> (corrió, pasó, fila, por qué no corrió). Pasa si el IVA da la Ley de Ingresos a 1e-9 y todas las llaves de output.txt son las del batch."""
    if not r['td']:
        return False, False, [], por_que_no(r)
    if 'IVA' not in r['mod'] or HV is None or KV is None:
        return False, False, [], 'falta la línea IVAMOD|IVA del log o un escalar del archivo de cociente'
    res = r['mod']['IVA'][0]
    dif = sorted(k for k in set(batch) | set(r['out']) if batch.get(k) != r['out'].get(k))
    bien = abs(res - HV) <= TOL and not dif
    llaves = '%d de %d' % (len(set(batch) | set(r['out'])) - len(dif), len(set(batch) | set(r['out'])))
    return True, bien, ['IVA', '%.9f' % HV, '%.12f' % res, '%.1e' % (res - HV), llaves, 'sí' if bien else 'NO'], (', '.join(dif))
CAB5 = ['Concepto', 'Hacienda ^1', 'Sitio sin cambios ^2', 'Diferencia', 'Llaves iguales ^3', 'Pasa']
NOTAS5 = ['', '^1 Del archivo de cociente: la cifra de la Ley de Ingresos con la que se calculó.',
          '^2 Resultado del submódulo antes de redondear, de la línea `IVAMOD` del log.',
          '^3 Llaves de `output.txt` idénticas a las del batch.', '']

r5 = corrida('5-iva-sin-cambios')
corrio5, paso5, fila5, motivo5 = iva_sin_cambios(r5)
casos.append(('5 IVA sin cambios', corrio5, paso5, 'da la Ley de Ingresos y todas las llaves del batch' if paso5 else (motivo5 if not corrio5 else 'no da la Ley de Ingresos o cambian llaves: ' + (motivo5 or 'ninguna'))))
L += ['## Caso 5. IVA sin cambios, con su submódulo encendido', '']
L += (tabla(CAB5, [fila5], {1, 2, 3}) + NOTAS5) if corrio5 else ['No corrió: ' + motivo5 + '.', '']

def iva_por_categoria(r):
    """{categoría: IVA, miles de millones} del cuadro de IVACategorias en el log: lo que da la ley, antes de la informalidad y del cociente."""
    t = re.sub(r'\n> ?', '', r['log'])
    i = t.find('IVA: renglón de IVAT')
    return {k: float(v.replace(',', '')) for k, v in re.findall(r'^(\S+)\s+(?:\d+|—)\s+(?:tasa cero|exento|gravado)\s+\S+\s+([\d,]+\.\d+)', t[i:] if i >= 0 else '', re.M)}

# Casos 6 a 8: lo que se espera se calcula aparte, sin el módulo
#   6: gravados y exentos llevan t/(1+t), así que todo el IVA se mueve con esa razón. 7: sale la parte que pagaba esa categoría, del cuadro del
#   caso 5, que trae tres decimales; por eso su tolerancia es 1e-6. 8: se mueve con 1 − informalidad.
t1 = 17.0
inf1 = float(json.load(open(os.path.join(evid, 'escenario-iva-informalidad.json'), encoding='utf-8'))['IVAT12'])
cat5 = iva_por_categoria(r5) if corrio5 else {}
fuera = 1 - cat5['FueraHog']/sum(cat5.values()) if cat5.get('FueraHog') else None
IVA_CASOS = [('6 IVA, tasa general de 17', '6-iva-tasa-17', (t1/(100 + t1))/(tasa0/(100 + tasa0)), TOL),
             ('7 IVA, fuera del hogar a tasa cero', '7-iva-fuera-del-hogar', fuera, 1e-6),
             ('8 IVA, informalidad de %.1f a %.1f' % (inf0, inf1), '8-iva-informalidad', (100 - inf1)/(100 - inf0), TOL)]
L += ['## Casos 6 a 8. El IVA se mueve en proporción', '']
filas6, rs_iva = [], [r5]
for nombre, carpeta, razon, tol in IVA_CASOS:
    r = corrida(carpeta)
    rs_iva.append(r)
    if not corrio5 or razon is None or not r['td'] or 'IVA' not in r['mod']:
        porque = 'el caso 5 no corrió' if not corrio5 else ('el log del caso 5 no trae el IVA por categoría' if razon is None else (por_que_no(r) if not r['td'] else 'falta la línea IVAMOD en el log'))
        casos.append((nombre, False, False, porque))
        L += [nombre + ': no corrió, ' + porque + '.', '']
        continue
    res, crudo = r['mod']['IVA']
    base = r5['mod']['IVA'][0]
    otros = [rot for _, rot, i in CONCEPTOS if r['out']['INGRESOS'][i] != batch['INGRESOS'][i]]
    bien = abs(res/base - razon) <= tol and abs(res - crudo*KV) <= TOL and r['out']['INGRESOS'][7] == '%.3f' % res and not otros
    casos.append((nombre, True, bien, '%+.3f puntos del PIB, en la proporción esperada' % (res - base) if bien else 'no se mueve en la proporción esperada, o se mueve otro impuesto'))
    filas6.append([nombre, '%.6f' % base, '%.6f' % res, '%+.6f' % (res - base), '%.9f' % (res/base), '%.9f' % razon, 'sí' if bien else 'NO'])
if filas6:
    L += tabla(['Caso', 'Sin cambios', 'Con el cambio', 'Cambio', 'Razón', 'Razón esperada ^1', 'Pasa'], filas6, {1, 2, 3, 4, 5}) + ['',
          '^1 Calculada aparte: razón de t/(1+t), parte del IVA de ley que no es de la categoría, y razón de 1 − informalidad.', '']

# Casos 9a a 9c: controles negativos del IVA
c9a, r9a = detenido('9a IVA sin archivo', '9a-iva-sin-archivo', MARCA_IVA_SIN_ARCHIVO)
r9b = corrida('9b-iva-cociente-alterado')
corrio, paso, fila9b, motivo = iva_sin_cambios(r9b)
if not corrio:
    c9b = ('9b IVA, cociente alterado', False, False, 'tronó (%s): no cuenta' % motivo)
elif paso:
    c9b = ('9b IVA, cociente alterado', True, False, 'el caso 5 siguió en verde con el cociente alterado')
else:
    razon = r9b['mod']['IVA'][0]/HV
    c9b = ('9b IVA, cociente alterado', True, abs(razon - 1.01) < 1e-6, 'caso 5 en rojo: el IVA da %.6f veces Hacienda' % razon)
c9c, r9c = detenido('9c IVA, año distinto', '9c-iva-anio-distinto', MARCA_IVA_OTRO_ANIO)
casos += [c9a, c9b, c9c]
L += ['## Caso 9. Controles negativos del IVA', '', 'Sobre copias temporales de `iva-cociente.do`; el de `master/` no se toca.', '']
L += tabla(['Control', 'Corrió', 'Resultado'], [[c[0], 'sí' if c[1] else 'NO', c[3]] for c in (c9a, c9b, c9c)], set()) + ['']
if fila9b:
    L += ['Caso 5 evaluado con el cociente alterado en 1 %:', ''] + tabla(CAB5, [fila9b], {1, 2, 3}) + NOTAS5

# Casos 10 a 12: tasa tope. El impuesto entre su base, que arma prueba-tasa-tope.do sin leer el módulo; lo que se espera sale del formulario
def tope(carpeta, esc):
    """-> (corrida, {nombre: (a, b)} de las líneas TOPE, tasa esperada del IVA, tasa pareja del ISR, por qué no corrió)."""
    r = corrida(carpeta)
    d = {k: (pw.hex_stata(a), pw.hex_stata(b)) for k, a, b in re.findall(r'^TOPE\|(\w+)\|(\S+)\|(\S+)\s*$', r['log'], re.M)}
    f = json.load(open(os.path.join(evid, esc), encoding='utf-8'))
    falta = [k for k in ('IVA', 'IVAJUEGOS', 'ISRAS', 'ISRASCENT', 'ISRPF') if k not in d]
    motivo = por_que_no(r) if not r['td'] else ('prueba-tasa-tope.do no midió ' + ', '.join(falta) if falta or 'TOPE|FIN' not in r['log'] else '')
    return r, d, float(f['IVAT0'])/(100 + float(f['IVAT0'])), float(f['ISRTASA0'])/100, motivo
t16, t10, tctl = tope('10-tope-16-30', 'escenario-tope-16-30.json'), tope('11-tope-10-20', 'escenario-tope-10-20.json'), tope('12-tope-control', 'escenario-tope-control.json')
pct = lambda x: '%.9f' % (100*x)
filas_tope, filas_apag = [], []
def caso_tope(nombre, t, llave, espera, control=0):
    """control = 0: pasa si la tasa es la esperada a 1e-9. Control negativo: pasa si queda por debajo (-1) o por arriba (1), o sea, si la prueba sale en rojo."""
    if t[4]:
        casos.append((nombre, False, False, t[4]))
        return
    x = t[1][llave][0]
    bien = abs(x - espera) <= TOL if control == 0 else (x - espera)*control > TOL
    casos.append((nombre, True, bien, ('da la tasa tope' if bien else 'no da la tasa tope') if control == 0 else ('sale en rojo, como debe' if bien else 'la prueba no acusó el cambio')))
    filas_tope.append([nombre, pct(espera), pct(x), '%.1e' % (100*(x - espera)), 'igual' if control == 0 else ('menor' if control < 0 else 'mayor'), 'sí' if bien else 'NO'])
caso_tope('10a IVA, todo gravado al 16', t16, 'IVA', t16[2])
caso_tope('10b ISR de salarios, parejo de 30', t16, 'ISRASCENT', t16[3])
caso_tope('11a IVA, todo gravado al 10', t10, 'IVA', t10[2])
caso_tope('11b ISR de salarios, parejo de 20', t10, 'ISRASCENT', t10[3])
caso_tope('12a control: Mascotas, exento', tctl, 'IVA', tctl[2], -1)
caso_tope('12b control: la última tasa en 31', tctl, 'ISRASCENT', tctl[3], 1)
# Pruebas apagadas: (nombre, línea TOPE, 0 antes o 1 después del cociente, esperada: 2 IVA o 3 ISR, razón). Para encender una sin la opción: pásala arriba con caso_tope
R_COC = 'el cociente de la regla de tres multiplica también la tasa'
APAGADAS = [('IVA, después del cociente', 'IVA', 1, 2, R_COC),
            ('IVA, con los juegos adentro', 'IVAJUEGOS', 0, 2, 'los juegos con apuestas van exentos y el formulario no los puede gravar'),
            ('ISR de salarios, con los centavos', 'ISRAS', 0, 3, 'la tarifa empieza en 0.01 y deja un centavo sin gravar entre renglones'),
            ('ISR de salarios, después del cociente', 'ISRAS', 1, 3, R_COC),
            ('ISR de personas físicas, antes del cociente', 'ISRPF', 0, 3, 'parte de lo que Hacienda recauda, no de lo que da la tarifa'),
            ('ISR de personas físicas, después del cociente', 'ISRPF', 1, 3, 'lo mismo, por el cociente')]
for t in (t16, t10):
    for nombre, llave, lado, esp, razon in APAGADAS:
        if t[4]:
            filas_apag.append([nombre, '—', '—', '—', 'no corrió: ' + t[4]])
            if os.environ.get('CON_APAGADAS') == '1':
                casos.append((nombre, False, False, t[4]))
            continue
        x, e = t[1][llave][lado], t[esp]
        cumple = abs(x - e) <= TOL
        filas_apag.append([nombre, pct(e), pct(x), 'sí' if cumple else 'no', '' if cumple else razon])
        if os.environ.get('CON_APAGADAS') == '1':
            casos.append(('%s, tope de %.3f %%' % (nombre, 100*e), True, cumple, 'da la tasa tope' if cumple else razon))
L += ['## Casos 10 a 12. Tasa tope', '', 'Impuesto entre su base, en por ciento y antes del cociente. IVA: entre el gasto con IVA, sin juegos con apuestas. ISR de salarios: entre la base gravable, sin los centavos que la tarifa no grava. Tolerancia: 1e-9 de la tasa; la diferencia va en puntos porcentuales.', '']
L += tabla(['Caso', 'Tasa tope', 'Tasa obtenida', 'Diferencia', 'Se espera', 'Pasa'], filas_tope, {1, 2, 3}) + [''] if filas_tope else ['No corrieron: ver el resumen.', '']
L += ['### Pruebas apagadas', '', 'Escritas y medidas; no deciden. Con `--con-apagadas` cuentan como casos.' if os.environ.get('CON_APAGADAS') != '1' else 'Encendidas en esta corrida con `--con-apagadas`.', '']
L += tabla(['Propiedad', 'Tasa tope', 'Tasa obtenida', 'Se cumple', 'Por qué no'], filas_apag, {1, 2}) + ['']

# Resumen
corridos, pasados = sum(1 for c in casos if c[1]), sum(1 for c in casos if c[1] and c[2])
verde = corridos == len(casos) and pasados == len(casos)
L += ['## Resumen', '', '**%d de %d casos corrieron; %d de %d pasaron (%s).**' % (corridos, len(casos), pasados, len(casos), 'VERDE' if verde else 'ROJO'), '']
L += tabla(['Caso', 'Corrió', 'Pasó', 'Detalle'], [[c[0], 'sí' if c[1] else 'NO', 'sí' if c[1] and c[2] else 'NO', c[3]] for c in casos], set()) + ['']
L += ['## Segundos', ''] + tiempos([r1, r3, r4a, r4b, r4c] + rs_iva + [r9a, r9b, r9c, t16[0], t10[0], tctl[0]])
open(os.path.join(evid, 'regla-de-tres.md'), 'w', encoding='utf-8').write('\n'.join(L) + '\n')
for c in casos:
    print('%s %s: %s' % ('OK    ' if c[1] and c[2] else 'ROJO  ', c[0], c[3] if c[1] else 'NO CORRIÓ, ' + c[3]))
print('%s regla de tres: %d/%d casos corrieron, %d/%d pasaron (tabla: %s/regla-de-tres.md)' % ('OK    ' if verde else 'ROJO  ', corridos, len(casos), pasados, len(casos), evid))
sys.exit(0 if verde else 1)
PYEOF
    RC=$?
    if $MEDIR; then exit $RC; fi
    if (( RC == 0 )); then echo "RESULTADO: regla de tres VERDE (sin cambios, los submódulos ISR e IVA dan la cifra de Hacienda; los controles negativos se detienen)"; else echo "RESULTADO: regla de tres ROJO (ver $EVID/regla-de-tres.md)"; fi
    exit $RC
fi

DIR="$ROOT/users/$ID"
rm -rf "$DIR"; mkdir -p "$DIR"
python3 "$PY" generar "$TEMPLATE" "$DIR/$ID.do" "$ROOT" "$ID" "$EVID/escenario.json" || die "generar $ID"
T0=$(date +%s)
( cd "$DIR" && "$STATA" -b do "$ID.do" < /dev/null >/dev/null 2>&1 )
WALL=$(( $(date +%s) - T0 ))
cp "$DIR/$ID.do" "$DIR/$ID.log" "$EVID/" 2>/dev/null
if ! grep -q "TOUCH-DOWN" "$DIR/$ID.log" || [[ ! -s "$DIR/output.txt" ]]; then
    echo "ROJO   la corrida web no llegó al TOUCH-DOWN (${WALL}s); ver $EVID/$ID.log" >&2
    grep -B4 -E '^r\([0-9]+\);' "$DIR/$ID.log" | head -12 >&2
    exit 1
fi
cp "$DIR/output.txt" "$EVID/output-web.txt"; cp "$BATCH" "$EVID/output-batch.txt"
log "corrida web: ${WALL}s de pared; comparando con el batch"

python3 - "$EVID/output-batch.txt" "$EVID/output-web.txt" "$EVID/test-web-batch.md" "$WALL" <<'PYEOF' || exit 1
import re, sys
pb, pw, md, wall = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
def leer(path):
    """output.txt (log de Stata) -> {LLAVE: [valores como cadena]} con la misma unión de continuaciones '\\n> ' que cargaDefault.php."""
    t = open(path, encoding='utf-8', errors='replace').read()
    t = re.sub(r'\n>\s*', '', t)
    d = {}
    for linea in t.split('\n'):
        linea = linea.strip()
        if not linea or linea.startswith('.') or ':' not in linea:
            continue
        k, v = linea.split(':', 1)
        v = v.strip()
        m = re.match(r'^\[(.*)\]$', v, re.S)
        d[k.strip()] = [x.strip() for x in m.group(1).split(',')] if m else [v]   # la última aparición gana (cargaDefault.php)
    return d
b, w = leer(pb), leer(pw)
filas, rojo = [], False
llaves = sorted(set(b) | set(w))
for k in llaves:
    if k not in w: filas.append((k, 'solo en batch', '', '')); rojo = True; continue
    if k not in b: filas.append((k, 'solo en web', '', '')); rojo = True; continue
    if b[k] == w[k]: filas.append((k, 'idéntica', '', '')); continue
    rojo = True
    pos = [i for i, (x, y) in enumerate(zip(b[k], w[k])) if x != y]
    if len(b[k]) != len(w[k]): pos.append('n:%d/%d' % (len(b[k]), len(w[k])))
    drel = 0.0
    for i in [p for p in pos if isinstance(p, int)]:
        try:
            x, y = float(b[k][i]), float(w[k][i]); drel = max(drel, abs(y - x) / abs(x) if x else (0.0 if y == 0 else float('inf')))
        except ValueError: drel = float('inf')
    filas.append((k, 'DISTINTA', ','.join(str(p + 1) if isinstance(p, int) else p for p in pos), '%.2e' % drel))
ident = sum(1 for f in filas if f[1] == 'idéntica')
L = ['# test-web-batch — paridad web/batch del «Calcular» default (FLAG-5)', '',
     f'Batch: `{pb}`  ·  Web: `{pw}`  ·  corrida web: {wall} s', '',
     f'**{ident}/{len(llaves)} llaves idénticas como cadena** ({"VERDE" if not rojo else "ROJO"}).', '',
     '| llave | resultado | posiciones distintas (1-based) | Δ rel máx |', '|---|---|---|---:|']
L += [f'| {k} | {r} | {p} | {d} |' for k, r, p, d in filas]
open(md, 'w', encoding='utf-8').write('\n'.join(L) + '\n')
for k, r, p, d in filas:
    if r != 'idéntica': print(f'ROJO   {k}: {r} {p} {d}')
print(f'{"ROJO  " if rojo else "OK    "} {ident}/{len(llaves)} llaves de output.txt idénticas web vs batch (tabla: {md})')
sys.exit(1 if rojo else 0)
PYEOF
RC=$?
$CONSERVAR || rm -rf "$DIR"
if (( RC == 0 )); then echo "RESULTADO: test-web-batch VERDE (el «Calcular» default reproduce el output.txt del batch)"; else echo "RESULTADO: test-web-batch ROJO (ver $EVID/test-web-batch.md)"; fi
exit $RC
