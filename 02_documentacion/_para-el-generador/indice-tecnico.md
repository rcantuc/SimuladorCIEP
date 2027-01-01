# Índice técnico de `02_governance`

Qué es cada archivo, quién lo lee y qué guion depende de él. Para encontrar un documento por pregunta, empieza en el [README](../README.md).

Si una línea de este índice deja de ser cierta, el índice está mal: corrígelo en el mismo commit que el cambio que la invalidó.

## Memos de método

| Memo | Trata de | Guía que lo reemplaza |
|---|---|---|
| [`CUAD-0.md`](CUAD-0.md) y [`CUAD-3.md`](CUAD-3.md) | Ingreso de los hogares e ingresos altos | [`1_hogares.md`](../1_como-calcula/1_hogares.md) |
| [`CUAD-1.md`](CUAD-1.md) | Consumo y tasas efectivas | Por escribir |
| [`CUAD-2.md`](CUAD-2.md) | Sankey de la economía completa | [`3_economia-completa.md`](../1_como-calcula/3_economia-completa.md) |
| [`CUAD-1-2-firma.md`](CUAD-1-2-firma.md) | Firma de CUAD-1 y CUAD-2 | [`decisiones.md`](../1_como-calcula/decisiones.md) |
| [`CEPAL-delCastillo-2023-lecciones.md`](CEPAL-delCastillo-2023-lecciones.md) | Fuente externa de los ingresos altos | Se conserva |

La página `/metodo` todavía lee los memos; siguen vigentes hasta que lea las guías.

## Documentos de norma (vivos)

Se reescriben en su lugar cuando la realidad cambia. La historia de cada uno está en `git log --follow <archivo>`; los cambios al Simulador se registran solo en `CHANGELOG.md` (la bitácora interna que conserva `versionado-y-git.md` registra cambios al propio documento, nunca al Simulador).

| Documento | Qué responde |
|---|---|
| `arquitectura.md` | Cómo está organizado el Simulador como sistema de cuatro capas (desarrollo, distribución a investigadores, reproducción histórica, web pública); qué es una versión publicada; cómo se reproduce un análisis; el principio «Stata produce los números» con su límite y sus puntos de control (§6.3.1); infraestructura (Cloudways / IONOS); lo que sigue pendiente (§7); apéndice de comportamientos no obvios del entorno. |
| `versionado-y-git.md` | Para cualquier persona: qué versiones se pueden comparar, cómo se numeran, cómo citar una y cómo proponer un cambio. Las secciones que citan los guiones (§1 a §6) son del manual anterior, que pasó a uso interno del CIEP el 2026-12-29. |
| `tokens.md` | Para quien usa o modifica el Simulador: el token del INEGI que viene incluido, cómo usar el propio y comprobarlo, y qué no subir al repositorio. |
| `runbook-deploys-ciep.md` | Comandos para publicar un release a las tres caras (Git → endpoint Stata → VPS web), por tipo de release, con rollback. |
| `runbook-actualizar-assets.md` | Para cualquier persona: qué hacer si el candado `ensure_asset` se detiene, cómo usar datos propios y qué archivos hay. Las secciones que citan los guiones (§2b a §2e) son del manual anterior, que pasó a uso interno del CIEP el 2026-12-29. |
| [`../AGENTS.md`](../../AGENTS.md) | Las reglas de operación de la familia de simuladores: quién hace qué, los encargos, cuándo hace falta el visto bueno de Ricardo, qué es intocable y los estándares de salida. Es copia fechada del texto único que mantiene Ricardo; cuando él lo cambia, un PR actualiza la copia. |

## Registro y datos operativos

