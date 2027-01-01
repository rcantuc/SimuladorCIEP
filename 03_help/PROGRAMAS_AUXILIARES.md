# Simulador Fiscal CIEP: Programas Auxiliares

Versión: 19 de febrero de 2025

<hr style="border: none; height: 2px; background-color: #ff7020;">

## Descripción General

Este manual documenta los programas auxiliares del Simulador CIEP que complementan las funcionalidades principales pero no cuentan con manual individual. Estos programas proporcionan herramientas especializadas para cálculos, análisis y presentación de resultados.

---

## 1. CICLO.ado

**Descripción:** Programa auxiliar para generar ciclos y bucles automáticos.

**Sintaxis:** `CICLO`

**Función:** Herramienta de soporte para automatización de procesos repetitivos en el simulador.

---

## 2. CuentasGeneracionales.ado

**Descripción:** Calcula cuentas generacionales y análisis intergeneracional.

**Sintaxis:** `CuentasGeneracionales [, opciones]`

**Variables generadas:**
- Transferencias netas por generación
- Carga fiscal por cohorte de edad
- Sostenibilidad fiscal intergeneracional

**Output:** Análisis de equidad intergeneracional del sistema fiscal.

---

## 3. Distribucion.ado

**Descripción:** Imputación macro-micro proporcional a un relativo: reparte un agregado macro (LIF, PEF, SCN) entre las
personas de la base en proporción a una variable, de modo que la suma ponderada reproduce el agregado al peso. Es el único
mecanismo de imputación del motor (Households.do, PerfilesSim.do, ISR_Mod.do, NTA.do, GastoPC, TasasEfectivas*).

**Sintaxis:** `Distribucion newvar [if], relativo(varname) macro(real)`

**Función:** `newvar = relativo × macro / Σ_[fw=factor] relativo` (Σ newvar = macro). Es per cápita solo cuando el relativo
es `pob`; con `relativo(factor)` reparte en proporción al factor de expansión; con `relativo(gas_pc_X)` hereda el reparto
intra-hogar de `perfilpc.ado`. Requiere `factor` en memoria. **No** calcula coeficientes de desigualdad: la descripción
anterior de esta ayuda (Gini/Theil por percentiles) correspondía a un programa que nunca existió; el Gini vive en `Gini.ado`
(corregido en v8.14).

---

## 4. GastoPC.ado

**Descripción:** Calcula gasto público per cápita por diferentes categorías.

**Sintaxis:** `GastoPC [, anio(int) categoria(string)]`

**Variables calculadas:**
- Gasto per cápita por función de gobierno
- Gasto por nivel educativo
- Gasto en salud per cápita
- Inversión pública per cápita

**Dependencias:** 
- PEF.ado (clasificación funcional del gasto)
- Poblacion.ado (datos demográficos)

---

## 5. Gini.ado

**Descripción:** Calcula el coeficiente de Gini para variables de distribución.

**Sintaxis:** `Gini varname [if] [in] [aw=weight]`

**Output:** 
- Coeficiente de Gini (0-1)
- Índice de concentración
- Curva de Lorenz (opcional)

---

## 6. INCI.ado

**Descripción:** Calcula índices de incidencia fiscal.

**Sintaxis:** `INCI [, impuesto(string) beneficio(string)]`

**Indicadores generados:**
- Incidencia de impuestos por decil
- Progresividad del sistema fiscal
- Índices de Kakwani y Reynolds-Smolensky

---

## 7. PC.ado

**Descripción:** Convierte variables a términos per cápita.

**Sintaxis:** `PC varname [, poblacion(varname)]`

**Función:** Normaliza variables fiscales y económicas por población.

**Variables generadas:** `[varname]_pc` 

---

## 8. PERF.ado

**Descripción:** Genera perfiles etarios de variables fiscales.

**Sintaxis:** `PERF varname [, edad(varname)]`

**Output:** Perfiles por edad de ingresos, gastos e impuestos.

---

## 9. Perfiles.ado

**Descripción:** Programa extenso para generar perfiles demográficos y económicos detallados.

**Sintaxis:** `Perfiles [, anio(int) tipo(string) grafico]`

**Funcionalidades:**
- Perfiles etarios de consumo e ingreso
- Transferencias intergeneracionales
- Cuentas nacionales de transferencias (NTA)
- Déficit de ciclo de vida

