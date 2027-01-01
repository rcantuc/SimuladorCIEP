#!/usr/bin/env bash
# refrescar-scn.sh — compara las celdas del SCN que lee el motor contra el BIE/INEGI SIN tocar raw/ ni el manifest.
#
# Política de fuente SCN (CUAD-0 §4 bis, firmada 2026-10-30): canal BIE por API; cada descarga queda congelada en raw/;
# nunca hay lectura en caliente; un cambio de INEGI entra solo por PR de datos. Este script es el paso 1-5 de esa spec
# (v8.15b-pre, 2026-10-31): el inventario de celdas vive en 02_documentacion/_para-el-generador/scn-celdas.md y en SCN.ado (UpdateSCN), lo
# congelado hoy es lo que el motor leyó la última vez (raw/SCN/, el asset; si falta, su copia en raw/temp/ o
# master/SCN.dta), y el reporte dice celda, valor congelado, valor BIE, Δ, Δ % PIB, etiqueta INEGI y fecha.
#
# Uso:
#   bash 05_scripts/datos/refrescar-scn.sh --comparar [--series "724014 724025 …"] [--todas] [--csi] [--salida <dir>] [--repo <root>] [--anio AAAA]
#   bash 05_scripts/datos/refrescar-scn.sh --congelar [--todas] [--salida <dir>] [--repo <root>] [--anio AAAA] [--desde vX.Y.Z]   # v8.15b (E4): escribe los assets
#   bash 05_scripts/datos/refrescar-scn.sh --itan [--congelar] [--salida <dir>] [--repo <root>] [--desde vX.Y.Z]            # 8.16a: ISR por rango (ITAN, SHCP)
#
#   --itan       (8.16a) Informes Trimestrales de la SHCP (itanfp02_<AAAA><TT>.xlsx, hoja I.II RecGobFed a) ISR): compara el ultimo
#                trimestre publicado en el sitio de finanzas publicas contra lo congelado en raw/ITAN/ (05_scripts/itan-catalogo.json):
#                exit 0 = el ultimo publicado es el ultimo congelado y su sha256 coincide; 1 = hay trimestre nuevo o el archivo cambio
#                (entra solo por PR de datos: --itan --congelar baja lo nuevo a raw/ITAN/, regenera el catalogo con itan-catalogo.py,
#                reempaqueta raw/ITAN/itan-congelado.zip y actualiza su sha256 en manifest.json); 3 = sin red / no comparado.
#
#   --comparar   Descarga por API las series del inventario (las que llegan a un escalar que algún módulo lee: ~90) a un
#                directorio temporal, calcula sha256 de la serie congelada y de la descargada y compara valor a valor con
#                tolerancia CERO sobre el valor publicado. Solo lee raw/ y master/; escribe únicamente en --salida (default:
#                un directorio temporal) y en stdout.
#   --todas      Las 525 series que UpdateSCN descarga (SCN.ado), no solo las del inventario.
#   --series     Lista explícita de claves BIE (sustituye al inventario).
#   --csi        Además baja tabulados_CSI.zip (cuentas por sector institucional) a un temporal, busca por su título los siete
#                cuadros que lee el motor, comprueba sector, años, lado y el rótulo de cada fila del inventario, y los compara celda a
#                celda. CSI_103/106/109/112/115/118/121 son claves fijas del repo (S.1, S.11, S.12, S.13, S.14, S.15, S.2): el INEGI
#                cambia los números entre ediciones. Un título o un rótulo que no coincide es «no comparado» (exit 3).
#   --salida     Carpeta para refrescar-scn-<fecha>.md y .json (nunca raw/).
#   --anio       Año de referencia. Default: `scalar anioenigh` de SIM.do (el año ENIGH con el que corrió el motor), sin escalar
#                nuevo. Se comparan los años ≤ referencia; los posteriores (p. ej. «2025 p1») se listan como «fuera del año de
#                referencia»: no son revisión ni cuentan como celdas distintas.
#
# Token: la misma cascada que AccesoBIE.ado: variable de entorno BIE_API_TOKEN, global BIE_API_TOKEN de set_token.do (raíz del repo) y
# token de cortesía del CIEP, que se lee de AccesoBIE.ado al correr. El script dice cuál usó y nunca lo muestra. Sin token NO se
# compara: «no comparado» nunca equivale a «sin revisión» (spec, paso 9).
#
# Exit: 0 = sin revisión INEGI (todas las celdas iguales); 1 = hay diferencias (tabla impresa); 3 = no comparado (sin token,
# sin red, el BIE no respondió alguna serie, o falta lo congelado); 2 = uso / modo deshabilitado.
#
# Modo --congelar (v8.15b, sesion 2026-10-31; spec pasos 6-7, CUAD-0 §4 bis): hace lo mismo que --comparar (con --csi forzado) y ADEMAS
# escribe los assets congelados en raw/SCN/: bie/<serie>.csv (periodo,valor; la SERIE COMPLETA tal como la publica el BIE, con la etiqueta
# INEGI en el periodo, p. ej. «2025 p1» = preliminar: v8.15.2, decision de Ricardo 2026-11-01; los años posteriores al de referencia se
# comparan aparte y se registran con su etiqueta; las anclas usan el año de referencia y el marco 2027 parte del ultimo
# año congelado del asset, scn-celdas.md) para las series del inventario (--todas: las 525 de UpdateSCN; SIEMPRE --todas: UpdateSCN lee solo el asset) y los siete cuadros
# CSI_1xx.xlsx que lee SCN.ado, y los registra en 05_scripts/manifest.json bajo `scn_vintage`: fecha de consulta, año de referencia,
# canal (API | exportación pública), y por serie variable, uso, sha256, n, etiqueta INEGI del último dato y vía; por cuadro CSI sha256 y
# las celdas del inventario (cuadro, fila, columna, código, variable, valor del año de referencia). SCN.ado (UpdateSCN, SCNHogaresS14) y
# AccesoBIE.ado leen esos assets cuando existen y los verifican contra el sha256 del manifest (sello verde); sin asset, descargan y lo
# declaran (sello amarillo). data_updated y el CHANGELOG los mueve el PR de datos (runbook-actualizar-assets.md), no este script.
# raw/SCN/ no se versiona (como el resto de raw/): --congelar empaqueta ademas raw/SCN/scn-congelado-<anio>.zip (csv + xlsx) y lo declara en
# `assets` del manifest con `desde` = la version en que entra a la Release (--desde; default: `baseline` del manifest): publicar.sh lo sube al
# publicar esa version y su Gate 8 no lo exige en Releases anteriores; ensure_asset lo descarga en una maquina sin raw/ (SCNCongelado lo desempaca).
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MODO=""; SERIES=""; TODAS=0; CSI=0; SALIDA=""; ANIO=""; DESDE=""; ITAN_CONGELAR=0
while [[ $# -gt 0 ]]; do
    case "$1" in
        --comparar) MODO="comparar"; shift ;;
        --congelar) if [[ "$MODO" == "itan" ]]; then ITAN_CONGELAR=1; else MODO="congelar"; fi; shift ;;
        --itan)     ITAN_CONGELAR=0; MODO="itan"; shift ;;
        --series)   SERIES="$2"; shift 2 ;;
        --todas)    TODAS=1; shift ;;
        --csi)      CSI=1; shift ;;
        --salida)   SALIDA="$2"; shift 2 ;;
        --repo)     REPO_ROOT="$2"; shift 2 ;;
        --anio)     ANIO="$2"; shift 2 ;;
        --desde)    DESDE="$2"; shift 2 ;;
        -h|--help)  sed -n '2,40p' "$0"; exit 0 ;;
        *) echo "refrescar-scn: argumento desconocido: $1" >&2; exit 2 ;;
    esac
done
# ─── --itan (8.16a): ISR por rango de ingreso, Informes Trimestrales de la SHCP (sin token del BIE: no es el BIE) ──────────────────
if [[ "$MODO" == "itan" ]]; then
    [[ -n "$SALIDA" ]] || SALIDA="$(mktemp -d -t refrescar-itan-XXXXXX)"
    mkdir -p "$SALIDA"
    python3 -I - "$REPO_ROOT" "$SALIDA" "$ITAN_CONGELAR" "$DESDE" <<'PYITAN'
import datetime, hashlib, json, os, subprocess, sys
class _R:
    def __init__(self, code, content): self.status_code, self.content = code, content
def _get(u, timeout=90):
    # curl (almacen de certificados del sistema): la cadena TLS de finanzaspublicas.hacienda.gob.mx no valida con el openssl de python
    out = subprocess.run(['curl', '-sS', '-m', str(timeout), '-o', '-', '-w', '\n%{http_code}', u], capture_output=True)
    if out.returncode != 0 and not out.stdout:
        raise RuntimeError('curl: ' + out.stderr.decode('utf-8', 'replace').strip())
    body, _, code = out.stdout.rpartition(b'\n')
    return _R(int(code or 0), body)
root, salida, congelar, desde = sys.argv[1], sys.argv[2], sys.argv[3] == '1', sys.argv[4]
cat_p = os.path.join(root, '05_scripts', 'itan-catalogo.json')
cat = json.load(open(cat_p, encoding='utf-8'))
pref = cat['url_prefijo']; carp = cat['trimestre_carpeta']
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for ch in iter(lambda: f.read(65536), b''):
            h.update(ch)
    return h.hexdigest()
