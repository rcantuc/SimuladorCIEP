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
                                                            si nombra algo que no existe o si está mal formada
    --raiz <dir>    otra raíz (la usa la prueba para su control negativo)

Primera rebanada: las 14 cifras del capítulo de hogares que Stata YA exporta (fixtures del ritual). Las demás entran
cuando el motor las registre con `escalar` y las escriba `scalarjson` en metodo-hogares.json: se agregan a CIFRAS y se
marcan en el texto; este guion y su prueba no cambian. Lo que hay fuera de marcas todavía no se vigila: el guion solo
informa cuántas cifras del texto siguen sin marca.
"""
import argparse
import json
import os
import re
import sys

FIX = '05_scripts/pruebas/fixtures/'
G = FIX + 'nta-grupoedad.json'
PN = FIX + 'nta-panel-grupoedad-sexo.json'
O = FIX + 'output-default.txt'

# Textos que llevan marcas.
TEXTOS = ['02_governance/1_metodologia/1_hogares.md']

# Nombre → fuente. `ruta`: llaves separadas por punto; «grupos[Total]» es la fila de `grupos` cuyo `grupo` es «Total»;
# en output.txt, «CUADRATURA[1]» es el primer valor de esa lista. `divisor` y `decimales` son el formato del texto:
# el número completo vive en el archivo de Stata; el texto no decide redondeos.
MMDP = dict(divisor=1e9, decimales=3)          # miles de millones de pesos, tres decimales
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
}

MARCA = re.compile(r'<!--c:([A-Za-z][A-Za-z0-9]*)-->(.*?)<!--/c-->')
SUELTA = re.compile(r'<!--/?c[:\-]')


class Fuentes:
    def __init__(self, raiz):
        self.raiz, self.cache = raiz, {}

    def abrir(self, archivo):
        if archivo not in self.cache:
            with open(os.path.join(self.raiz, archivo), encoding='utf-8') as f:
                self.cache[archivo] = f.read() if archivo.endswith('.txt') else json.load(f)
        return self.cache[archivo]

    def valor(self, nombre):
        c = CIFRAS[nombre]
        dato = self.abrir(c['archivo'])
        if c['archivo'].endswith('.txt'):
            m = re.fullmatch(r'(\w+)\[(\d+)\]', c['ruta'])
            fila = re.search(r'^%s:\[(.*)\]\s*$' % m.group(1), dato, re.M)
            if not fila:
                raise KeyError('%s no está en %s' % (m.group(1), c['archivo']))
            return float(fila.group(1).split(',')[int(m.group(2)) - 1])
        for paso in c['ruta'].split('.'):
            m = re.fullmatch(r'(\w+)\[(\w+)\]', paso)
            if m:
                filas = [x for x in dato[m.group(1)] if x.get('grupo') == m.group(2)]
                if len(filas) != 1:
                    raise KeyError('%s: %d filas «%s» en %s' % (nombre, len(filas), m.group(2), c['archivo']))
                dato = filas[0]
            else:
                dato = dato[paso]
        return float(dato)

    def texto(self, nombre):
        c = CIFRAS[nombre]
        return '{:,.{d}f}'.format(self.valor(nombre) / c['divisor'], d=c['decimales'])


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
            except (KeyError, IndexError, ValueError, OSError) as e:
                fallos.append('%s: «%s» no se pudo leer de %s (%s)' % (ruta, nombre, CIFRAS[nombre]['archivo'], e))
                return m.group(0)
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
        sin_marca = len(re.findall(r'(?<![\w.,§^#-])\d[\d,]*\.\d+', MARCA.sub('', original)))
        print('%s: %d marcas; %d cifras con decimales siguen sin marca (informativo)' % (ruta, len(MARCA.findall(original)), sin_marca))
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