**Variables generadas:**
- `perfil_consumo`: Consumo promedio por edad
- `perfil_ingreso`: Ingreso laboral promedio por edad  
- `transferencias_privadas`: Transferencias familiares
- `transferencias_publicas`: Transferencias gubernamentales

**Dependencias:**
- Households.do
- SCN.ado
- Poblacion.ado

---

## 10. REC.ado

**Descripción:** Calcula recaudación potencial y efectiva.

**Sintaxis:** `REC [, impuesto(string) tasa(real)]`

**Cálculos:**
- Bases gravables
- Recaudación teórica vs real
- Eficiencia recaudatoria
- Elasticidades tributarias

---

## 11. SankeySumLoop.ado

**Descripción:** Genera diagramas de Sankey para flujos fiscales usando bucles.

**Sintaxis:** `SankeySumLoop [, tipo(string)]`

**Output:** Archivos para visualización de flujos de ingresos y gastos públicos.

---

## 12. SankeySumSim.ado

**Descripción:** Versión de simulación para diagramas de Sankey.

**Sintaxis:** `SankeySumSim [, escenario(string)]`

**Función:** Compara flujos fiscales entre escenarios base y simulados.

---

## 13. Simulador.ado

**Descripción:** Para una variable per cápita de la base de individuos
(ingresos, impuestos, gasto por categoría), produce y guarda el total y per
cápita (PC), el perfil por edad y sexo (PERF), la incidencia por decil de
hogares (INCI), el ciclo de vida sexo×edad×decil (CICLO) y la proyección
demográfica con las poblaciones de CONAPO (REC); imprime los resultados,
registra escalares (`escalar`) y, sin `nographs`, dibuja perfiles, pirámide
por deciles y proyección. Con `bootstrap(#)` repite todo B veces con pesos
remuestreados y reporta errores estándar e intervalos. Desde v2.0 (octubre
2026) las réplicas corren en Mata.

**Sintaxis:**
```
Simulador varname [if] [fw=factor], [bootstrap(1) cluster(upm|hogar|persona) seed(1111)
    aniope(#) aniovp(#) title(string) reboot nographs nooutput legacy ...]
```

**Archivos (en `users/$id/bootstraps/<B>/`, una fila por réplica):**
`<var>PC`, `<var>PERF`, `<var>INCI`, `<var>CICLO`, `<var>REC`
(los leen `Perfiles.ado`, `FiscalGap.ado` y `CuentasGeneracionales.ado`) y
`<var>PT` (estimadores puntuales de la muestra completa, nuevo en v2.0).

**Bootstrap (v2.0):**
- *Unidad de remuestreo* (`cluster()`): default `upm`, UPM dentro de estrato
  de diseño (`upm`, `est_dis`; si la base no los trae se toman de
  `raw/ENIGH/<anio>/concentrado.dta`); dentro de cada estrato se sortean con
  reemplazo tantas UPM como tiene y el peso de cada persona se multiplica por
  las veces que salió la suya. `hogar` y `persona` (lo que hacía v1.x con
  `bsample _N`) están disponibles; remuestrear personas ignora que las de un
  hogar van juntas y subestima la varianza.
- *Inferencia*: el estimador puntual es el de la **muestra completa** (réplica
  0, pesos originales); el EE es la desviación estándar de las B réplicas; el
  IC 95% se imprime como ±1.96·EE relativo y percentil 2.5/97.5. Hasta v1.x el
  puntual era la media de las réplicas y el "IC" salía de `ci means` sobre
  ellas, que es el intervalo de la *media* de las réplicas (ancho ∝ sd/√B): se
  encogía con B y tendía a cero —subestimaba el intervalo por un factor √B.
- *Costo*: cada réplica son sumas ponderadas por grupo (`panelsum` sobre
  índices precalculados; los deciles de `xtile` se reproducen en Mata sin
  reordenar por réplica). Base de 217 variables × 308 mil personas: B=1 en
  3.0 s (5.6 s en v1.x); **B=100 en ~24 s** (v1.x: ~3.7 s por réplica, ~6 min).
  El motor no depende del ancho de la base: v1.x hacía `preserve`/`collapse`
  de la base completa cuatro veces por réplica.
