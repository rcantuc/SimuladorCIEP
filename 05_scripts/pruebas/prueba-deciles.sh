#!/usr/bin/env bash
# prueba-deciles.sh — gate de sesión de los deciles con pensión, los pesos por hogar y el reparto por sexo (libro27-cinco-cambios, 2026-12-24)
#
# Corre prueba-deciles.do (Stata, bootstrap 1, usuario aparte) sobre la corrida de <root>/users/<base>/ y compara contra los valores de la
# sesión (entregables 1, 2 y 4c; calculados con altimir_tope = off):
#   e1  distribución por decil (dis*) de Pensiones, Educacion, Salud, IngBasico, AlTrabajo, AlCapital y AlConsumo, tolerancia 0.05 puntos;
#       «% del ingreso» (inc*) de Pensiones, AlTrabajo, AlCapital y AlConsumo en los deciles I y X, 0.05 puntos;
#   e2  pesos por hogar (<var><decil>) de AlTrabajo, AlCapital, Pensiones, Salud e IngBasico, I-X y Nac, y de Educacion en I, X y Nac,
#       tolerancia 5 pesos;
#   e4  AhorroNeto por hogar en I, X y Nac (1 peso); AhorroNetoGH 118.6 y GM −18.6 (0.1); y para toda variable GH + GM = 100 y
#       GIV + GVIIX + GX = 100 (0.01), cada G igual al de tabstat sobre la muestra completa (0.05).
# Uso: bash 05_scripts/pruebas/prueba-deciles.sh [--root <clon>] [--base <usuario>] [--evidencia <dir>] [--ado <dir con .ado que van primero>]
#        [--reporte] [--igual-a <prueba-deciles.csv>] [--stata <ruta stata-se>]
#   --reporte   solo imprime los valores (con altimir_tope ≠ off las tablas no aplican); exit 0 si el .do terminó.
#   --igual-a   además exige que los pesos por hogar de AlConsumo, Educacion, Transferencias, ImpuestosAportaciones y AportacionesNetas
#               y los dis*/inc* de las diez variables sean iguales (1e-9 relativo) a los de otro CSV (el Simulador.ado anterior al
#               entregable 2) y cuenta cuántos no son byte-idénticos (las dos versiones de Mata difieren en el redondeo, ~1e-14).
# Exit 0 = VERDE; 1 = ROJO; 2 = no evaluable (faltan archivos o Stata no terminó).
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ROOT="$REPO_ROOT"; BASE="ricardo"; EVID=""; ADO=""; REPORTE=false; IGUAL=""
STATA="${STATA:-/Applications/StataNow/StataSE.app/Contents/MacOS/stata-se}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --root) ROOT="$(cd "$2" && pwd)"; shift 2 ;;
        --base) BASE="$2"; shift 2 ;;
        --evidencia) EVID="$2"; shift 2 ;;
        --ado) ADO="$(cd "$2" && pwd)"; shift 2 ;;
        --reporte) REPORTE=true; shift ;;
        --igual-a) IGUAL="$2"; shift 2 ;;
        --stata) STATA="$2"; shift 2 ;;
        *) echo "prueba-deciles: argumento desconocido $1" >&2; exit 2 ;;
    esac
done
[[ -n "$EVID" ]] || EVID="$ROOT/users/_perf/prueba-deciles-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$EVID"; EVID="$(cd "$EVID" && pwd)"
for f in "users/$BASE/aportaciones.dta" "users/$BASE/NTA/nta-persona.dta" "master/2024/households.dta"; do
    [[ -f "$ROOT/$f" ]] || { echo "prueba-deciles: falta $ROOT/$f" >&2; exit 2; }