def url(y, t):
    return f'{pref}{y}/{carp[str(t)]}/04afp/itanfp02_{y}0{t}.xlsx'
def sig(y, t):
    return (y, t + 1) if t < 4 else (y + 1, 1)
arch = cat['archivos']
ult = max(arch, key=lambda k: (arch[k]['anio'], arch[k]['trimestre']))
y0, t0 = arch[ult]['anio'], arch[ult]['trimestre']
stamp = datetime.datetime.now().strftime('%Y-%m-%d')
rep = [f'# refrescar-scn --itan ({stamp})', '', f'Último trimestre congelado: {y0}-{t0} ({arch[ult]["archivo"]}, sha256 {arch[ult]["sha256"][:12]}…)', '']
nuevos = []; revisado = None; err = None
try:
    r = _get(url(y0, t0))
    if r.status_code != 200:
        raise RuntimeError(f'HTTP {r.status_code} al bajar {url(y0, t0)}')
    p = os.path.join(salida, arch[ult]['archivo']); open(p, 'wb').write(r.content)
    s0 = sha(p)
    revisado = (s0 != arch[ult]['sha256'])
    rep.append(f'- {y0}-{t0} en el sitio: sha256 {s0[:12]}… → ' + ('DISTINTO al congelado (revisado)' if revisado else 'igual al congelado'))
    y, t = y0, t0; faltas = 0; k = 0
    while k < 4 and faltas < 2:
        y, t = sig(y, t); k += 1
        r = _get(url(y, t))
        if r.status_code == 200 and len(r.content) > 10000:
            f = f'itanfp02_{y}0{t}.xlsx'; p = os.path.join(salida, f); open(p, 'wb').write(r.content)
            nuevos.append((y, t, f)); faltas = 0
            rep.append(f'- {y}-{t}: NUEVO en el sitio ({len(r.content)} bytes, sha256 {sha(p)[:12]}…), no congelado')
        else:
            faltas += 1; rep.append(f'- {y}-{t}: no publicado (HTTP {r.status_code})')
except Exception as e:
    err = str(e)