- *Devuelve*: `r(monto)`, `r(monto_se)`, `r(montopc)`, `r(montopc_se)`.

**Compatibilidad:** con `bootstrap(1)` no hay remuestreo y los cinco archivos
coinciden con los de v1.x a precisión de máquina (diferencias relativas
≤ 4e-14, mismas filas, mismos missing); `legacy` corre el bloque v1.x
completo. Verificación: el test dorado de v8.4.x (`05_scripts/test-simulador-dorado.do`,
retirado en 8.18a-2; resultado en el CHANGELOG; `git log --all -- 05_scripts/test-simulador-dorado.do`).

**Pendientes conocidos:** `Perfiles.ado` y `CuentasGeneracionales.ado`
siguen usando `ci means` sobre las réplicas (mismo defecto √B); `ProyGraph`
promedia las réplicas por año para la proyección puntual.

---

## 14. TasasEfectivas.ado

**Descripción:** Calcula tasas impositivas efectivas por decil y sector.

**Sintaxis:** `TasasEfectivas [, impuesto(string) base(string)]`

**Tasas calculadas:**
- Tasa efectiva de ISR por decil
- Tasa efectiva de IVA por decil
- Tasa efectiva total
- Tasas marginales efectivas

**Output:** 
- Tablas de tasas por grupo socioeconómico
- Gráficos de progresividad
- Comparaciones temporales

---

## 15. scalarlatex.ado

**Descripción:** Exporta a LaTeX los scalars registrados vía `escalar` (ver §16).

**Sintaxis:** `scalarlatex [, log(string) alt(string)]`

**Función:**
- Recorre TODOS los scalars vivos en memoria (contrato global-acumulado: el
  libro consume scalars de un módulo desde el .tex de otro)
- A los registrados en `$scalarlatex_reg` (vía `escalar`) les aplica el formato
  canónico de su tipo; los NO registrados se exportan tal cual (as-is)
- El valor exportado es el scalar real, no su impresión en pantalla
- Cada `pctpib` sale dos veces: `\<Nombre><sufijo>` con tres decimales, para las
  tablas, y `\<Nombre><sufijo>UnD` con uno, para el texto (`\SHRFSPPIBgap` →
  `\SHRFSPPIBgapUnD`)

**Opciones:**
- `log(nombre)`: Nombre del archivo .tex de salida (`statalatex_<nombre>.tex`)
- `alt(sufijo)`: Sufijo de los comandos LaTeX generados (`\d<Nombre><sufijo>`)

**Output:** `$export/statalatex_<log>.tex` con `\def`s para documentos internos CIEP.

**Nota:** solo-repo (opción `textbook`). No viaja al endpoint público; los
productores publicados lo invocan tras `capture which scalarlatex`.

---

## 16. escalar.ado

**Descripción:** Registra un scalar con clase semántica para exportación textbook.
Reemplaza al patrón fósil `noisily di %fmt = scalar(...)` + relectura de log.

**Sintaxis:** `escalar <tipo> <nombre> = <expresión>`

**Tipos y formato canónico al exportar:**
- `pctpib` — % del PIB, `%7.3fc`
- `pct` — % de un total / tasas, `%7.1fc`
- `mxn` — pesos (se exporta entre 1e6, en millones), `%12.1fc`
- `mxnpc` — pesos per cápita, `%10.0fc`
- `personas` — conteos de población, `%15.0fc`
- `anio` — años calendario, `%4.0f`
- `custom(%fmt)` — excepción documentada; comentar el porqué en el call site

**Función:**
- Define `scalar <nombre> = <exp>` con precisión completa (los cómputos aguas
  abajo lo usan directo; el formato se aplica UNA vez, al escribir el .tex)
- Registra `nombre:tipo` en `$scalarlatex_reg`, una vez por nombre (si se re-registra, vale el último tipo)
- En `scalarlatex`, los dígitos del nombre se convierten a letras (0→A ... 9→J)
  para que el `\def` LaTeX sea válido (antes esas macros quedaban rotas en silencio)