done
CSV="$EVID/prueba-deciles.csv"
{
    printf 'capture set processors 1\nset linesize 200\nset type double\nsysdir set SITE "%s/"\nadopath ++SITE\nadopath ++ "%s/00_comandos"\n' "$ROOT" "$ROOT"
    [[ -n "$ADO" ]] && printf 'adopath ++ "%s"\t// --ado: va delante de 00_comandos para que su Simulador.ado mande\n' "$ADO"
    printf 'cd "%s"\nglobal SIMROOT "%s"\nglobal PD_BASE "%s"\nglobal PD_CSV "%s"\nrun "%s/05_scripts/pruebas/prueba-deciles.do"\n' "$ROOT" "$ROOT" "$BASE" "$CSV" "$ROOT"
} > "$EVID/prueba-deciles-wrap.do"
( cd "$EVID" && "$STATA" -b do "$EVID/prueba-deciles-wrap.do" < /dev/null )
if grep -qE '^r\([0-9]+\);' "$EVID/prueba-deciles-wrap.log" || ! grep -q 'PRUEBA-DECILES escrito' "$EVID/prueba-deciles-wrap.log"; then
    echo "prueba-deciles: Stata no terminó (ver $EVID/prueba-deciles-wrap.log)" >&2; grep -E '^r\([0-9]+\);' "$EVID/prueba-deciles-wrap.log" | head -3 >&2; exit 2
fi
python3 - "$CSV" "$REPORTE" "$IGUAL" <<'PYEOF' | tee "$EVID/prueba-deciles.txt"
import csv, sys
csvp, reporte, igual = sys.argv[1], sys.argv[2] == 'true', sys.argv[3]
def lee(p):
    v = {}
    for r in csv.DictReader(open(p, encoding='utf-8')):
        v[(r['variable'], r['estadistico'], r['decil'])] = float(r['valor'])
    return v
V = lee(csvp)
D = 'I II III IV V VI VII VIII IX X'.split()
rojo = 0
def chk(etq, k, esperado, tol):
    global rojo
    o = V.get(k)
    if o is None: print(f'AUSENTE {etq}: {k}'); rojo = 1; return
    d = o - esperado
    mal = (not reporte) and abs(d) > tol + 1e-9
    if mal: rojo = 1
    print(f"{'ROJO  ' if mal else 'OK    ' if not reporte else 'VALOR '} {etq:<36} {esperado:>14,.2f} {o:>14,.2f} {d:>+10.2f}")
print('prueba-deciles: esperado | obtenido | Δ' + ('  (solo reporte)' if reporte else ''))
dist = {'Pensiones': [1.3, 2.1, 3.5, 4.6, 6.7, 9.1, 12.5, 16.0, 19.9, 24.2], 'Educacion': [18.3, 15.7, 13.8, 11.6, 10.2, 8.5, 7.5, 6.3, 5.0, 3.2],
        'Salud': [6.7, 8.3, 9.3, 9.8, 10.5, 10.5, 11.0, 11.0, 11.2, 11.7], 'IngBasico': [14.3, 12.9, 11.8, 10.9, 10.1, 9.3, 8.8, 8.2, 7.5, 6.3],
        'AlTrabajo': [0.6, 2.5, 4.1, 6.0, 7.4, 8.7, 10.5, 12.1, 15.8, 32.3], 'AlCapital': [1.7, 2.4, 3.1, 4.1, 5.3, 7.1, 9.2, 12.7, 17.4, 37.0],
        'AlConsumo': [4.6, 6.0, 6.9, 7.8, 8.7, 9.5, 10.5, 11.8, 13.8, 20.4]}
print('== e1 distribución por decil (%), tolerancia 0.05')
for k, e in dist.items():
    for d, x in zip(D, e): chk(f'dis{k}{d}', (k, 'dis', d), x, 0.05)
print('== e1 «% del ingreso» (inc*), deciles I y X, tolerancia 0.05')
for k, (a, b) in {'Pensiones': (5.6, 4.3), 'AlTrabajo': (2.5, 5.5), 'AlCapital': (6.6, 6.3), 'AlConsumo': (22.7, 4.3)}.items():
    for d, x in (('I', a), ('X', b)): chk(f'inc{k}{d}', (k, 'inc', d), x, 0.05)