| Archivo | Qué es |
|---|---|
| `CHANGELOG.md` | Registro de cambios por versión publicada. **Único** registro: ningún otro documento de esta carpeta lleva bitácora. El gate 1 de `publicar.sh` exige una entrada por versión. |
| `scn-celdas.md` | Inventario de las celdas del SCN que lee el motor (series BIE con consumidor, filas de los tabulados CSI que el BIE no tiene, escalares derivados, vintage que registra cada archivo). Es lo que recorre `05_scripts/datos/refrescar-scn.sh --comparar` (política de fuente SCN, CUAD-0 §4 bis). Lo genera `05_scripts/datos/generar-scn-celdas.py` (anclas en `anioenigh`, marco del Paquete desde el último año congelado del asset); `--check` exige 0 diferencias con el repo. |
| `../05_scripts/formales-por-anio.csv` | Trabajadores formales (IMSS + ISSSTE) al 31 de diciembre del año de cada ENIGH, con fuente, liga y fecha de consulta. Lo lee `Households.do` §11.1. |
| `../05_scripts/cuotas-retiro-lss.csv` | Ley del Seguro Social, artículo 168: cuota patronal de cesantía y vejez por rango de salario y año, 2023 a 2030, y cuota social de retiro en pesos por día, con fuente y fecha de consulta. Lo lee `CSS_IMSS_Ley.do`. |
| `../05_scripts/issste-aportaciones.csv` | Lo que el ISSSTE recibe de las dependencias y demás patrones en el año de cada ENIGH, con estado, fuente, liga y fecha de consulta. Solo hay cifra de 2024, POR CONFIRMAR. Lo lee `Households.do` §1.3. |
| `../05_scripts/alquiler-imputado-csvm.csv` | Alquiler imputado de las viviendas de uso propio, 2003 a 2025, de la Cuenta Satélite de Vivienda del INEGI, con fuente, edición y fecha de consulta. Lo lee `Households.do` §1.1, que lo resta del excedente bruto de los hogares para conocer las rentas cobradas. |
| `../05_scripts/enigh-rubros.csv` | Claves de la ENIGH que pasan a otro rubro de cuentas nacionales o que no son consumo, con clave, rubro anterior, rubro nuevo y razón. Dos catálogos: 2016, para las encuestas de 2014 a 2022, y 2024. Lo lee `Expenditure.do` §2.0a. |
| `../05_scripts/scn-cuentas.csv` | Catálogo de las cuentas que anclan al motor (código SCN 2008 / serie BIE / `divSIM`, nombre tal como lo escribe INEGI, nombre SNA 2008, sectores). Lo lee `_tabla_anclas.ado` (tabla vertical de anclas en el log de `Households`, `NTA`, `Expenditure`, `TasasEfectivas` y `SCN`, 8.16a) y lo reutilizará `/metodo` (8.18b). Un código vive una sola vez. |
| `../05_scripts/itan-catalogo.json` | Catálogo de celdas del ISR por rango de ingreso en los Informes Trimestrales de la SHCP (hoja, filas, columnas, sha256 y URL por trimestre, 2019-1 … 2026-3). Lo genera `05_scripts/datos/itan-catalogo.py` sobre `raw/ITAN/` (asset `itan-congelado.zip`); lo lee `AccesoITAN.ado`; lo vigila `refrescar-scn.sh --itan` (runbook-actualizar-assets §2e). |
| `deploys/` | Log local del pipeline de publicación al endpoint (`endpoint-stata.log`); no se versiona y no existe en git: `publicar.sh` y `publicar-endpoint.sh` crean la carpeta al escribir. |

## Subcarpetas

**`1_metodologia/`** — Cómo se calcula, en lenguaje llano: `1_hogares.md` (ingreso de los hogares), `3_economia-completa.md` (cómo llega todo el ingreso del país a las personas), `4_cuentas-nacionales.md` (de dónde salen los totales) y `5_adaptarlo-a-otro-pais.md` (qué hace falta para replicarlo). Describen la v8.20.0. Reemplazarán a los memos `CUAD-*.md` en la página `/metodo`; mientras tanto, la página sigue leyendo los memos.

**`2_decisiones/`** — `decisiones.md`: qué se decidió, por qué y qué se descartó, con la clave de cada parámetro y dónde está cada firma. Una decisión nueva se agrega en el mismo PR que la aplica.