**Reglas para colaboradores:**
- **CONTRATO (governance, v8.0.13): todo lo que alimenta el libro pasa por
  `escalar`.** No es una regla de homogeneidad de estilo: es el contrato que
  garantiza que cada valor del libro tiene precisión completa y tipo semántico
  declarado. Corolario operativo: los sin-registrar de cada corrida se
  comparan AUTOMÁTICAMENTE contra el **baseline auditado**
  `05_scripts/pruebas/fixtures/scalarlatex-baseline.txt` (228 en v8.0.13: 211 scalars de
  trabajo que el libro no referencia + 17 consumidos as-is numéricos, ver
  CHANGELOG v8.0.13). Dentro del baseline → línea informativa (sin dump);
  nombres NUEVOS → aviso en rojo con esos nombres: drift real (typo
  `scalar`/`escalar` o scalar nuevo sin migrar), no ruido tolerable. Cómo
  actualizar el baseline cuando cambie legítimamente: procedimiento en el
  header del propio archivo (regenerar desde la corrida textbook, auditar
  los nuevos contra el libro, commitear con justificación en CHANGELOG).
  Meta de ciclo futuro: migrar los 17 y bajar a solo scalars de trabajo.
- Todo scalar nuevo destinado a textbook DEBE declararse con `escalar`, nunca
  con `noisily di` + formato manual
- Preferir nombres sin dígitos; si los hay, documentar la conversión A–J en el
  texto LaTeX que los consuma

---

## 17. perfilpc.ado

**Descripción:** Reparte el gasto de cada hogar entre sus integrantes según
un perfil edad-sexo que se estima por punto fijo (iteración de proporciones),
en Mata. Sustituye al bloque "Iteraciones" de `01_modulos/Expenditure.do`
(220 `tabstat` + 440 `replace` por iteración, ~7 min por variable) y, desde
octubre de 2026, cambia el método: precisión relativa y paro por tolerancia
en lugar de centavos y 25 iteraciones fijas.

**Sintaxis:**
```
perfilpc varname, hogar(varname) integrantes(varname) factor(varname) hhid(varname)
    [edad(varname) sexo(varname) sig(6) tol(1e-6) maxiter(1000) legacy iter(25)
     equiv(name) grafica(name) title(string) nographs]
```

**Método (nota metodológica completa en el encabezado del `.ado`):**
1. Punto de partida: reparto igualitario, `x_i = G_h / n_h`.
2. En cada iteración: (a) media ponderada `μ_c` de `x` por celda (edad 0–109 ×
   sexo); (b) `m_c` = `μ_c` redondeada a **6 cifras significativas**, con piso
   `1e-6·máx m` (lo que a 6 cifras es cero, pero evita dividir entre cero);
   (c) cada integrante recibe `m` de su celda y el gasto del hogar `G_h` se
   reparte entre sus integrantes en proporción (`equivalencias`).
3. **Paro:** cuando la fracción del gasto total que cambió de celda edad-sexo
   en la iteración, `Σ_c |Δ(Σ_{i∈c} w_i x_i)| / Σ w x`, baja de `tol` (1e-6),
   o al llegar a `maxiter`. El criterio es adimensional: gasto en pesos y
   cantidades en unidades convergen al mismo nivel de precisión. Cada
   variable itera lo que necesita (105–574 en ENIGH 2024, media 255; ~0.02 s
   por iteración).
4. Cada iteración conserva exactamente el gasto de cada hogar; solo cambia
   cómo se reparte dentro de él.

**Por qué se cambió.** El bloque original redondeaba a centavos y hacía 25
iteraciones fijas. En gasto el redondeo era ruido de 1e-6; en cantidades per
cápita (0.01–1 unidad por celda) la rejilla de .01 era gruesa y el proceso se
detenía de golpe al repetirse la rejilla (Δ = 0 exacto, p. ej. en la
iteración 19), con error de hasta ±0.005 por celda. Y las 25 iteraciones no
eran convergencia: en Alimentos 2024 el gasto per cápita de 0–4 años seguía
bajando (12,988 inicial → 3,732 en la 25 → 2,700 convergido; 30–64: 18,352 →
23,423 → 23,728). **El resultado dependía de T.** Ver la discusión de
implicaciones (reparto a los niños) en el encabezado del `.ado`.

**Modo `legacy`:** reproduce el bloque original byte a byte (iter(25),
centavos, artefacto de la primera celda); diferencias ≤ 3e-11 en ENIGH 2024.
Sirve para el test dorado y para reproducir versiones v8.4.x.