print('== e2 pesos por hogar (MXN 2027), tolerancia 5')
xh = {'AlTrabajo': [8153, 22785, 32617, 43161, 51527, 59215, 70266, 81746, 110345, 232027, 75684],
      'AlCapital': [11534, 16345, 21185, 27747, 35108, 46200, 59570, 82014, 112229, 235731, 66159],
      'Pensiones': [56309, 63590, 84817, 100137, 133603, 178476, 229455, 268657, 325347, 370638, 205579],
      'Salud': [28051, 33488, 37175, 39726, 41409, 42945, 44120, 43948, 44592, 44950, 40120],
      'IngBasico': [784, 708, 645, 596, 552, 508, 480, 449, 409, 343, 547]}
for k, e in xh.items():
    for d, x in zip(D + ['Nac'], e): chk(f'{k}{d}', (k, 'xhogar', d), x, 5)
for d, x in (('I', 63036), ('X', 10942), ('Nac', 34407)): chk(f'Educacion{d}', ('Educacion', 'xhogar', d), x, 5)
print('== e4 ahorro neto por hogar (MXN 2024), tolerancia 1; reparto por sexo, 0.1')
for d, x in (('I', -199504), ('X', 1520712), ('Nac', 48957)): chk(f'AhorroNeto{d}', ('AhorroNeto', 'xhogar', d), x, 1)
chk('AhorroNetoGH', ('AhorroNeto', 'GH', ''), 118.6, 0.1)
chk('AhorroNetoGM', ('AhorroNeto', 'GM', ''), -18.6, 0.1)
print('== e4 grupos puntuales: GH + GM = 100 y GIV + GVIIX + GX = 100 (0.01); cada G = tabstat de la muestra completa (0.05)')
for k in sorted({k[0] for k in V}):
    g = {s: V.get((k, s, '')) for s in ('GIV', 'GVIIX', 'GX', 'GH', 'GM')}
    if None in g.values(): continue
    s1, s2 = g['GH'] + g['GM'], g['GIV'] + g['GVIIX'] + g['GX']
    peor = max(abs(g[s] - V.get((k, 'tab_' + s, ''), float('nan'))) for s in g)
    mal = (not reporte) and (abs(s1 - 100) > 0.01 or abs(s2 - 100) > 0.01 or not peor <= 0.05)
    if mal: rojo = 1
    print(f"{'ROJO  ' if mal else 'OK    ' if not reporte else 'VALOR '} {k:<24} GH {g['GH']:7.2f} GM {g['GM']:7.2f} | IV {g['GIV']:7.2f} VI-IX {g['GVIIX']:7.2f} X {g['GX']:7.2f} | Σsexo {s1:8.3f} Σdec {s2:8.3f} | máx |G − tabstat| {peor:.4f}")
if igual:
    O = lee(igual); n = 0; dif = []; nbyte = 0; mx = 0.0
    for (k, s, d), o in O.items():
        if (s == 'xhogar' and k in ('AlConsumo', 'Educacion', 'Transferencias', 'ImpuestosAportaciones', 'AportacionesNetas')) or s in ('dis', 'inc'):
            if k == 'AhorroNeto': continue
            n += 1
            x = V.get((k, s, d))
            if x is None: dif.append((k, s, d, o, x)); continue
            if x != o: nbyte += 1
            rd = abs(x - o) / abs(o) if o else abs(x)
            mx = max(mx, rd)
            if rd > 1e-9: dif.append((k, s, d, o, x))
    print(f'== igual-a {igual}: {n} valores comparados; {len(dif)} distintos a más de 1e-9 relativo; {nbyte} no byte-idénticos (Δ rel. máx {mx:.1e})')
    for x in dif[:20]: print('ROJO   ', x)
    if dif: rojo = 1
print('RESULTADO: ' + ('reporte' if reporte else ('ROJO' if rojo else 'VERDE')))
sys.exit(1 if rojo else 0)
PYEOF
exit "${PIPESTATUS[0]}"