**`paquete-economico/`** — Dos notas: por qué las cifras propias no tienen que coincidir con las oficiales, y cómo ver en local el nodo de deuda (la citan `01_modulos/nodos/`).

**`perf/`** — Perfiles de rendimiento fechados del flujo web «Calcular» (dónde se va el tiempo, qué es invariante al escenario, metas propuestas). Son medición, no norma ni decisión; el instrumento es `05_scripts/pruebas/perfilar-web.sh`. Tiene su propio README.

**`metodo/`** — Fuente de la página `/metodo` (prevista para v8.18): plantilla de capítulo y requerimientos del capítulo 0. El primer capítulo, `Households`, es `CUAD-0.md` (en la raíz de esta carpeta), memo de Cuadratura firmado por Ricardo el 2026-10-31 (la firma está en su §4.0, §4 y §10 bis) e implementado en v8.15b; `metodo/fuentes/` guarda los PDF citados con sha256. El segundo, `CUAD-1.md` (`Expenditure` y `TasasEfectivas`: Cuadratura II), fue firmado el 2026-11-07 (`CUAD-1-2-firma.md`: decisiones §B, regla de los tres árboles §C, estándar de los cuadros del log §D; fundido en CUAD-1 §4.0) e implementado en 8.16b (v8.16.0). `CUAD-2.md` (Sankey de la economía completa, 8.17) fue firmado el 2026-11-07 (`CUAD-1-2-firma.md` §A 16, 19–23 y §B 17–18) e implementado en 8.17 (v8.17.0). `CUAD-3.md` (celdas revisadas e ingresos altos: rentas efectivas a B.2n, negocios = B.3n + D.422, brecha ENIGH–SCN ∝ Y^ε calibrada contra el ITAN; sesión `sesion/cuad-3`, v8.17.2) parte de las cuatro decisiones de Ricardo del 2026-11-08 (`CEPAL-delCastillo-2023-lecciones.md`) y lo firma Ricardo al leer el PR; su fuente externa es del Castillo Negrete (CEPAL LC/TS.2023/44), en `metodo/fuentes/`.

**`historico/`** — Documentos congelados que un documento vigente o el código todavía cita: reportes fechados ya ejecutados, auditorías, la bitácora v1.0–v1.57 del documento de arquitectura. No se editan. Cada uno abre con una nota de cuándo se retiró, por qué y qué documento vigente lo reemplaza, y tiene una línea en `historico/README.md` (índice).

## Política de higiene, completa

- **Los documentos vivos se reescriben en su lugar.** No hay archivos `_v1`, `_v2` en el directorio actual; las versiones viejas viven en la historia de Git (`git log --follow <archivo>`).
- **Los documentos que dejan de aplicar y que un documento vigente cita se archivan en `historico/`**, con una nota corta al inicio que diga por qué se retiraron y qué documento vigente los reemplaza; los que nadie cita se borran (regla siguiente).
- **Git conserva la historia; el árbol vivo solo contiene lo que algo referencia; `historico/` guarda solo lo que un documento vigente cita, con nota de retiro e índice.** Lo que nada referencia se borra: `git log --follow <archivo>` lo recupera. (Decisión de Ricardo, 2026-11-01; sustituye a «No se borra nada permanentemente».)
- **Ningún documento de norma registra cambios del Simulador.** Eso es exclusivo de `CHANGELOG.md`. Una bitácora interna, si existe, anota solo ediciones del propio documento; no se abren bitácoras nuevas. (Regla desde 2026-10-03, cuando la bitácora del documento de arquitectura —que había crecido a 57 filas duplicando al CHANGELOG— se congeló en `historico/bitacora-arquitectura.md`.)
- **Los documentos de diseño de otros productos** van en subcarpeta propia con README, no en la raíz.
- **Este índice se actualiza en el mismo commit** que agrega, mueve o archiva un documento.