**Devuelve:** `r(iter)`, `r(converged)`, `r(tol)`, `r(relL1)` (criterio en la
última iteración), `r(relcel)` (cambio relativo máximo en una celda,
informativo), `r(maxdif)`, `r(meandif)`; `r(perfil)` (media per cápita y gasto
total ponderado por celda edad-sexo en la iteración 0, la final y hasta 24
intermedias espaciadas), `r(conv)` (por iteración: `maxdif meandif relcel
relL1 xbar`).

**Gráficas (`grafica(name)`), tres en memoria y en `users/$id/graphs/` (o
`$export`), las dos primeras en formato de pirámide demográfica —edad 0–109
en el eje vertical, hombres a la izquierda, mujeres a la derecha— con el
perfil inicial en negro punteado, hasta 24 iteraciones intermedias en gris de
claro a oscuro y el final en color:
- `<name>_pc` — gasto **per cápita** anual por edad y sexo.
- `<name>_tot` — **distribución del gasto total** de la encuesta por edad y
  sexo (% del total; barras = final), el mismo contraste que la pirámide de
  `Simulador.ado`.
- `<name>_conv` — convergencia en términos relativos (escala log): el criterio
  con su línea de tolerancia, el cambio relativo máximo en una celda, y
  |Δx| máximo y medio relativos a la media de x; la nota dice en cuántas
  iteraciones convergió.
Además, `Expenditure.do` produce por grupo de categorías la gráfica
`conv_<categ>_<anio>`: iteraciones que necesitó cada variable (rojo = llegó a
`maxiter` sin converger).
Las gráficas **se quedan en memoria con nombre** para revisarlas una por una:
son parte del proceso pedagógico, no un subproducto. Stata admite 2,000
sersets en memoria y un serset es una *muestra* distinta (un plot con su
propio `if`), no un plot; por eso cada serie va en su propia variable sobre la
misma muestra y los plots no llevan `if`: 1 serset por gráfica (5 en la de
barras), ~250 por ENIGH.

**Verificación (única, v8.4.x; el script se retiró en 8.18a-2 y su resultado
está en el CHANGELOG):** `05_scripts/test-perfilpc-dorado.do` corría el bloque
original verbatim, lo compara con `perfilpc, legacy` (debe coincidir a
precisión de máquina) y reporta cuánto difiere el método vigente (magnitud del
cambio metodológico). Tarda horas: es el bloque viejo.

---

## 18. _tabla_anclas.ado

**Descripción:** Imprime en el log un cuadro de anclas al estándar de la firma CUAD-1-2 §D (v2,
8.16b): una fila por ancla con código SCN 2008 / serie BIE / `divSIM`, sector, rótulo = nombre
de la cuenta tal como lo escribe INEGI **sin paréntesis** (o `rotulo()` cuando la fila no es una
cuenta del catálogo), fuente «cuadro · fila», valor con separador de miles y, con `motor`, Σ motor
antes del ancla, factor y cobertura ENIGH; opcionalmente Gini y % del PIB (`pib()`). Todo comentario
o parámetro va a una nota al pie (`^n` pegado al rótulo, `Nota n:` debajo; la 1 es el sello y su
razón); los gates (`gate`) se imprimen debajo, una línea cada uno, alineados, y el resultado queda
en los globals `TA_GATES_OK` (1/0) y `TA_N_ROJO`. Las columnas se alinean por caracteres (los acentos
no desalinean). La usan `Households.do` (anclas S.14, factores Altimir, ISR por rango del ITAN, ISR
vs LIF, Paso 4 y gates), `NTA.do`, `Expenditure.do`, `TasasEfectivas.ado` y `SCN.ado`. Solo escribe
en el log: no define escalares ni toca los datos.

**Sintaxis:**
```
_tabla_anclas clear
_tabla_anclas add, codigo(str) valor(exp) [sector(str) fuente(str) variable(str) motor(exp) factor(exp) cobertura(exp) gini(exp) rotulo(str) nota(str) sep]
_tabla_anclas gate, texto(str) a(exp) b(exp) [tol(real 1e-9)]
_tabla_anclas print, titulo(str) [sello(str) razon(str) motor unidad(str) pib(exp) nota(str)]
```
`sep` dibuja una regla antes de la fila (subtotales).

