#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""cifras-metodo.py — las cifras de los textos para personas de /metodo salen de archivos que escribe Stata.

Decisión de Ricardo Cantú (28-dic-2026): ninguna cifra publicada se escribe a mano; el texto las lleva a la vista entre
dos marcas invisibles y este guion las llena. Camino A del contrato de datos (reporte del encargo 18).

En el texto:    <!--c:Nombre-->33,667.023<!--/c-->
Aquí, CIFRAS:   Nombre → de qué archivo de Stata sale, cómo se lee y con qué formato se escribe.

Uso (desde la raíz del repo; solo biblioteca estándar; sin Stata):
    python3 05_scripts/publicar/cifras-metodo.py            llena las marcas de cada texto con el valor del archivo
    python3 05_scripts/publicar/cifras-metodo.py --check    no escribe: falla si una marca no trae el valor del archivo,
                                                            si nombra algo que no existe, si está mal formada o si
                                                            queda un número fuera de marcas que no esté permitido
    --raiz <dir>    otra raíz (la usa la prueba para sus controles negativos)

Fuentes del capítulo de hogares: los fixtures del ritual (14 cifras, primera rebanada) y metodo-hogares.json, que escribe
NTA.do §9 con scalarjson: los escalares MetH* que Households.do y NTA.do registran con `escalar` donde los calculan.