def cierra(msg, code):
    rep.append(''); rep.append(msg)
    open(os.path.join(salida, f'refrescar-itan-{stamp}.md'), 'w', encoding='utf-8').write('\n'.join(rep) + '\n')
    json.dump({'fecha': stamp, 'ultimo_congelado': ult, 'revisado': revisado, 'nuevos': [f'{y}-{t}' for y, t, _ in nuevos], 'error': err, 'exit': code},
              open(os.path.join(salida, f'refrescar-itan-{stamp}.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('\n'.join(rep)); sys.exit(code)
if err:
    cierra(f'RESULTADO: NO COMPARADO (exit 3): {err}', 3)
if not nuevos and not revisado:
    cierra(f'RESULTADO: sin novedad (exit 0): el último trimestre publicado por la SHCP es {y0}-{t0} y coincide byte a byte con lo congelado.', 0)
if not congelar:
    cierra('RESULTADO: HAY NOVEDAD (exit 1): ' + ('trimestre(s) nuevo(s) ' + ', '.join(f'{y}-{t}' for y, t, _ in nuevos) if nuevos else '') + ('; ' if nuevos and revisado else '') + (f'{y0}-{t0} revisado' if revisado else '') + '. Entra solo por PR de datos: --itan --congelar.', 1)
raw = os.path.join(root, 'raw', 'ITAN'); os.makedirs(raw, exist_ok=True)
for y, t, f in nuevos:
    os.replace(os.path.join(salida, f), os.path.join(raw, f))
if revisado:
    os.replace(os.path.join(salida, arch[ult]['archivo']), os.path.join(raw, arch[ult]['archivo']))
zipp = os.path.join(raw, 'itan-congelado.zip')
out = subprocess.run([sys.executable, '-I', os.path.join(root, '05_scripts', 'itan-catalogo.py'), '--dir', raw, '--out', cat_p, '--zip', zipp], capture_output=True, text=True)
rep.append(''); rep.append(out.stdout.strip())
if out.returncode != 0:
    cierra('RESULTADO: NO CONGELADO (exit 3): ' + out.stderr.strip(), 3)
mp = os.path.join(root, '05_scripts', 'manifest.json'); man = json.load(open(mp, encoding='utf-8'))
ent = next((a for a in man['assets'] if a['name'] == 'itan-congelado.zip'), None)
if ent is None:
    ent = {'name': 'itan-congelado.zip', 'local_path': 'raw/ITAN/itan-congelado.zip'}; man['assets'].append(ent)
ent['sha256'] = sha(zipp); ent['size_bytes'] = os.path.getsize(zipp)
if desde:
    ent['desde'] = desde
open(mp, 'w', encoding='utf-8').write(json.dumps(man, ensure_ascii=False, indent=2) + '\n')
rep.append(f'manifest.json: itan-congelado.zip sha256 {ent["sha256"][:12]}… {ent["size_bytes"]} bytes' + (f', desde {desde}' if desde else ''))
cierra('RESULTADO: CONGELADO (exit 1 = hubo novedad): declara el delta en el CHANGELOG y abre el PR de datos; data_updated lo mueve el PR.', 1)
PYITAN
    exit $?
fi
CONGELAR=0
if [[ "$MODO" == "congelar" ]]; then
    CONGELAR=1
    CSI=1
    [[ -n "$SALIDA" ]] || SALIDA="$REPO_ROOT/raw/SCN"
fi
if [[ "$MODO" != "comparar" && "$MODO" != "congelar" ]]; then
    echo "refrescar-scn: indica --comparar o --congelar. Ver --help." >&2
    exit 2
fi
# token: la misma cascada que AccesoBIE.ado. Se dice cuál se usó; el valor nunca se imprime ni se guarda
TOKEN="${BIE_API_TOKEN:-}"; TOKEN_DE="la variable de entorno BIE_API_TOKEN"
if [[ -z "$TOKEN" && -f "$REPO_ROOT/set_token.do" ]]; then
    TOKEN="$(sed -nE 's/^[[:space:]]*global[[:space:]]+BIE_API_TOKEN[[:space:]]+"([^"]*)".*/\1/p' "$REPO_ROOT/set_token.do" | head -n 1)"; TOKEN_DE="set_token.do"
fi
if [[ -z "$TOKEN" || "$TOKEN" == "tu-token-aqui" ]]; then
    # el de cortesía del CIEP es público por diseño y vive solo en AccesoBIE.ado: se lee de ahí al correr
    TOKEN="$(sed -nE 's/^[[:space:]]*local[[:space:]]+BIE_TOKEN_CORTESIA[[:space:]]+"([^"]*)".*/\1/p' "$REPO_ROOT/00_comandos/AccesoBIE.ado" | head -n 1)"; TOKEN_DE="el de cortesía del CIEP (AccesoBIE.ado)"
fi
if [[ -z "$TOKEN" ]]; then
    echo "refrescar-scn: sin token del BIE (BIE_API_TOKEN, set_token.do ni el de cortesía en AccesoBIE.ado): NO COMPARADO (exit 3)." >&2
    exit 3
fi
echo "refrescar-scn: token del BIE: $TOKEN_DE"
[[ -n "$SALIDA" ]] || SALIDA="$(mktemp -d -t refrescar-scn-XXXXXX)"
mkdir -p "$SALIDA"
BIE_API_TOKEN="$TOKEN" python3 -I - "$REPO_ROOT" "$SALIDA" "$TODAS" "$CSI" "$SERIES" "$ANIO" "$CONGELAR" "$DESDE" <<'PYEOF'
import datetime, hashlib, io, json, os, re, ssl, sys, tempfile, time, urllib.request, urllib.error, zipfile
root, salida, todas, csi, series_arg, anio_arg = sys.argv[1], sys.argv[2], sys.argv[3] == '1', sys.argv[4] == '1', sys.argv[5], sys.argv[6]
congelar = sys.argv[7] == '1'
desde_arg = sys.argv[8]
# Año de referencia: anioenigh del motor (SIM.do), sin escalar nuevo; --anio lo sobreescribe
if anio_arg.strip():
    ANIO_REF, anio_fuente = int(anio_arg), '--anio'
else:
    m_anio = re.search(r'^\s*scalar\s+anioenigh\s*=\s*(\d{4})', open(os.path.join(root, 'SIM.do'), encoding='utf-8').read(), flags=re.M)
    if not m_anio:
        print('refrescar-scn: no encuentro `scalar anioenigh = AAAA` en SIM.do; indica --anio (NO COMPARADO, exit 3)'); sys.exit(3)
    ANIO_REF, anio_fuente = int(m_anio.group(1)), 'scalar anioenigh de SIM.do'
def anio_de(p):
    m = re.match(r'\d{4}', p); return int(m.group(0)) if m else None
# TLS: el python.org de macOS no trae las CA del sistema; se usa el bundle de certifi (el mismo que requests en AccesoBIE.ado)
try:
    import certifi
    SSL_CTX = ssl.create_default_context(cafile=certifi.where())
except Exception:
    SSL_CTX = ssl.create_default_context()
def abrir(url, timeout):
    return urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'SimuladorCIEP refrescar-scn'}), timeout=timeout, context=SSL_CTX)
token = os.environ['BIE_API_TOKEN']
hoy = datetime.datetime.now(datetime.timezone.utc)
fecha = hoy.strftime('%Y-%m-%dT%H:%M:%SZ')

# ── 1. Inventario: las series que UpdateSCN descarga (SCN.ado) y las que llegan a un escalar que algún módulo lee ──
ado = open(os.path.join(root, '00_comandos', 'SCN.ado'), encoding='utf-8').read()
calls = re.findall(r'AccesoBIE\s+((?:\d+\s*(?:///\s*)?)+),\s*(?:///\s*)?nombres\(([^)]*)\)', ado, flags=re.S)
nombre = {}
for s, n in calls:
    ss, nn = re.findall(r'\d+', s), re.sub(r'///', ' ', n).split()
    assert len(ss) == len(nn), 'SCN.ado: AccesoBIE con series y nombres desparejos'
    nombre.update(dict(zip(ss, nn)))
etiqueta = dict(re.findall(r'label var (\S+)\s+"([^"]*)"', ado))
# Escalares que consumen los módulos (grep scalar(...) en 01_modulos y .ado; 02_documentacion/_para-el-generador/scn-celdas.md) y la serie BIE
# de la que nacen. Los derivados (MixL, ExNOpSoc, ImpNetProduccionL/K, Yl, CapIncImp, AhorroN, PIN calculado) dependen de
# estas mismas series más las celdas CSI (IngMixto, DepMix, SSImputada, Sub*, ExBOp*/ExNOp* por sector).
INVENTARIO = {
    # Cuenta de generación del ingreso (§1.1)
    '724014': 'RemSalSS: Households (via RemSal), TasasEfectivas, SCN B.1', '724015': 'RemSal: Households §1.1/§9, PerfilesSim, TasasEfectivas',
    '724016': 'SSEmpleadores: Households §1.1/§9, TasasEfectivas', '724017': 'Imp: ImpuestosNetos', '724018': 'ImpProductos: ImpNetProductos (Households §9 Altimir)',
    '724022': 'ImpProduccion: ImpNetProduccion → ImpNetProduccionL/K (Households)', '724023': 'Sub: ImpuestosNetos',
    '724024': 'ExBOp: ExNOpSoc residuo (Households §9 TaltimirCap)', '724025': 'PIB: todos los módulos (escalar PIB / pibY)',
    # Producción bruta (§2.1): impuestos netos a los productos y agregados
    '723656': 'ImpNet: Households §9 Altimir, NTA, PerfilesSim', '723657': 'ImpProd (cuadre)', '723658': 'SubProd: ImpNetProductos',
    '723663': 'ConsInt (cuenta A)', '723652': 'ProdT (cuenta A)',
    # Ingreso nacional disponible (§3.1)
    '724028': 'CapFij: Households §11.3 (depreciación ∝ ing_capital), NTA', '724029': 'PIN: PerfilesSim, SCN C',
    '724030': 'ROWRemR → ROWRem: Households §12 ing_suborROW, Sankey', '724031': 'ROWRemP → ROWRem',
    '724032': 'ROWPropR → ROWProp: Households ing_capitalROW, Sankey', '724033': 'ROWPropP → ROWProp',
    '724034': 'ROWTransR → ROWTrans: Households §9 TaltimirROWTrans (remesas), Sankey', '724035': 'ROWTransP → ROWTrans',
    # Consumo de hogares (§4.1): ConHog y las categorías que Expenditure.do ancla (TT*) y TasasEfectivas lee
    '724771': 'GastPrivT (SCN D)', '724777': 'ComprasN: Households, NTA (gasto_anualComprasN), Sankey',
    '724959': 'ConGob: Households gasto_anualGobierno, NTA (colectivo), Sankey',
    # Consumo privado por actividad (§8.1)
    '725116': 'ConsPriv_21 → ConsPriv21PIB: TasasEfectivas (IEPS petrolero)', '725126': 'ConsPriv_54 → ConsPriv54: Households §1.2 (honorarios pf/PM)',
    '725130': 'ConsPriv_62 → ConsPriv62: Households §1.2 (salud pf/PM)',
}
for s, n in nombre.items():
    if 724600 <= int(s) <= 724656: INVENTARIO.setdefault(s, f'{n}: Expenditure.do (anclas TT* de consumo) / TasasEfectivas')
    if n in ('Prof541_T', 'Salud6211', 'Salud6212', 'Salud6213', 'Salud6216', 'Inmob5311', 'Inmob5312'): INVENTARIO.setdefault(s, f'{n}: Households §1.2 (shares pf/PM de honorarios y rentas)')
    if n == 'Recre7132': INVENTARIO.setdefault(s, f'{n}: TasasEfectivas (IEPS no petrolero: juegos)')
if series_arg.strip(): series = series_arg.split()
elif todas: series = sorted(nombre)
else: series = sorted(INVENTARIO)
faltan = [s for s in series if s not in nombre]
if faltan: print('AVISO  series que SCN.ado no descarga (no son del motor): ' + ' '.join(faltan))

# ── 2. Lo congelado: raw/SCN/bie/<serie>.csv, su copia en raw/temp/AccesoBIE/ o master/SCN.dta (×1e6; con pastcast) ──
def sha_bytes(b): return hashlib.sha256(b).hexdigest()
def leer_csv(p):
    # AccesoBIE.ado guarda el periodo tal como lo exporta el BIE («2025 p1»); el sufijo lo quita Stata al cargar. Aquí se
    # normaliza igual (misma regex) para que «2025 p1» congelado y «2025» del BIE sean el mismo año; el sufijo se conserva como nota.
    d = {}
    for l in open(p, encoding='utf-8').read().splitlines()[1:]:
        if ',' in l:
            per_raw, val = l.split(',', 1)
            per = re.sub(r'\s*/?\s*[A-Za-z]+\d*\s*$', '', per_raw.strip()).strip()
            d[per] = (float(val) if val.strip() not in ('', 'None') else None)
            suf = per_raw.strip()[len(per):].strip()
            if suf: CNOTAS.setdefault(os.path.basename(p), {})[per] = suf
    return d
CNOTAS = {}
scn = None
def leer_dta():
    global scn
    if scn is None:
        try:
            import pandas as pd
            scn = pd.read_stata(os.path.join(root, 'master', 'SCN.dta'), convert_categoricals=False)
        except Exception as e:
            scn = False; print(f'AVISO  master/SCN.dta no legible ({e}); solo se compara con raw/temp/AccesoBIE/*.csv')
    return scn
def congelado(s):
    for rel in (f'raw/SCN/bie/{s}.csv', f'raw/temp/AccesoBIE/{s}.csv'):     # el asset congelado manda; raw/temp es la copia que deja el motor
        p = os.path.join(root, rel)
        if os.path.isfile(p):
            b = open(p, 'rb').read()
            return leer_csv(p), rel, sha_bytes(b), datetime.datetime.fromtimestamp(os.path.getmtime(p), datetime.timezone.utc).strftime('%Y-%m-%d')
    d = leer_dta()
    if d is not False and d is not None and nombre.get(s) in d.columns:
        col = nombre[s]
        vals = {str(int(a)): (float(v) / 1e6 if v == v else None) for a, v in zip(d['anio'], d[col])}
        p2 = os.path.join(root, 'master', 'SCN.dta')
        return vals, f'master/SCN.dta:{col} (÷1e6; años sin dato BIE vienen del pastcast)', sha_bytes(open(p2, 'rb').read()), datetime.datetime.fromtimestamp(os.path.getmtime(p2), datetime.timezone.utc).strftime('%Y-%m-%d')
    return None, None, None, None

# ── 3. BIE: API oficial (la misma URL que AccesoBIE.ado try_api) y, si la API no responde (HTTP 400 con el token
#       configurado, 2026-10-31), la consulta pública de exportación del BIE (.aspx), el mismo respaldo de AccesoBIE.ado.
#       La vía usada se declara por serie. Los sufijos del periodo («2025 p1», «r1») son la etiqueta INEGI (preliminar/revisada). ──
BASE = 'https://www.inegi.org.mx/app/api/indicadores/desarrolladores/jsonxml'
EXPORT = 'https://www.inegi.org.mx/app/indicadores/exportacion.aspx'
import html as _html, urllib.parse
def bie_api(s):
    err = ''
    for banco in ('BIE-BISE', 'BISE'):     # las fuentes que documenta el INEGI y usa AccesoBIE.ado; 'BIE' a secas responde 400
        url = f'{BASE}/INDICATOR/{s}/es/00/false/{banco}/2.0/{token}?type=json'
        for intento in range(2):
            try:
                with abrir(url, 60) as r:
                    data = json.loads(r.read().decode('utf-8'))
                if isinstance(data, dict) and data.get('Series'):
                    se = data['Series'][0]
                    vals, notas = {}, {}
                    for o in se.get('OBSERVATIONS') or []:
                        per = str(o.get('TIME_PERIOD', '')).strip()
                        v = o.get('OBS_VALUE')
                        vals[per] = (float(v) if v not in (None, '', 'N/E') else None)
                        # La API da el estado de la cifra en OBS_STATUS y la exportación, en el periodo. 1 = «p1», preliminar; 3 = definitiva, sin
                        # etiqueta: así coinciden las 525 series en 2024 y 2025. Otro estado se escribe tal cual, para que se vea.
                        st = str(o.get('OBS_STATUS') or '').strip()
                        suf = {'1': 'p1', '3': '', '': ''}.get(st, f'e{st}')
                        RAWPER.setdefault(s, {})[per] = f'{per} {suf}'.strip()
                        et = ' '.join(x for x in [suf and f'{suf} (estado {st} de la API: {"preliminar" if st == "1" else "sin equivalencia conocida"})']
                                      + [str(o.get(k)) for k in ('OBS_EXCEPTION', 'OBS_NOTE', 'OBS_SOURCE') if o.get(k) not in (None, '', 'null')] if x)
                        if et: notas[per] = et
                    meta = {k: se.get(k) for k in ('INDICADOR', 'FREQ', 'UNIT', 'UNIT_MULT', 'LASTUPDATE', 'STATUS', 'NOTE', 'SOURCE') if se.get(k) not in (None, '')}
                    return vals, notas, meta, f'API {banco}', None
                err = f'{banco}: respuesta sin Series'; break
            except urllib.error.HTTPError as e:
                err = f'{banco}: HTTP {e.code}'; break          # 4xx es definitivo: no se reintenta
            except Exception as e:
                err = f'{banco}: {e}'.replace(token, '[token]'); time.sleep(2)
    return None, None, None, None, err
def bie_export(s):
    params = {'cveser': s, 'bie': 'false', 'aamin': '1980', 'aamax': '9999', 'ordena': 'a', 'ordenaPeriodo': 'ap', 'orientacion': 'v',
              'frecuencia': 'Todo', 'estadistico': 'false', 'FileFormat': 'iqy', 'ag': '0', 'subapp': 'BIE', 'tematica': '3', 'tyExp': '1', 'view': 'filas'}
    err = ''
    for intento in range(3):
        try:
            with abrir(EXPORT + '?' + urllib.parse.urlencode(params), 90) as r:
                b = r.read().decode('utf-8', 'replace')
            i = b.find('tableContainerSinScroll')
            if i < 0: return None, None, None, None, 'exportación: la página no trae tabla (¿clave inexistente?)'
            tab = b[i:b.find('</table>', i)]
            rows = re.findall(r'<tr[^>]*>(.*?)</tr>', tab, flags=re.S)
            vals, notas, titulo = {}, {}, ''
            for k, row in enumerate(rows):
                cells = [_html.unescape(re.sub(r'<[^>]+>', '', c)).strip() for c in re.findall(r'<t[dh][^>]*>(.*?)</t[dh]>', row, flags=re.S)]
                if k == 0:
                    titulo = cells[2] if len(cells) >= 3 else ''; continue
                if len(cells) < 3 or not cells[0]: continue
                per_raw, val = cells[0], cells[2].replace(',', '').strip()
                per = re.sub(r'\s*/?\s*[A-Za-z]+\d*\s*$', '', per_raw).strip()     # como AccesoBIE.ado: «2025 p1» → «2025»
                suf = per_raw[len(per):].strip()
                RAWPER.setdefault(s, {})[per] = per_raw.strip()                      # periodo tal cual (con etiqueta) para el asset
                vals[per] = (float(val) if val not in ('', 'ND', 'N/E', '-') else None)
                if suf: notas[per] = suf + ' (etiqueta INEGI en el periodo: p = preliminar, r = revisada)'
            m = re.search(r'Fecha de consulta:\s*([0-9/]+\s+[0-9:]+)', b)
            meta = {'INDICADOR': s, 'TITULO': re.sub(r'\s*/[A-Za-z]\d*', '', titulo), 'NOTAS_TITULO': ' '.join(re.findall(r'/[A-Za-z]\d*', titulo)), 'FECHA_CONSULTA_INEGI': m.group(1) if m else ''}
            return vals, notas, meta, 'exportación pública (.aspx)', None
        except Exception as e:
            err = f'exportación: {e}'; time.sleep(3)
    return None, None, None, None, err
api_fallas = {}
RAWPER = {}   # serie -> {periodo normalizado: periodo tal como lo publica el BIE («2025 p1»)}
def bie(s):
    vals, notas, meta, via, err = bie_api(s)
    if vals is not None: return vals, notas, meta, via, None
    api_fallas[s] = err
    vals, notas, meta, via, err2 = bie_export(s)
    if vals is not None: return vals, notas, meta, via + f' [API: {err}]', None
    return None, None, None, None, f'API: {err}; {err2}'

# ── 4. Comparar ──
filas, resumen, nocomp = [], [], []
BVALS = {}
POST = []     # (serie, variable, año, congelado, BIE, Δ % PIB) de los años posteriores al de referencia
pib_cong = congelado('724025')[0] or {}
for s in series:
    if s not in nombre: continue
    cvals, cfuente, csha, cfecha = congelado(s)
    bvals, bnotas, bmeta, via, err = bie(s)
    if err or bvals is None:
        nocomp.append((s, nombre[s], f'BIE no respondió: {err}')); continue
    canon = 'periodo,valor\n' + ''.join(f'{p},{"" if v is None else str(v)}\n' for p, v in bvals.items())
    bsha = sha_bytes(canon.encode('utf-8'))
    if cvals is None:
        nocomp.append((s, nombre[s], 'sin serie congelada (ni raw/temp/AccesoBIE ni master/SCN.dta)')); continue
    en_ref = lambda p: anio_de(p) is not None and anio_de(p) <= ANIO_REF
    fuera = sorted({p for p in set(cvals) | set(bvals) if not en_ref(p)}, key=lambda x: (len(x), x))
    comunes = sorted({p for p in set(cvals) & set(bvals) if en_ref(p)}, key=lambda x: (len(x), x))
    solo_bie = sorted({p for p in set(bvals) - set(cvals) if en_ref(p)}, key=lambda x: (len(x), x))
    solo_cong = sorted({p for p in set(cvals) - set(bvals) if en_ref(p)}, key=lambda x: (len(x), x))
    dif = []
    for p in comunes:
        a, b = cvals[p], bvals[p]
        if a is None and b is None: continue
        if a is None or b is None or a != b:
            pib = pib_cong.get(p)
            d = (None if a is None or b is None else b - a)
            dpib = (None if d is None or not pib else d / pib * 100)
            dif.append((p, a, b, d, dpib, bnotas.get(p, '')))
            filas.append((s, nombre[s], p, a, b, d, dpib, bnotas.get(p, ''), cfuente))
    etiqueta_ult = ''
    dentro = [p for p in bvals if en_ref(p)]
    if dentro:
        ult = max(dentro, key=lambda x: (len(x), x))
        etiqueta_ult = f'{ult}: {bnotas.get(ult, "sin sufijo ni nota: cifra definitiva")}'
    if fuera:
        etiqueta_ult += ' · fuera de referencia: ' + '; '.join(f'{p} {bnotas.get(p, "")}'.strip() for p in fuera if p in bvals)
    BVALS[s] = (bvals, bnotas, bmeta, via)
    # Años posteriores al de referencia: no son ancla, pero la proyección parte de ellos; se cuentan aparte
    for p in fuera:
        if cvals.get(p) != bvals.get(p):
            a, b, pib = cvals.get(p), bvals.get(p), pib_cong.get(p)
            POST.append((s, nombre[s], p, a, b, (None if a is None or b is None or not pib else (b - a) / pib * 100)))
    resumen.append({'serie': s, 'nombre': nombre[s], 'etiqueta': etiqueta.get(nombre[s], ''), 'uso': INVENTARIO.get(s, '(solo UpdateSCN)'),
                    'congelado': {'fuente': cfuente, 'sha256': csha, 'fecha_archivo': cfecha, 'n': len(cvals)},
                    'bie': {'via': via, 'sha256_canonico': bsha, 'n': len(bvals), 'lastupdate': (bmeta or {}).get('LASTUPDATE') or (bmeta or {}).get('FECHA_CONSULTA_INEGI'), 'nota_serie': (bmeta or {}).get('NOTE') or (bmeta or {}).get('NOTAS_TITULO'), 'etiqueta_ultimo': etiqueta_ult, 'consulta': fecha},
                    'comparacion': {'anio_referencia': ANIO_REF, 'anios_comunes': len(comunes), 'diferencias': len(dif), 'solo_bie': solo_bie, 'solo_congelado': solo_cong, 'fuera_referencia': fuera,
                                    'dmax': max((abs(x[3]) for x in dif if x[3] is not None), default=0.0)}})

# ── 5. CSI (opcional): cuadros y filas que lee el motor (SCN.ado §9-§25b y SCNHogaresS14) ──
csi_rep = None
if csi:
    CELDAS = [('CSI_103', 60, 'IngMixto B.3b (U/A)'), ('CSI_103', 41, 'SSImputada D.122 (U/A)'), ('CSI_103', 54, 'SubProductos D.31 (U/A)'),
              ('CSI_103', 58, 'SubProduccion D.39 (U/A)'), ('CSI_103', 62, 'DepMix P.51c2 (U/A)'), ('CSI_106', 59, 'ExBOpNoFin B.2b (U/A)'),
              ('CSI_109', 59, 'ExBOpFin B.2b (U/A)'), ('CSI_118', 59, 'ExBOpISFLSH B.2b (U/A)'), ('CSI_115', 59, 'ExBOpHog B.2b (U/A)'),
              ('CSI_112', 59, 'ExBOpGob B.2b (U/A)'), ('CSI_106', 63, 'ExNOpNoFin B.2n (U/A)'), ('CSI_109', 63, 'ExNOpFin B.2n (U/A)'),
              ('CSI_118', 63, 'ExNOpISFLSH B.2n (U/A)'), ('CSI_115', 63, 'ExNOpHog B.2n (U/A)'), ('CSI_112', 63, 'ExNOpGob B.2n (U/A)'),
              ('CSI_103', 170, 'AhorroB B.8b (U/A)'), ('CSI_103', 152, 'IngDisp B.6b (U/A)'),
              ('CSI_115', 170, 'AhorroHogB B.8b'), ('CSI_115', 171, 'AhorroHogN B.8n'), ('CSI_115', 166, 'ConHogS14 P.3'), ('CSI_115', 176, 'ConEfecHogS14 P.4'),
              ('CSI_115', 117, 'ContribSocHog D.61'), ('CSI_115', 127, 'ContribComplHog D.614'), ('CSI_103', 25, 'ImpProductosS1 D.21 (R/P)'),
              ('CSI_103', 26, 'SubProductosS1 D.31 (R/P)'), ('CSI_115', 169, 'AjustePensHog D.8 (R/P)'), ('CSI_115', 131, 'PrestSocHog D.62 (R/P)'),
              ('CSI_115', 151, 'OtrasTransfHog D.759 (R/P)'), ('CSI_115', 69, 'ExNOpHogS14 B.2n (R/P)'), ('CSI_115', 70, 'MixNHogS14 B.3n (R/P)'),
              ('CSI_115', 95, 'RentaPropHog D.4 (R/P y U/A)'), ('CSI_115', 157, 'D.63 (verificación P.4 − P.3)'),
              # v8.15b (E1/E3): anclas firmadas y filas de sector de la identidad del PIB (SCNHogaresS14)
              ('CSI_115', 71, 'D1HogS14 D.1 (R/P)'), ('CSI_115', 99, 'D422Hog D.422 (R/P)'), ('CSI_115', 103, 'D442Hog D.442 (R/P)'), ('CSI_115', 150, 'RemesasHogS14 D.752 (R/P)'),
              ('CSI_115', 114, 'ImpIngHog D.5 (U/A)'), ('CSI_115', 139, 'OtrasTransfHogR/U D.7 (R/P y U/A)'),
              ('CSI_106', 110, 'B5nNoFin B.5n (U/A)'), ('CSI_109', 110, 'B5nFin B.5n (U/A)'), ('CSI_112', 110, 'B5nGob B.5n (U/A)'), ('CSI_118', 110, 'B5nISFLSH B.5n (U/A)'),
              ('CSI_112', 80, 'ImpProdGobR D.2 (R/P)'), ('CSI_112', 89, 'SubGobR D.3 (R/P)'), ('CSI_112', 95, 'RentaPropGob D.4 (R/P y U/A)'),
              ('CSI_121', 71, 'RemRowU D.1 (U/A)'), ('CSI_121', 95, 'RentaPropRow D.4 (U/A y R/P)'),
              ('CSI_103', 27, 'PIBCSI B.1b (U/A)'), ('CSI_103', 28, 'CapFijCSI P.51c (U/A)'), ('CSI_103', 110, 'B5nS1 B.5n (U/A)'),
              # 8.16b (CUAD-1 firma): D.51 por sector pagador, P.3 de las ISFLSH, D.61 recibido por sector y B.2n de las sociedades (SCNHogaresS14)
              ('CSI_115', 115, 'D51HogS14 D.51 (U/A)'), ('CSI_106', 115, 'D51NoFin D.51 (U/A)'), ('CSI_109', 115, 'D51Fin D.51 (U/A)'),
              ('CSI_118', 166, 'ConISFLSH P.3 (U/A)'), ('CSI_112', 117, 'CuotasGobR D.61 (R/P)'), ('CSI_109', 117, 'CuotasFinR D.61 (R/P)'),
              ('CSI_106', 117, 'CuotasNoFinR D.61 (R/P)'), ('CSI_118', 117, 'CuotasISFLSHR D.61 (R/P)'),
              ('CSI_106', 63, 'B2nNoFin B.2n (U/A)'), ('CSI_109', 63, 'B2nFin B.2n (U/A)'),
              # 8.17 (CUAD-2 §6.4; lector SCNSectores de SCN.ado): celdas por sector del Sankey de la economía completa
              ('CSI_103', 171, 'B8nS1 B.8n (U/A)'), ('CSI_103', 153, 'B6nS1 B.6n (U/A)'), ('CSI_103', 265, 'B9S1 B.9 (U/A)'), ('CSI_103', 166, 'P3S1 P.3 (U/A)'),
              ('CSI_106', 114, 'D5NoFin D.5 (U/A)'), ('CSI_106', 131, 'D62NoFinU D.62 (U/A)'), ('CSI_106', 139, 'D7NoFinU/R D.7 (U/A y R/P)'), ('CSI_106', 140, 'D71NoFinU D.71 (U/A)'),
              ('CSI_106', 143, 'D72NoFinR D.72 (R/P)'), ('CSI_106', 149, 'D751NoFinU D.751 (U/A)'), ('CSI_106', 151, 'D759NoFinU/R D.759 (U/A y R/P)'), ('CSI_106', 153, 'B6nNoFin B.6n (U/A)'),
              ('CSI_106', 171, 'B8nNoFin B.8n (U/A)'), ('CSI_106', 189, 'P5nNoFin P.5n (U/A)'), ('CSI_106', 265, 'B9NoFin B.9 (U/A)'),
              ('CSI_109', 114, 'D5Fin D.5 (U/A)'), ('CSI_109', 131, 'D62FinU D.62 (U/A)'), ('CSI_109', 139, 'D7FinU/R D.7 (U/A y R/P)'), ('CSI_109', 140, 'D71FinU/R D.71 (U/A y R/P)'),
              ('CSI_109', 143, 'D72FinU/R D.72 (U/A y R/P)'), ('CSI_109', 149, 'D751FinU D.751 (U/A)'), ('CSI_109', 151, 'D759FinU/R D.759 (U/A y R/P)'), ('CSI_109', 153, 'B6nFin B.6n (U/A)'),
              ('CSI_109', 169, 'D8FinU D.8 (U/A)'), ('CSI_109', 171, 'B8nFin B.8n (U/A)'), ('CSI_109', 189, 'P5nFin P.5n (U/A)'), ('CSI_109', 265, 'B9Fin B.9 (U/A)'),
              ('CSI_112', 96, 'D41GobU D.41 (U/A)'), ('CSI_112', 105, 'D45GobR D.45 (R/P)'), ('CSI_112', 131, 'D62GobU D.62 (U/A)'), ('CSI_112', 139, 'D7GobU/R D.7 (U/A y R/P)'),
              ('CSI_112', 140, 'D71GobU D.71 (U/A)'), ('CSI_112', 143, 'D72GobR D.72 (R/P)'), ('CSI_112', 146, 'D73Gob D.73 (U/A)'), ('CSI_112', 147, 'D74GobU D.74 (U/A)'),
              ('CSI_112', 149, 'D751GobU D.751 (U/A)'), ('CSI_112', 151, 'D759GobU/R D.759 (U/A y R/P)'), ('CSI_112', 153, 'B6nGob B.6n (U/A)'), ('CSI_112', 157, 'D63GobU D.63 (U/A)'),
              ('CSI_112', 166, 'P3Gob P.3 (U/A)'), ('CSI_112', 168, 'P32Gob P.32 (U/A)'), ('CSI_112', 171, 'B8nGob B.8n (U/A)'), ('CSI_112', 189, 'P5nGob P.5n (U/A)'), ('CSI_112', 265, 'B9Gob B.9 (U/A)'),
              ('CSI_115', 116, 'D59Hog D.59 (U/A)'), ('CSI_115', 140, 'D71HogU D.71 (U/A)'), ('CSI_115', 143, 'D72HogR D.72 (R/P)'), ('CSI_115', 149, 'D751HogU D.751 (U/A)'),
              ('CSI_115', 150, 'D752HogU D.752 (U/A)'), ('CSI_115', 151, 'D759HogU D.759 (U/A)'), ('CSI_115', 153, 'B6nHog B.6n (U/A)'), ('CSI_115', 189, 'P5nHog P.5n (U/A)'), ('CSI_115', 265, 'B9Hog B.9 (U/A)'),
              ('CSI_118', 131, 'D62ISFLSHU D.62 (U/A)'), ('CSI_118', 139, 'D7ISFLSHU/R D.7 (U/A y R/P)'), ('CSI_118', 140, 'D71ISFLSHU D.71 (U/A)'), ('CSI_118', 149, 'D751ISFLSHR/U D.751 (R/P y U/A)'),
              ('CSI_118', 153, 'B6nISFLSH B.6n (U/A)'), ('CSI_118', 157, 'D63ISFLSHU D.63 (U/A)'), ('CSI_118', 171, 'B8nISFLSH B.8n (U/A)'), ('CSI_118', 265, 'B9ISFLSH B.9 (U/A)'),
              ('CSI_121', 66, 'B11Row B.11 (R/P)'), ('CSI_121', 139, 'D7RowU/R D.7 (U/A y R/P)'), ('CSI_121', 172, 'B12Row B.12 (U/A)'), ('CSI_121', 265, 'B9Row B.9 (U/A)')]
    # El INEGI renumera los cuadros entre ediciones (hogares: CSI_115 hasta nov-2026, CSI_119 en dic-2026). Por eso el cuadro se busca por su
    # TITULO (fila 3) y el sector de la fila 6, nunca por su número. En el repo cada sector conserva una clave fija, la que usan SCN.ado,
    # scn-celdas.md y /metodo; el número del INEGI de cada edición queda en el manifest (scn_vintage.csi.cuadros.<clave>.cuadro_inegi).
    SECTORES = {'CSI_103': ('S.1', 'Economía interna'), 'CSI_106': ('S.11', 'Sociedades no financieras'), 'CSI_109': ('S.12', 'Sociedades financieras'),
                'CSI_112': ('S.13', 'Gobierno general'), 'CSI_115': ('S.14', 'Hogares'),
                'CSI_118': ('S.15', 'Instituciones sin fines de lucro al servicio de los hogares (ISFLSH)'), 'CSI_121': ('S.2', 'Resto del mundo')}
    def limpio(x):
        return re.sub(r'\s+', ' ', str(x)).strip() if x is not None else ''
    def titulo_de(c):
        cod, nom = SECTORES[c]
        pref = '' if cod in ('S.1', 'S.2') else 'Economía interna/ '
        return f'Serie por sector institucional/ {pref}{nom}/ Precios corrientes en millones de pesos/ 2003-'
    def hoja(b):
        return openpyxl.load_workbook(io.BytesIO(b), read_only=True, data_only=True).active
    def leer_cuadro(b, c, origen):
        # Lee el cuadro completo y comprueba título, sector, años y lado (U/A, R/P) de cada columna. Lo que no coincide detiene la comparación.
        filas_ = [[x.value for x in r] for r in hoja(b).iter_rows(min_row=1)]
        t = limpio(filas_[2][0])
        if not re.fullmatch(re.escape(titulo_de(c)) + r'\d{4}', t): raise RuntimeError(f'{origen}: el título es «{t}» y se esperaba «{titulo_de(c)}AAAA»')
        ult = int(t[-4:])
        for k, y in enumerate(range(2003, ult + 1)):
            i = 1 + 2*k
            if limpio(filas_[4][i]) != str(y): raise RuntimeError(f'{origen}: la columna {i + 1} es «{limpio(filas_[4][i])}» y se esperaba {y}')
            if limpio(filas_[5][i]) != ' - '.join(SECTORES[c]): raise RuntimeError(f'{origen}: el sector de {y} es «{limpio(filas_[5][i])}» y se esperaba «{" - ".join(SECTORES[c])}»')
            if not limpio(filas_[6][i]).startswith('U/A') or not limpio(filas_[6][i + 1]).startswith('R/P'): raise RuntimeError(f'{origen}: las columnas de {y} no son U/A y R/P')
        if not 2003 <= ANIO_REF <= ult: raise RuntimeError(f'{origen}: no trae el año de referencia {ANIO_REF} (llega a {ult})')
        return {'titulo': t, 'edicion': limpio(filas_[1][0]), 'ultimo': ult, 'filas': filas_, 'rotulos': [limpio(r[0]) if r else '' for r in filas_]}
    def celda(r, i):
        v = r[i] if i < len(r) else None
        return None if v is None or (isinstance(v, str) and not v.strip()) else v
    csi_rep = {'zip': 'https://www.inegi.org.mx/contenidos/programas/si/2018/tabulados/ori/tabulados_CSI.zip', 'cuadros': {}, 'celdas': []}
    try:
        import openpyxl
        tmp = tempfile.mkdtemp(prefix='refrescar-csi-')
        zp = os.path.join(tmp, 'tabulados_CSI.zip')
        with abrir(csi_rep['zip'], 300) as r:
            open(zp, 'wb').write(r.read())
        csi_rep['zip_sha256'] = sha_bytes(open(zp, 'rb').read())
        csi_rep['zip_local'] = zp
        z = zipfile.ZipFile(zp)
        titulos = {}
        for n in z.namelist():
            if not re.fullmatch(r'CSI_\d+\.xlsx', n): continue
            fila3 = next(hoja(z.read(n)).iter_rows(min_row=3, max_row=3, max_col=1, values_only=True), None)
            titulos.setdefault(limpio(fila3[0]) if fila3 else '', []).append(n[:-5])
        for c in sorted({c for c, _, _ in CELDAS}):
            cand = [n for t, ns in titulos.items() if re.fullmatch(re.escape(titulo_de(c)) + r'\d{4}', t) for n in ns]
            if len(cand) != 1: raise RuntimeError(f'{c}: {len(cand)} cuadros del zip llevan el título «{titulo_de(c)}AAAA» ({", ".join(cand) or "ninguno"}) y se esperaba uno')
            inegi = cand[0]
            nuevo = z.read(f'{inegi}.xlsx')
            B_ = leer_cuadro(nuevo, c, f'{inegi} del zip')
            viejo_r = next((r for r in (f'raw/SCN/{c}.xlsx', f'raw/temp/SCN/{c}.xlsx') if os.path.isfile(os.path.join(root, r))), None)
            viejo = open(os.path.join(root, viejo_r), 'rb').read() if viejo_r else None
            A_ = leer_cuadro(viejo, c, viejo_r) if viejo else None
            csi_rep['cuadros'][c] = {'cuadro_inegi': inegi, 'sector': SECTORES[c][0], 'titulo': B_['titulo'], 'edicion': B_['edicion'], 'ultimo_anio': B_['ultimo'],
                                     'sha256_congelado': sha_bytes(viejo) if viejo else None, 'sha256_bie': sha_bytes(nuevo), 'igual': (viejo is not None and sha_bytes(viejo) == sha_bytes(nuevo)),
                                     'ultimo_congelado': A_['ultimo'] if A_ else None, 'filas': len(B_['filas']),
                                     'rotulos_distintos': (sum(1 for i in range(max(len(A_['rotulos']), len(B_['rotulos']))) if A_['rotulos'][i:i + 1] != B_['rotulos'][i:i + 1]) if A_ else None)}
            # columnas: pares (U/A, R/P) desde B = 2003; U/A del año y = 1 + 2*(y−2003), R/P = la siguiente (base 0)
            cu_ = 1 + 2*(ANIO_REF - 2003)
            for cu, fila, desc in CELDAS:
                if cu != c: continue
                cod = re.search(r'\b[A-Z]\.\d+[a-z]?\d?', desc).group(0)
                rot = B_['rotulos'][fila - 1]
                if not rot.startswith(f'{cod} - '): raise RuntimeError(f'{inegi} ({SECTORES[c][0]}): la fila {fila} dice «{rot}» y se esperaba {cod}')
                if A_ and rot != A_['rotulos'][fila - 1]: raise RuntimeError(f'{inegi} ({SECTORES[c][0]}): la fila {fila} dice «{rot}» y la congelada, «{A_["rotulos"][fila - 1]}»')
                rb = B_['filas'][fila - 1]; ra = A_['filas'][fila - 1] if A_ else None
                difs = [(i, celda(ra, i), celda(rb, i)) for i in range(1, cu_ + 2) if celda(ra, i) != celda(rb, i)] if A_ else []
                csi_rep['celdas'].append({'cuadro': c, 'cuadro_inegi': inegi, 'fila': fila, 'descripcion': desc, 'rotulo_congelado': A_['rotulos'][fila - 1] if A_ else None, 'rotulo_bie': rot,
                                          'columnas_distintas': len(difs), 'anio_referencia': ANIO_REF, 'UA': celda(rb, cu_), 'RP': celda(rb, cu_ + 1),
                                          'UA_congelado': celda(ra, cu_) if A_ else None, 'RP_congelado': celda(ra, cu_ + 1) if A_ else None,
                                          'posteriores': {str(y): {'UA': celda(rb, 1 + 2*(y - 2003)), 'RP': celda(rb, 2 + 2*(y - 2003))} for y in range(ANIO_REF + 1, B_['ultimo'] + 1)},
                                          'detalle': [{'anio': 2003 + (i - 1)//2, 'lado': 'U/A' if i % 2 else 'R/P', 'congelado': a, 'bie': b} for i, a, b in difs][:50]})
        ults = {c: v['ultimo_anio'] for c, v in csi_rep['cuadros'].items()}
        if len(set(ults.values())) != 1 or len({v['edicion'] for v in csi_rep['cuadros'].values()}) != 1: raise RuntimeError(f'los cuadros no son de la misma edición: {ults}')
    except Exception as e:
        csi_rep['error'] = f'{type(e).__name__}: {e}'

# ── 6. Reporte ──
dif_tot = sum(r['comparacion']['diferencias'] for r in resumen)
sellos = sum(1 for r in resumen if r['comparacion']['diferencias'] or r['comparacion']['solo_bie'] or r['comparacion']['solo_congelado'])
con_fuera = sum(1 for r in resumen if r['comparacion']['fuera_referencia'])
md = [f'# refrescar-scn --comparar — {fecha}', '', f'Repo: `{root}` · series pedidas: {len(series)} · comparadas: {len(resumen)} · no comparadas: {len(nocomp)} · con celdas distintas: {sum(1 for r in resumen if r["comparacion"]["diferencias"])} · con años ≤ referencia solo en un lado: {sum(1 for r in resumen if r["comparacion"]["solo_bie"] or r["comparacion"]["solo_congelado"])} · celdas distintas: {dif_tot}', '',
      f'Año de referencia: **{ANIO_REF}** ({anio_fuente}); se comparan los años ≤ {ANIO_REF}. Series con años posteriores: {con_fuera} (sección «Fuera del año de referencia»; no son revisión).', '',
      'Tolerancia cero sobre el valor publicado. «Congelado» = lo que el motor leyó la última vez (raw/SCN/; si falta, raw/temp/ o master/SCN.dta). ' + ('' if congelar else 'Nada se escribe en raw/ ni en el manifest.'), '',
      '## Resumen por serie', '', '| Serie | Variable | Uso en el motor | Congelado (fuente, fecha, sha256) | BIE (vía; LASTUPDATE o fecha de consulta INEGI; sha256 canónico) | Años comunes (≤ ref) | Distintos | Solo BIE (≤ ref) | Fuera de referencia | Etiqueta INEGI último dato (≤ ref) |', '|---|---|---|---|---|---:|---:|---|---|---|']
for r in resumen:
    c, b, k = r['congelado'], r['bie'], r['comparacion']
    md.append(f"| {r['serie']} | `{r['nombre']}` {r['etiqueta']} | {r['uso']} | {c['fuente']}, {c['fecha_archivo']}, `{(c['sha256'] or '')[:12]}` | {b['via']}; {b['lastupdate']}; `{b['sha256_canonico'][:12]}` | {k['anios_comunes']} | {k['diferencias']} | {' '.join(k['solo_bie']) or '—'} | {' '.join(k['fuera_referencia']) or '—'} | {b['etiqueta_ultimo']} |")
if api_fallas:
    md += ['', f'**API oficial del BIE:** no respondió en {len(api_fallas)} serie(s) con el token configurado (p. ej. {sorted(api_fallas.items())[0][1]}); se usó la consulta pública de exportación del BIE (.aspx), el mismo respaldo de `AccesoBIE.ado`. Revisar el token (set_token.do) o la API antes de 8.15b.']
md += ['', '## Celdas distintas (serie, año, congelado, BIE, Δ, Δ % del PIB del año, etiqueta INEGI)', '']
if filas:
    md += ['| Serie | Variable | Año | Congelado | BIE | Δ | Δ % PIB | Etiqueta | Fuente congelada |', '|---|---|---|---:|---:|---:|---:|---|---|']
    for s, n, p, a, b, d, dp, et, f in filas:
        md.append(f"| {s} | `{n}` | {p} | {a if a is not None else 'N/E'} | {b if b is not None else 'N/E'} | {'' if d is None else f'{d:,.3f}'} | {'' if dp is None else f'{dp:.4f}'} | {et} | {f} |")
else:
    md.append('Ninguna: sin revisión INEGI en las celdas comparadas.')
if con_fuera:
    md += ['', f'## Fuera del año de referencia ({ANIO_REF})', '', 'Años que el BIE o lo congelado traen después del año ENIGH del motor. No se comparan ni cuentan como revisión; un refresco los incorporaría y movería el pastcast/forecast de SCN.ado (entra solo por PR de datos).', '']
    for r in resumen:
        if r['comparacion']['fuera_referencia']:
            cn = CNOTAS.get(f"{r['serie']}.csv", {})
            md.append(f"- {r['serie']} `{r['nombre']}`: " + ', '.join(f"{a}{' (congelado: ' + cn[a] + ')' if a in cn else ''}" for a in r['comparacion']['fuera_referencia']))
if nocomp:
    md += ['', '## No comparadas', ''] + [f'- {s} `{n}`: {m}' for s, n, m in nocomp]
if csi_rep is not None:
    md += ['', '## CSI (tabulados por sector institucional)', '', f"zip: {csi_rep['zip']} sha256 `{csi_rep.get('zip_sha256', '')[:12]}`" + (f" · ERROR: {csi_rep['error']}" if 'error' in csi_rep else ''), '']
    md += ['Cada cuadro se busca por su título, no por su número. «Clave» es el nombre fijo del sector en el repo; «Número INEGI», el que trae hoy el zip.', '',
           '| Clave | Sector | Número INEGI | Último año, congelado | Último año, descargado | Rótulos distintos | Congelado | Descargado | |', '|---|---|---|---:|---:|---:|---|---|---|']
    for c, v in csi_rep['cuadros'].items():
        md.append(f"| {c} | {v['sector']} | {v['cuadro_inegi']} | {v['ultimo_congelado'] or '—'} | {v['ultimo_anio']} | {'—' if v['rotulos_distintos'] is None else v['rotulos_distintos']} | `{(v['sha256_congelado'] or 'ausente')[:12]}` | `{v['sha256_bie'][:12]}` | {'igual' if v['igual'] else 'DISTINTO (o sin congelado)'} |")
    # ¿BIE y cuadros son de la misma edición? PIB = B.1b y consumo de capital fijo = P.51c, en el año de referencia y en los posteriores
    for s, fila_, rot_ in (('724025', 27, 'PIB del BIE (724025) − B.1b de S.1'), ('724028', 28, 'Consumo de capital fijo del BIE (724028) − P.51c de S.1')):
        x = next((y for y in csi_rep['celdas'] if y['cuadro'] == 'CSI_103' and y['fila'] == fila_), None)
        if s in BVALS and x:
            pares_ = [(ANIO_REF, x['UA'])] + [(int(y), q['UA']) for y, q in sorted(x['posteriores'].items())]
            md += ['', f'Misma edición: {rot_}, millones de pesos: ' + '; '.join(f'{y}, {BVALS[s][0][str(y)] - q:,.3f}' for y, q in pares_ if isinstance(q, (int, float)) and BVALS[s][0].get(str(y)) is not None) + '.']
    cd = [x for x in csi_rep['celdas'] if x['columnas_distintas']]
    md += ['', f"Filas del inventario comparadas hasta {ANIO_REF}: {len(csi_rep['celdas'])}, todas con su rótulo comprobado; con celdas distintas: {len(cd)}.", '']
    if cd:
        md += [f'| Clave | Fila | Variable | Rótulo | Años distintos | {ANIO_REF} U/A congelado | {ANIO_REF} U/A nuevo | {ANIO_REF} R/P congelado | {ANIO_REF} R/P nuevo |', '|---|---:|---|---|---|---:|---:|---:|---:|']
        num = lambda v: f'{v:,.3f}' if isinstance(v, (int, float)) else ''
        for x in cd: md.append(f"| {x['cuadro']} | {x['fila']} | {x['descripcion']} | {x['rotulo_bie']} | {' '.join(str(y) for y in sorted({d['anio'] for d in x['detalle']}))} | {num(x['UA_congelado'])} | {num(x['UA'])} | {num(x['RP_congelado'])} | {num(x['RP'])} |")
# Las diez que más cambian en el año de referencia, en % del PIB congelado de ese año
pib_ref = pib_cong.get(str(ANIO_REF))
def diez(pares, titulo):
    global md
    pares = sorted(((d / pib_ref * 100, n, a, b) for n, a, b, d in pares if d), key=lambda t: -abs(t[0]))[:10] if pib_ref else []
    md += ['', f'## {titulo}', '']
    if not pares: md.append('Ninguna.'); return
    md += [f'| Serie | Congelado | Nuevo | Δ % PIB {ANIO_REF} |', '|---|---:|---:|---:|'] + [f'| {n} | {a:,.3f} | {b:,.3f} | {p:+.4f} |' for p, n, a, b in pares]
diez([(f'{s} `{n}`', a, b, d) for s, n, p, a, b, d, _, _, _ in filas if p == str(ANIO_REF) and d is not None], f'Las diez series del BIE que más cambian en {ANIO_REF}')
if csi_rep is not None:
    diez([(f"{x['cuadro']} f.{x['fila']} {l} · {x['rotulo_bie']}", x[k + '_congelado'], x[k], x[k] - x[k + '_congelado']) for x in {(y['cuadro'], y['fila']): y for y in csi_rep['celdas']}.values()
          for k, l in (('UA', 'U/A'), ('RP', 'R/P')) if isinstance(x.get(k), (int, float)) and isinstance(x.get(k + '_congelado'), (int, float))], f'Las diez celdas de los cuadros por sector que más cambian en {ANIO_REF}')
md += ['', f'## Años posteriores a {ANIO_REF}: no son ancla; la proyección parte del último', '', f'Series del BIE con algún dato posterior distinto: {len({x[0] for x in POST})} de {len(resumen)}.']
if POST:
    md += ['', '| Serie | Año | Congelado | Nuevo | Δ % PIB |', '|---|---|---:|---:|---:|']
    md += [f"| {s} `{n}` | {p} | {'N/E' if a is None else f'{a:,.3f}'} | {'N/E' if b is None else f'{b:,.3f}'} | {'' if d is None else f'{d:+.4f}'} |" for s, n, p, a, b, d in sorted(POST, key=lambda x: -abs(x[5] or 0))[:10]]
texto = '\n'.join(md) + '\n'
stamp = hoy.strftime('%Y-%m-%d')
open(os.path.join(salida, f'refrescar-scn-{stamp}.md'), 'w', encoding='utf-8').write(texto)
json.dump({'consulta': fecha, 'anio_referencia': ANIO_REF, 'anio_referencia_fuente': anio_fuente, 'series': resumen, 'celdas_distintas': [dict(zip(('serie', 'nombre', 'anio', 'congelado', 'bie', 'delta', 'delta_pct_pib', 'etiqueta', 'fuente_congelada'), f)) for f in filas],
           'posteriores_distintos': [dict(zip(('serie', 'nombre', 'anio', 'congelado', 'bie', 'delta_pct_pib'), x)) for x in POST], 'no_comparadas': nocomp, 'csi': csi_rep}, open(os.path.join(salida, f'refrescar-scn-{stamp}.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(texto)
print(f'Reporte: {salida}/refrescar-scn-{stamp}.md (+ .json)')

# ── 7. --congelar (v8.15b, E4): assets en raw/SCN/ y registro scn_vintage en el manifest ──
if congelar:
    if nocomp or csi_rep is None or 'error' in csi_rep:
        print('refrescar-scn --congelar: NO se congela (hay series no comparadas o la CSI falló): «no comparado» no es «sin revisión» (exit 3).'); sys.exit(3)
    dest = os.path.join(root, 'raw', 'SCN')
    os.makedirs(os.path.join(dest, 'bie'), exist_ok=True)
    reg_bie = {}
    for r in resumen:
        s = r['serie']
        bvals, bnotas, bmeta, via = BVALS[s]
        # v8.15.2: la serie COMPLETA (todos los periodos que publica el BIE), con la etiqueta INEGI en el periodo («2025 p1»); los
        # posteriores al año de referencia quedan registrados aparte (posteriores_a_referencia) y el pastcast del motor parte de ellos
        pers = [p for p in bvals if anio_de(p) is not None]
        pers.sort(key=lambda x: (len(x), x))
        raw = RAWPER.get(s, {})
        canon = 'periodo,valor\n' + ''.join(f'{raw.get(p, p)},{"" if bvals[p] is None else repr(bvals[p])}\n' for p in pers)
        fp = os.path.join(dest, 'bie', f'{s}.csv')
        open(fp, 'w', encoding='utf-8', newline='\n').write(canon)
        en_ref = [p for p in pers if anio_de(p) <= ANIO_REF]
        post = [p for p in pers if anio_de(p) > ANIO_REF]
        ult_ref = max(en_ref, key=lambda x: (len(x), x)) if en_ref else ''
        ult = max(pers, key=lambda x: (len(x), x)) if pers else ''
        reg_bie[s] = {'variable': r['nombre'], 'etiqueta': r['etiqueta'], 'uso': r['uso'], 'archivo': f'raw/SCN/bie/{s}.csv',
                      'sha256': sha_bytes(canon.encode('utf-8')), 'n': len(pers), 'ultimo_congelado': raw.get(ult, ult),
                      'etiqueta_inegi_ultimo_congelado': bnotas.get(ult, 'sin sufijo ni nota: cifra definitiva'),
                      'ultimo_en_referencia': ult_ref, 'etiqueta_inegi_ultimo_en_referencia': bnotas.get(ult_ref, 'sin sufijo ni nota: cifra definitiva'),
                      'posteriores_a_referencia': [raw.get(p, p) for p in post],
                      'via': via, 'lastupdate': r['bie']['lastupdate'], 'consulta': fecha}
    reg_csi = {'zip': csi_rep['zip'], 'zip_sha256': csi_rep['zip_sha256'], 'consulta': fecha, 'cuadros': {}, 'celdas': []}
    z = zipfile.ZipFile(csi_rep['zip_local'])
    for c in sorted(csi_rep['cuadros']):
        q = csi_rep['cuadros'][c]
        b = z.read(f"{q['cuadro_inegi']}.xlsx")
        open(os.path.join(dest, f'{c}.xlsx'), 'wb').write(b)
        reg_csi['cuadros'][c] = {'archivo': f'raw/SCN/{c}.xlsx', 'cuadro_inegi': q['cuadro_inegi'], 'sector': q['sector'], 'titulo': q['titulo'], 'edicion': q['edicion'],
                                 'ultimo_anio': q['ultimo_anio'], 'sha256': sha_bytes(b), 'igual_al_anterior': q['igual']}
    for x in csi_rep['celdas']:
        reg_csi['celdas'].append({'cuadro': x['cuadro'], 'fila': x['fila'], 'descripcion': x['descripcion'], 'rotulo': x['rotulo_bie'],
                                  'anio': x['anio_referencia'], 'UA': x['UA'], 'RP': x['RP']})
    mp = os.path.join(root, '05_scripts', 'manifest.json')
    man = json.load(open(mp, encoding='utf-8'))
    man_new = {}
    for k, v in man.items():
        if k == 'assets':
            man_new['scn_vintage'] = {
                'regla': 'Assets congelados del SCN (CUAD-0 §4 bis; v8.15b E4, v8.15.2): raw/SCN/bie/<serie>.csv (periodo,valor; la serie COMPLETA que publica el BIE, con la etiqueta INEGI en el periodo: «2025 p1» = preliminar) y raw/SCN/CSI_1xx.xlsx, un cuadro por sector: CSI_1xx es la clave fija del sector en el repo y csi.cuadros.<clave>.cuadro_inegi, el número del cuadro en el zip del INEGI, que cambia entre ediciones; se busca por su título. UpdateSCN lee SOLO el asset (sello verde; sin asset o sha distinto aborta, salvo global rawwip, que descarga y lo declara: amarillo). Las anclas usan anio_referencia (= anioenigh); el marco 2027 (pastcast de SCN §1.2) parte del ultimo año congelado del asset (scn-celdas.md). Se reescriben SOLO con refrescar-scn.sh --congelar --todas en un PR de datos (CHANGELOG declara el delta). raw/SCN/ no se versiona: viaja con la Release.',
                'consulta': fecha, 'anio_referencia': ANIO_REF, 'anio_referencia_fuente': anio_fuente,
                'canal': 'API oficial del BIE con respaldo en la consulta pública de exportación (.aspx); la vía real de cada serie va en bie.<serie>.via',
                'series_congeladas': len(reg_bie), 'bie': reg_bie, 'csi': reg_csi}
        man_new[k] = v
    if 'scn_vintage' not in man_new:
        man_new['scn_vintage'] = man.get('scn_vintage')
    # asset: raw/SCN/scn-congelado-<anio>.zip (csv + xlsx, orden fijo, fecha fija: zip determinista) declarado en `assets` con `desde`
    zname = f'scn-congelado-{ANIO_REF}.zip'
    zpath = os.path.join(dest, zname)
    import zipfile as _zf
    with _zf.ZipFile(zpath, 'w', compression=_zf.ZIP_DEFLATED) as zz:
        for rel in sorted([f'bie/{s}.csv' for s in reg_bie] + [f'{c}.xlsx' for c in reg_csi['cuadros']]):
            zi = _zf.ZipInfo(rel, date_time=(ANIO_REF, 12, 31, 0, 0, 0)); zi.compress_type = _zf.ZIP_DEFLATED
            zz.writestr(zi, open(os.path.join(dest, rel), 'rb').read())
    zb = open(zpath, 'rb').read()
    desde = desde_arg.strip() or man.get('baseline') or man.get('version')
    entrada = {'name': zname, 'local_path': f'raw/SCN/{zname}', 'sha256': sha_bytes(zb), 'size_bytes': len(zb), 'desde': desde,
               'regla': 'Asset congelado del SCN (refrescar-scn.sh --congelar): bie/<serie>.csv (la serie completa) y CSI_1xx.xlsx; SCNCongelado lo desempaca en raw/SCN/ cuando faltan los archivos. `desde` = version en que entra a la Release: Gate 8 de publicar.sh no lo exige en Releases anteriores.'}
    assets = [a for a in man_new.get('assets', []) if a.get('name') != zname] + [entrada]
    man_new['assets'] = assets
    man_new['scn_vintage']['asset'] = zname
    json.dump(man_new, open(mp, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    open(mp, 'a', encoding='utf-8').write('\n')
    print(f'ASSET: {zpath} ({len(zb)} bytes, sha256 {sha_bytes(zb)[:12]}…, desde {desde}) declarado en manifest.assets')
    print(f'CONGELADO: {len(reg_bie)} series completas en {dest}/bie/ (año de referencia {ANIO_REF}; {sum(1 for v in reg_bie.values() if v["posteriores_a_referencia"])} con periodos posteriores, etiquetados), {len(reg_csi["cuadros"])} cuadros CSI en {dest}/, registro scn_vintage en {mp}')
csi_dist = bool(csi_rep) and ('error' in csi_rep or any(not v['igual'] for v in csi_rep['cuadros'].values()))
if nocomp or (csi_rep and 'error' in csi_rep):
    print(f'RESULTADO: NO COMPARADO en {len(nocomp)} serie(s)' + (' y CSI con error' if csi_rep and 'error' in csi_rep else '') + ' (exit 3): «no comparado» no es «sin revisión».'); sys.exit(3)
if dif_tot or csi_dist:
    print('RESULTADO: INEGI REVISÓ (exit 1): hay celdas distintas; el refresco entra solo por PR de datos (--congelar --todas).'); sys.exit(1)
anios_fuera = sorted({a for r in resumen for a in r['comparacion']['fuera_referencia']})
extra = f'; {con_fuera} serie(s) con años fuera del año de referencia {ANIO_REF} ({", ".join(anios_fuera)}): no se comparan' if con_fuera else ''
print(f'RESULTADO: sin revisión INEGI (exit 0): las celdas congeladas coinciden con el BIE hasta {ANIO_REF}' + extra + '.')
PYEOF
