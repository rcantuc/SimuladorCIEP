# Manual del Simulador Fiscal CIEP en Stata

Cómo instalarlo, consultar datos fiscales y económicos de México y correr una simulación completa. Necesitas Stata y saber lo básico. No necesitas Git.

¿No tienes Stata? Usa el sitio: [simuladorfiscal.ciep.mx](https://simuladorfiscal.ciep.mx).

| Quiero… | Ve a |
|---|---|
| Consultar población, PIB, ingresos, gasto o deuda | [2. Instala solo los comandos](#2-instala-solo-los-comandos) |
| Correr la simulación completa | [3. Baja el Simulador completo](#3-baja-el-simulador-completo) |
| Ver qué hace cada comando | [4. Los comandos](#4-los-comandos) |
| Decir con qué versión hice un cálculo | [6. Qué versión usaste](#6-qué-versión-usaste) |
| Resolver un error | [8. Si algo falla](#8-si-algo-falla) |

## 1. Qué hace

Es un conjunto de comandos de Stata que descargan, limpian y proyectan información oficial. Con uno solo tienes la serie lista para trabajar, sin bajar archivos del INEGI o de la Secretaría de Hacienda uno por uno.

También calcula el sistema fiscal completo: quién paga impuestos, quién recibe gasto público y cómo cambia eso con la edad. Cómo lo hace está en la [documentación](../02_documentacion/README.md).

## 2. Instala solo los comandos

Es lo más rápido si solo quieres datos.

1. Elige una carpeta de trabajo. Ahí se guardan los datos, que pueden ocupar varios GB.

   ```stata
   cd "C:\Proyectos\Simulador"
   ```

2. Instala el comando que necesites. Este ejemplo instala `LIF`:

   ```stata
   net from https://ciep.mx/simuladorfiscal/
   net install LIF
   ```

3. Pruébalo:

   ```stata
   LIF, anio(2026)
   ```

Se instalan así `Poblacion`, `PIBDeflactor`, `SCN`, `LIF`, `PEF`, `SHRFSP`, `DatosAbiertos` y `AccesoBIE`.

**La primera vez tarda,** porque descarga los datos y comprueba que llegaron completos. Las siguientes son mucho más rápidas.

### Si usas Windows: dile a Stata dónde está Python

Varios comandos usan Python por dentro. En Mac, Stata casi siempre lo encuentra solo. En Windows se configura una vez:

1. Pregunta qué versiones encuentra:

   ```stata
   python search
   ```

   Si no aparece ninguna, instala Python desde [python.org](https://www.python.org/downloads/) y marca «Add python.exe to PATH». No uses la versión de Microsoft Store: a Stata le cuesta encontrarla.

2. Elige una, con la ruta que te dio el paso 1:

   ```stata
   python set exec "C:\Users\tu-usuario\AppData\Local\Programs\Python\Python312\python.exe", permanently
   ```

3. En el Símbolo del sistema de Windows, instala dos librerías **con esa misma ruta**:

   ```
   C:\Users\tu-usuario\AppData\Local\Programs\Python\Python312\python.exe -m pip install requests beautifulsoup4
   ```

   Si escribes solo `pip install`, pueden quedar en otro Python y Stata no las verá.

4. Reinicia Stata.

## 3. Baja el Simulador completo

Es lo que necesitas para correr la simulación de principio a fin.

1. En la [página del proyecto](https://github.com/rcantuc/SimuladorCIEP), elige **Code → Download ZIP** y descomprímelo. No muevas la carpeta después.
2. Abre `SIM.do` y busca la línea que empieza con `global SIMROOT`. Trae la ruta de otra computadora: cámbiala por la de tu carpeta.
3. Córrelo:

   ```stata
   do "SIM.do"
   ```

La primera vez descarga cerca de 1.6 GB y tarda alrededor de una hora. Termina cuando aparece `TOUCH-DOWN`.

### Dónde queda todo

| Carpeta | Qué tiene | ¿La puedo borrar? |
|---|---|---|
| `users/tu-usuario/` | Tus resultados y gráficas | Solo si ya no los necesitas |
| `raw/` | Los datos descargados | Sí; se vuelven a bajar |
| `master/` | Las bases ya procesadas | Sí; se vuelven a construir |
| Las que empiezan con número | El programa | No |

## 4. Los comandos

Cada comando trae su ayuda, con todas las opciones y ejemplos para copiar: `help LIF`.

| Comando | Qué te da | Fuente |
|---|---|---|
| `Poblacion` | Población por edad, sexo y entidad, de 1970 a 2070 | CONAPO |
| `PIBDeflactor` | PIB, precios e inflación, con proyecciones | INEGI |
| `SCN` | Cuentas nacionales: de qué se compone el PIB | INEGI |
| `LIF` | Ingresos públicos federales desde 1993 | Hacienda |
| `PEF` | Gasto público federal desde 2013 | Hacienda |
| `SHRFSP` | Deuda pública, en su medida más amplia | Hacienda |
| `DatosAbiertos` | Más de 500 series de finanzas públicas | Hacienda |
| `AccesoBIE` | Más de 200,000 series económicas | INEGI |
| `GastoPC` ^1 | Gasto público por persona | Hacienda e INEGI |
| `TasasEfectivas` ^1 | Cuánto se recauda de cada impuesto frente a lo que grava | INEGI y Hacienda |

^1 En construcción: funciona, pero sus opciones pueden cambiar. Solo viene en el Simulador completo.

### 4.1 `Poblacion`

Pirámides de población y transición demográfica, para el país o una entidad.

```stata
Poblacion, anioinicial(2026) aniofinal(2050)
Poblacion if entidad == "Jalisco", anioinicial(2026) aniofinal(2050)
```

### 4.2 `PIBDeflactor`

El PIB y el deflactor, que convierte pesos de distintos años en pesos comparables. Los demás comandos lo usan. Aquí puedes cambiar los supuestos de crecimiento.

```stata
PIBDeflactor, aniovp(2026) aniomax(2031)
```

### 4.3 `SCN`

Cuánto del ingreso del país va al trabajo, cuánto al capital y cuánto al desgaste de lo que ya se tiene.

```stata
SCN, anio(2026)
```

### 4.4 `LIF`

Ingresos federales: ISR, IVA, IEPS, petroleros y demás. Compara años y calcula elasticidades.

```stata
LIF, anio(2026)
LIF, anio(2026) desde(2016) by(divLIF)
```

### 4.5 `PEF`

Gasto federal. Para cada año usa la mejor fuente disponible: lo ejercido, lo aprobado o el proyecto. Agrupa por función, ramo o capítulo.

```stata
PEF, anio(2026)
PEF, anio(2026) by(ramo) minimum(0.5)
```

### 4.6 `SHRFSP`

El Saldo Histórico de los Requerimientos Financieros del Sector Público: cómo evoluciona la deuda, de qué se compone y cuánto cuesta.

```stata
SHRFSP, anio(2026) ultanio(2010)
```

### 4.7 `DatosAbiertos`

Cualquier serie de las Estadísticas Oportunas de Finanzas Públicas, por su clave. `XAB` son los ingresos totales. La ayuda explica cómo encontrar otras.

```stata
DatosAbiertos XAB
DatosAbiertos XAA, desde(2015)
```

### 4.8 `AccesoBIE`

Cualquier serie del Banco de Información Económica del INEGI, por su clave. No tienes que configurar nada; si quieres usar tu propio token, [aquí está cómo](../02_documentacion/2_como-usarlo/tokens.md).

```stata
AccesoBIE 734407, nombres(PIBNominal)
```

### 4.9 `GastoPC`

Cuánto gasta el gobierno por persona en cada función: por alumno, por paciente, por pensionado.

```stata
GastoPC educacion salud
```

### 4.10 `TasasEfectivas`

Lo que se recauda de cada impuesto, entre la base económica que grava. No es la tasa que fija la ley.

```stata
TasasEfectivas, anio(2026)
```

## 5. Cambia los supuestos

Tus opciones para una corrida completa están al inicio de `SIM.do`: el año, las secciones que quieres correr, si genera gráficas. Cada una trae un comentario que la explica.

Si vas a modificar un comando, hazlo en una copia. Así puedes comparar tus resultados con los del original.

## 6. Qué versión usaste

**Anótala junto a cualquier cifra que publiques.** Las fuentes oficiales se revisan y el método mejora; el mismo comando puede dar otro número meses después.

Al abrir Stata dentro de la carpeta del Simulador completo, el mensaje de bienvenida dice la versión. Para ver qué cambió en ella:

```stata
sim_changelog
```

Cómo citarla está en la [página principal](../README.md).

## 7. Repite un cálculo de una versión anterior

Baja esa versión, no trates de reconstruirla a mano. Cambiar años o parámetros «como estaban» produce un número parecido, pero no el mismo.

1. Entra a [las versiones publicadas](https://github.com/rcantuc/SimuladorCIEP/releases) y descarga el código de la que necesitas.
2. Sigue los pasos de la [sección 3](#3-baja-el-simulador-completo). El Simulador baja los datos de esa versión y comprueba que sean los mismos.

**Lo que puede variar:** algunas series se consultan en vivo al INEGI y a Hacienda. Si las revisaron, habrá diferencias.

## 8. Si algo falla

| Qué ves | Qué hacer |
|---|---|
| `command LIF is unrecognized` | Stata no encuentra el Simulador. Repite la instalación o revisa la ruta de `global SIMROOT` |
| Muchos errores `Unknown #command`, o `r(7100)` | Falta decirle a Stata dónde está Python: [sección 2](#si-usas-windows-dile-a-stata-dónde-está-python) |
| Se detuvo al descargar un archivo | Revisa tu conexión y vuelve a correr el comando. No bajes el archivo a mano |
| `AccesoBIE` avisa que usó el respaldo | No es un error: la vía principal del INEGI no respondió y bajó la misma serie por otra |
| `AccesoBIE` dice que no pudo obtener la serie | Revisa tu conexión y la clave |
| Las variables se llaman `Indicador 734407` | El token que configuraste no es válido: [cómo comprobarlo](../02_documentacion/2_como-usarlo/tokens.md) |
| Números que no cuadran, años que faltan | Puede haber cambiado la fuente oficial. Avísanos |

**Para avisarnos,** escribe a <ricardocantu@ciep.mx> con cuatro datos: el comando exacto, el error completo, la versión y qué esperabas que pasara.