Fuera de marcas solo pueden quedar años, códigos, secciones y versiones (PERMITIDOS dice qué cuenta como cada uno). Un
número escrito con letra («dos tercios», «diez») va entre marcas como cualquier otro: el archivo trae el número y
PALABRAS dice cómo se escribe; si el motor cambia el número y no hay palabra para el nuevo, la prueba falla.
"""
import argparse
import json
import math
import os
import re
import sys

FIX = '05_scripts/pruebas/fixtures/'
G = FIX + 'nta-grupoedad.json'
PN = FIX + 'nta-panel-grupoedad-sexo.json'
O = FIX + 'output-default.txt'
MH = FIX + 'metodo-hogares.json'

# Textos que llevan marcas.
TEXTOS = ['02_documentacion/1_como-calcula/1_hogares.md']

# Nombre → fuente. `ruta`: llaves separadas por punto; «grupos[Total]» es la fila de `grupos` cuyo `grupo` es «Total»;
# en output.txt, «CUADRATURA[1]» es el primer valor de esa lista. `divisor` y `decimales` son el formato del texto:
# el número completo vive en el archivo de Stata; el texto no decide redondeos. `palabras`: el número se escribe con
# letra. `texto`: se copia tal cual (la versión de la corrida).
MMDP = dict(divisor=1e9, decimales=3)          # miles de millones de pesos, tres decimales
MDP = dict(divisor=1e6)                        # millones de pesos
PALABRAS = [(10, 'diez'), (2 / 3, 'dos tercios'), (1 / 3, 'un tercio'), (1e-9, 'una milmillonésima')]
CIFRAS = {
    'PIB':                 dict(archivo=PN, ruta='pib.valor', **MMDP),
    'ScnNegocios':         dict(archivo=G, ruta='S_vs_B8n.mixto_motor', **MMDP),
    'ScnRentas':           dict(archivo=G, ruta='ya_s14.B2n', **MMDP),
    'ScnRemesas':          dict(archivo=G, ruta='anclas.ROWTrans', **MMDP),
    'FactorSalarios':      dict(archivo=G, ruta='anclas.TaltimirSal', divisor=1, decimales=2),
    'FactorNegocios':      dict(archivo=G, ruta='anclas.TaltimirSelf', divisor=1, decimales=2),
    'IngresoLaboral':      dict(archivo=G, ruta='grupos[Total].YL', **MMDP),
    'IngresoCapital':      dict(archivo=G, ruta='ya_s14.YA_motor', **MMDP),
    'IngresoLaboralPIB':   dict(archivo=O, ruta='CUADRATURA[1]', divisor=1, decimales=3),
    'IngresoCapitalPIB':   dict(archivo=O, ruta='CUADRATURA[2]', divisor=1, decimales=3),
    'SectoresPIB':         dict(archivo=O, ruta='CUADRATURA[10]', divisor=1, decimales=0),
    'Progresividad':       dict(archivo=G, ruta='parametros.altimir_elasticidad', divisor=1, decimales=2),
    'PensionContributiva': dict(archivo=G, ruta='grupos[Total].TpubPens', divisor=1e9, decimales=1),
    'PensionBienestar':    dict(archivo=G, ruta='grupos[Total].TpubPAM', divisor=1e9, decimales=1),
    'VersionCorrida':      dict(archivo=MH, ruta='procedencia.version_simulador', texto=True),
}
# Escalares MetH* de metodo-hogares.json (scalarjson: escalares.<Nombre>.valor), con el formato del texto.
for _nombre, _formato in {
    'MetHEnighSalarios': MMDP, 'MetHScnSalarios': MMDP, 'MetHEnighNegocios': MMDP, 'MetHEnighRentas': MMDP,
    'MetHEnighRemesas': MMDP, 'MetHScnPropiedad': MMDP,
    'MetHFactorRentas': dict(divisor=1, decimales=2), 'MetHFactorRemesas': dict(divisor=1, decimales=2),
    'MetHPropiedadCoberturaTecho': dict(divisor=1, decimales=0),
    'MetHItanPisoAlto': dict(decimales=0, **MDP), 'MetHItanPctAlto': dict(divisor=1, decimales=1),
    'MetHProgresividadPareja': dict(divisor=1, decimales=0), 'MetHProgresividadMasCercana': dict(divisor=1, decimales=2),
    'MetHDobleVeces': dict(divisor=1, decimales=1), 'MetHTopePercentil': dict(divisor=1, decimales=1),
    'MetHTopeDesdeSalarios': dict(decimales=3, **MDP), 'MetHTopeDesdeNegocios': dict(decimales=3, **MDP),
    'MetHTopeFactorSalarios': dict(divisor=1, decimales=2), 'MetHTopeFactorNegocios': dict(divisor=1, decimales=2),
    'MetHTopePersonasSalarios': dict(divisor=1, decimales=0), 'MetHTopePersonasNegocios': dict(divisor=1, decimales=0),
    'MetHMaxSinTopeSalarios': dict(decimales=1, **MDP), 'MetHMaxSinTopeNegocios': dict(decimales=1, **MDP),
    'MetHMaxConTopeSalarios': dict(decimales=1, **MDP), 'MetHMaxConTopeNegocios': dict(decimales=1, **MDP),
    'MetHIsrAsalariadosFaltante': dict(divisor=1e9, decimales=1),
    'MetHAhorroPctRegistro': dict(divisor=1, decimales=0), 'MetHAhorroPctRegistros': dict(divisor=1, decimales=0),
    'MetHAhorroRegistros': dict(palabras=PALABRAS), 'MetHDeciles': dict(palabras=PALABRAS),
    'MetHMixtoTrabajo': dict(palabras=PALABRAS), 'MetHMixtoCapital': dict(palabras=PALABRAS),
    'MetHTolerancia': dict(palabras=PALABRAS),
}.items():
    CIFRAS[_nombre] = dict(archivo=MH, ruta='escalares.%s.valor' % _nombre, **_formato)

MARCA = re.compile(r'<!--c:([A-Za-z][A-Za-z0-9]*)-->(.*?)<!--/c-->')
SUELTA = re.compile(r'<!--/?c[:\-]')

# Lo único con dígitos que puede quedar fuera de marcas: años, códigos, secciones y versiones. Cada patrón dice qué es.
MESES = 'enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre'
PERMITIDOS = [
    ('código: archivo, clave o comando entre acentos graves', r'`[^`\n]*[A-Za-z_][^`\n]*`'),
    ('versión', r'\bv\d+\.\d+\.\d+\b'),
    ('sección', r'§ ?\d+(?:\.\d+)*'),
    ('año: fecha con día', r'\b\d{1,2} de (?:%s)\b' % MESES),
    ('código: cuenta nacional', r'\b[BDPS]\.\d+[a-z]?\b'),
    ('código: memo', r'\bCUAD-\d+\b'),
    ('código: FLAG', r'\bFLAG \d+(?:, \d+)*'),
    ('código: PR', r'\bPR #\d+\b'),
    ('código: publicación y sus páginas', r'\bLC/TS\.\d{4}/\d+|\bpp?\. \d+(?: y \d+)*'),
    ('código: llamada de nota al pie', r'\^\d+'),
    ('código: paso numerado', r'^\*\*\d+\. '),
    ('año', r'\b(?:19|20)\d{2}\b'),
]
PERMITIDOS = [(que, re.compile(patron)) for que, patron in PERMITIDOS]
NUMERO = re.compile(r'\d[\d.,]*\d|\d')


def fuera_de_marcas(texto):
    """[(línea, número)] de lo que tiene dígitos, no va entre marcas y no está en PERMITIDOS. No se revisan los
    comentarios HTML (instrucciones como «barras: 2,3», que no se publican) ni los bloques de código (la fórmula)."""
    sueltos, en_bloque = [], False
    for n, linea in enumerate(texto.split('\n'), 1):
        if linea.startswith('```'):
            en_bloque = not en_bloque
            continue
        if en_bloque:
            continue
        linea = re.sub(r'<!--.*?-->', ' ', MARCA.sub(' ', linea))
        for _, patron in PERMITIDOS:
            linea = patron.sub(' ', linea)
        sueltos += [(n, m.group(0)) for m in NUMERO.finditer(linea)]
    return sueltos


class Fuentes:
    def __init__(self, raiz):
        self.raiz, self.cache = raiz, {}

    def abrir(self, archivo):
        if archivo not in self.cache:
            with open(os.path.join(self.raiz, archivo), encoding='utf-8') as f:
                self.cache[archivo] = f.read() if archivo.endswith('.txt') else json.load(f)
        return self.cache[archivo]

    def dato(self, nombre):
        c = CIFRAS[nombre]
        dato = self.abrir(c['archivo'])
        if c['archivo'].endswith('.txt'):
            m = re.fullmatch(r'(\w+)\[(\d+)\]', c['ruta'])
            fila = re.search(r'^%s:\[(.*)\]\s*$' % m.group(1), dato, re.M)
            if not fila:
                raise KeyError('%s no está en %s' % (m.group(1), c['archivo']))
            return fila.group(1).split(',')[int(m.group(2)) - 1]
        for paso in c['ruta'].split('.'):
            m = re.fullmatch(r'(\w+)\[(\w+)\]', paso)
            if m:
                filas = [x for x in dato[m.group(1)] if x.get('grupo') == m.group(2)]
                if len(filas) != 1:
                    raise KeyError('%s: %d filas «%s» en %s' % (nombre, len(filas), m.group(2), c['archivo']))
                dato = filas[0]
            else:
                dato = dato[paso]
        return dato

    def valor(self, nombre):
        return float(self.dato(nombre))

    def texto(self, nombre):
        c = CIFRAS[nombre]
        if c.get('texto'):
            return str(self.dato(nombre))
        v = self.valor(nombre)
        if 'palabras' in c:
            for numero, palabra in c['palabras']:
                if math.isclose(v, numero, rel_tol=1e-6):
                    return palabra
            raise ValueError('no hay palabra para %r' % v)
        return '{:,.{d}f}'.format(v / c['divisor'], d=c['decimales'])


def revisar(raiz, escribir):
    fuentes, fallos, usadas, total = Fuentes(raiz), [], set(), 0
    for ruta in TEXTOS:
        with open(os.path.join(raiz, ruta), encoding='utf-8') as f:
            original = f.read()

        def llena(m):
            nombre, escrito = m.group(1), m.group(2)
            if nombre not in CIFRAS:
                fallos.append('%s: la marca «%s» no está en CIFRAS' % (ruta, nombre))
                return m.group(0)
            try:
                bueno = fuentes.texto(nombre)
            except (KeyError, IndexError, ValueError, TypeError, OSError) as e:
                fallos.append('%s: «%s» no se pudo leer de %s (%s)' % (ruta, nombre, CIFRAS[nombre]['archivo'], e))
                return m.group(0)
            if 'palabras' in CIFRAS[nombre] and escrito[:1].isupper():      # al inicio de una frase o de una celda
                bueno = bueno[:1].upper() + bueno[1:]
            usadas.add(nombre)
            if escrito != bueno and not escribir:
                fallos.append('%s: «%s» dice %s y el archivo de Stata da %s' % (ruta, nombre, escrito, bueno))
            return '<!--c:%s-->%s<!--/c-->' % (nombre, bueno)

        nuevo = MARCA.sub(llena, original)
        total += len(MARCA.findall(original))
        if len(SUELTA.findall(MARCA.sub('', original))):
            fallos.append('%s: hay una marca de cifra mal formada o sin cerrar' % ruta)
        if escribir and nuevo != original:
            with open(os.path.join(raiz, ruta), 'w', encoding='utf-8') as f:
                f.write(nuevo)
        sueltos = fuera_de_marcas(original)
        for n, numero in sueltos:
            fallos.append('%s: línea %d: «%s» es un número fuera de marcas (no es año, código, sección ni versión)' % (ruta, n, numero))
        print('%s: %d marcas; %d números fuera de marcas' % (ruta, len(MARCA.findall(original)), len(sueltos)))
    for nombre in sorted(set(CIFRAS) - usadas):
        fallos.append('«%s» está en CIFRAS y ningún texto la usa' % nombre)
    return fallos, total


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--check', action='store_true')
    ap.add_argument('--raiz', default=os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')))
    a = ap.parse_args()
    fallos, total = revisar(a.raiz, escribir=not a.check)
    for f in fallos:
        print('FALLO  ' + f)
    print('cifras-metodo.py%s: %d marcas, %d nombres en CIFRAS, %d fallo(s)' % (' --check' if a.check else '', total, len(CIFRAS), len(fallos)))
    return 1 if fallos else 0


if __name__ == '__main__':
    sys.exit(main())