**Catálogo:** `05_scripts/scn-cuentas.csv` (separador «;»: `codigo;nombre_inegi;nombre_sna2008;sectores;fuente;nota`).
Un código vive una sola vez; `/metodo` (8.18b) lo reutiliza. Si el catálogo no está (instalación vía
`net install`), la columna «Cuenta» queda vacía y se avisa. Invocar `print` con `noisily` desde un
do-file corrido con `quietly`.

## 19. AccesoITAN.ado

**Descripción:** ISR por rango de ingreso anual declarado × tipo de contribuyente desde los
Informes Trimestrales de la SHCP (anexo `itanfp02_<AAAA><TT>.xlsx`, hoja «I.II RecGobFed a) ISR»,
2019-1T en adelante). Misma política que `SCNCongelado`: lee solo el asset `raw/ITAN/itan-congelado.zip`
(`ensure_asset`), verifica el sha256 de cada archivo contra `05_scripts/itan-catalogo.json`
(sello verde/amarillo/rojo) y el texto de cada rótulo antes de leer, y produce
`master/itan-isr-rangos.dta` (`anio trimestre periodo rango tipo mdp contribuyentes`; acumulado
enero–trimestre, millones de pesos) con `import excel`.

**Sintaxis:** `AccesoITAN [, validar nographs]`. `validar` compara los totales por tipo con la
captura manual `ISRInformesTrimestrales.xlsx` y devuelve `r(maxdelta)`. El catálogo lo regenera
`05_scripts/datos/itan-catalogo.py`; el refresco es `refrescar-scn.sh --itan [--congelar]`
(runbook-actualizar-assets §2e). Desde v8.16.0 el motor lo lee: `Households.do` §11.2 ancla la
obligación de ISR de personas físicas por rango (`obligacion_isrpf_ancla = itan_rangos`) y
`DatosAbiertos.ado` §4.1 toma de aquí los totales por tipo de contribuyente desde 2019-1 (la captura
manual queda para 2012–2018 con sello amarillo). Hasta 8.16a el motor seguía leyendo la captura manual
(`DatosAbiertos.ado` §4.1); el plan de retiro está en CUAD-1 §8 ter.

## 20. IVACategorias.ado

**Descripción:** Calcula el IVA de cada categoría de gasto con la matriz `IVAT`. Cada categoría busca
su renglón por nombre, nunca por posición: el orden de `IVAT` es el contrato del formulario del sitio
y de `output.txt`, y no es el orden alfabético en que Stata recorre las categorías. Una categoría sin
renglón declarado detiene el módulo. Los juegos con apuestas y sorteos no tienen renglón en `IVAT`: la
rutina los fija como exentos (LIVA, artículo 9, fracción V). Imprime un cuadro con el renglón y el tratamiento que tomó cada
categoría (tasa cero, exento o gravado) y su IVA. En un bien exento cuenta el IVA de los insumos:
`(1 − prop)` del precio, donde `prop` es el valor agregado del último eslabón. Con `ley()` compara el tratamiento con el de la ley
y se detiene si difieren. La usan `Expenditure.do` §5.2, con `ley()`, e `IVA_Mod.do`, sin ella: ahí
el tratamiento lo escribe la persona en el sitio.

**Sintaxis:** `noisily IVACategorias [, generate(name) ley(string) unidad(string) ref(string)]`.
Requiere en memoria `categs`, `gas_pc_`, `prop` y `factor`, y la matriz `IVAT`. Devuelve
`r(difiere)` y `r(gravadas)`, los nombres de las categorías que pagan la tasa general;
`Expenditure.do` §6.0 lee la segunda para la base del IEPS de los alimentos.

## Notas Técnicas Generales

**Archivos de soporte común:**
- La mayoría utiliza `04_master/` para datos procesados
- Generan archivos temporales en `03_temp/`
- Comparten dependencias con módulos principales

**Integración con módulos principales:**
- Muchos son llamados automáticamente por programas principales
- Proporcionan funcionalidades especializadas
- Mantienen consistencia metodológica con el simulador

**Requerimientos:**
- Stata 13+ para compatibilidad
- Algunos requieren paquetes adicionales (ej. grstyle para gráficos)
- Datos base del simulador (ENIGH, SCN, etc.)