# `/metodo` — Capítulo 0: Requerimientos para replicar el simulador

Este capítulo es una invitación. Si quieres hacer un simulador como este para tu país, aquí está lo que necesitas reunir y lo que conviene pensar antes de programar. Cada fila dice qué se necesita y cómo lo resuelve México; la última columna está vacía para que la llenes con las fuentes de tu país. La versión corta está en la guía «Cómo adaptarlo a otro país».

## 0.1 Criterio de viabilidad

Un módulo se replica si **todas** sus filas tienen equivalente con el mismo nivel de desagregación (persona, edad simple, sexo, unidad subnacional). Si una fila no tiene equivalente, hay tres salidas, en orden de preferencia: (a) fuente alterna del mismo nivel; (b) imputación declarada con sello rojo; (c) el módulo no se replica y se documenta la ausencia. Nunca se rellena en silencio.

## 0.2 Tabla de requerimientos

| # | Módulo | México | Requerimiento genérico | Otro país |
|---|---|---|---|---|
| 1 | Población | CONAPO, proyecciones por edad simple, sexo y entidad (un vintage fijo por versión; hoy CONAPO pry23) | Proyecciones oficiales por **edad simple** (0–100+), sexo y unidad subnacional, serie que cubra los años de la encuesta y del SCN | |
| 2 | Hogares: ingreso | ENIGH (bienal 2016–2024): ingreso por persona y fuente, folio hogar/persona, factor de expansión, cotización a seguridad social | Encuesta de hogares con **ingreso por fuente a nivel persona**, factor, identificador hogar-persona, afiliación a seguridad social, representativa por unidad subnacional | |
| 3 | Hogares: gasto | ENIGH, gasto por rubro con clave de bien, mismo folio que ingreso | Gasto del hogar por **rubro clasificable** (alimentos, salud, educación, etc.) ligado al mismo hogar que el ingreso, para incidencia de impuestos indirectos y consumo privado por edad | |
| 4 | Cuentas nacionales por sector | INEGI, cuentas por sector institucional (CSI; canal BIE, congelado en `raw/`, política §4 bis de CUAD-0): S.11, S.12, S.13, S.14, S.15, S.2; partidas D.1, B.2n, B.3n, D.21/D.31, D.29/D.39, D.4, D.5, D.61, D.62, D.63, D.7, D.8, P.3, P.32, P.51c, B.5n, B.6n, B.8n, B.9 | **Cuentas económicas integradas por sector institucional**, con hogares separados de ISFLSH si es posible; al menos 5 años consecutivos; vintage identificable | |
| 5 | PIB y deflactores | INEGI, PIB nacional y PIBE por entidad; deflactor implícito | PIB nacional y **subnacional** nominal, mismo año base, deflactor | |
| 6 | Gasto público funcional | Cuenta Pública (SHCP), clasificación funcional y económica CONAC, Transparencia Presupuestaria; ramos 28 y 33 para lo estatal | Gasto **ejecutado** (no aprobado) por función y por nivel de gobierno, con clasificación que permita separar consumo individual (salud, educación, pensiones) de colectivo | |
| 7 | Ingresos públicos | LIF, recaudación SAT por impuesto (ISR PF/PM, IVA, IEPS, ISAN, importaciones), Cuenta Pública | Recaudación **efectiva** por impuesto y, para lo subnacional, ingresos propios por unidad | |
| 8 | Legislación fiscal parametrizable | LISR tarifas y subsidio al empleo; LIVA tasas y exenciones por bien; cuotas IMSS/ISSSTE/INFONAVIT por rango salarial | Tarifas, umbrales, tasas y exenciones **en forma de parámetros** (tabla por año), no texto | |
| 9 | Pensiones | IMSS, ISSSTE, Pensión Bienestar: beneficiarios y monto por edad y sexo; Ley 73/97 | Pensiones contributivas y no contributivas con **perfil por edad y sexo** de beneficiarios y de cotizantes | |
| 10 | Salud | IMSS, ISSSTE, IMSS-Bienestar: gasto y derechohabiencia; perfil de gasto por edad | Gasto público en salud **por edad y sexo** (o perfil de uso) y población cubierta por régimen | |
| 11 | Educación | SEP matrícula por nivel y edad; gasto por nivel | Matrícula por **nivel y edad** y gasto público por nivel, nacional y subnacional | |
| 12 | Informalidad | ENIGH: cotización, contrato, prestaciones → modelo de probabilidad; corte por ranking (8.14) o esperanza `p×obligación` (8.16) | Variable de **afiliación/cotización a nivel persona** en la encuesta de ingreso, y una definición oficial de informalidad para validar | |
| 13 | Deuda y balance | SHCP: SHRFSP, costo financiero, balance presupuestario; deuda estatal por entidad | Deuda, costo financiero y balance del gobierno general, y deuda subnacional por unidad | |
| 14 | Unidad subnacional | 32 entidades; contrato-32: celdas n<100 selladas, participaciones, PIBE, Ley de Ingresos estatal (9.x) | Lista cerrada de unidades con **representatividad muestral** en la encuesta, PIB propio, transferencias recibidas e ingresos propios | |
| 15 | Remesas | ROWTrans del BIE (balanza de pagos vía INEGI); Banxico, remesas familiares, como contraste; ENIGH ingreso del exterior | Remesas recibidas (balanza de pagos) y su contraparte en la encuesta | |
| 16 | NTA de referencia | NTA México (perfiles publicados) para contraste | Un NTA nacional **publicado** contra el cual validar perfiles por edad (no es insumo, es gate humano) | |
| 17 | Registros fiscales por rango (ITAN) | SHCP, Informes Trimestrales, anexo `itanfp02_<AAAA><TT>.xlsx`: ISR recaudado por rango de ingreso anual declarado × tipo de contribuyente (PF con y sin actividad empresarial, PM, retenciones), 2019-1 en adelante; asset `itan-congelado.zip`, `AccesoITAN.ado` → `master/itan-isr-rangos.dta` (CUAD-1 decisión 9; CUAD-3: calibra la elasticidad del subreporte) | Recaudación del impuesto a la renta de personas **por rango de ingreso declarado** (y, si existe, por tipo), para anclar la obligación por rango y calibrar la cola alta del ajuste encuesta–SCN | |

## 0.3 Requerimientos de procedimiento (no de datos)

| Requerimiento | México | Genérico |
|---|---|---|
| Motor | Stata (licencia); `SIM.do` lineal; ningún número nace fuera del motor | Un motor reproducible con un punto de entrada único y un log que cuente la historia |
| Ajuste encuesta–SCN | Vigente desde 8.15b (CUAD-0 firmado): Altimir por variable contra su celda (principio C); desde 8.17.2 (CUAD-3) la brecha de D.1 y B.3n se reparte ∝ Y^ε dentro de la celda (`altimir_elasticidad`, calibrada contra los registros fiscales por rango). Antecedente mexicano: del Castillo Negrete (CEPAL, LC/TS.2023/44, cap. III §3: tabla de equivalencias ENIGH ↔ S.14, cuadro 69; elasticidad 1.75) | Tabla de correspondencia encuesta → SCN **antes** de escribir código; una celda por variable; un parámetro de elasticidad del subreporte declarado y calibrado contra una fuente externa |
| Reparto de sector a persona | Vigente desde 8.15b si se firma CUAD-0: reglas propiedad / incidencia / per cápita con sello (principio B) | Toda partida de sector lleva una regla declarada; per cápita es el default honesto |
| Gates | `compuerta-numeros.sh`, identidad NTA, contrato-N, paridad web = batch | Al menos: identidad contable por módulo, paridad de dos caminos, protección de números publicados |
| Versionado y cita | Tags, sidecar `datos-<v>.zip` con sha256, `CITATION.cff` | Cada número publicado es rastreable a un commit y a un vintage |
| Equipo | Una persona dueña del método + agentes para ejecución; un entregable por sesión | Separar quién decide (método) de quién ejecuta (código); decisión = parámetro + FLAG |

## 0.4 Lo que tu país puede tener mejor que México

- **Gasto en salud por edad.** Algunos países publican un perfil oficial; en México se estima.
- **Ingreso y gasto en la misma encuesta, con buena cobertura de los ingresos altos.** Reduce el ajuste a cuentas nacionales.
- **Transferencias a las regiones con fórmula conocida.** Facilita saber a quién llega el gasto regional.

## 0.5 Lo que conviene revisar primero

- **¿Tu encuesta de ingreso también trae gasto?** Si no, decide antes de empezar si usas una encuesta más antigua que traiga los dos o si unes dos encuestas (fila 3).
- **¿Se conocen las pensiones por edad y sexo?** Si una parte la administran fondos privados, puede faltar ese detalle (fila 9).
- **¿Qué tan atrasado sale el PIB regional?** La versión por región puede quedar uno o más años detrás de la nacional (fila 5).
- **¿Alcanza la muestra para cada región?** Con pocas personas por edad y sexo, el resultado regional no es confiable (fila 14).

## 0.6 Por dónde empezar

Llena la columna vacía de la tabla. Para cada fila anota el nombre exacto de la fuente, el año más reciente con datos por persona, el nivel de detalle real (edad año por año, sexo, región) y la liga.

Con la tabla llena decides qué entra en tu primera versión y qué espera. Si haces uno, cuéntanos: ricardocantu@ciep.mx.

## 0.7 Bibliografía del método

Fuentes externas que los memos citan; los PDF congelados, con sha256, viven en `metodo/fuentes/` (`fuentes/README.md`, la tabla que la página publica).

| Referencia | Qué sostiene en el método | Dónde se cita |
|---|---|---|
| Naciones Unidas et al. (2009), *System of National Accounts 2008*, texto final, https://unstats.un.org/unsd/nationalaccount/docs/SNA2008.pdf | Celdas del sector hogares: §7.9 y §7.19(c) (ingreso mixto y excedente de los ocupantes-propietarios), §24.55 (el arrendamiento de viviendas es excedente de operación, no ingreso mixto: `rentas_celda = b2n`), §7.21 (PIB vs INB), cap. 8 (D.442/D.614, D.8, D.752) | CUAD-0 §10 bis; CUAD-3 §10 bis |
| INEGI (2014), *Sistema de Cuentas Nacionales de México. Cuentas por sectores institucionales 2003-2013. Año base 2008. Fuentes y metodología. Primera versión*, 117 pp. (`fuentes/702825068479.pdf`) | Cuasisociedades (p. 12), hogares productores e ingreso mixto (p. 33, 45), D.442 y contribuciones complementarias (p. 46–47), D.8 (p. 49), remesas D.752 (p. 48) | CUAD-0 §10 bis |
| del Castillo Negrete, M. (2023), *La distribución del ingreso y la riqueza: nuevas aproximaciones conceptuales y metodológicas*, Documentos de Proyectos LC/TS.2023/44 – LC/MEX/TS.2023/8, CEPAL, Ciudad de México, 606 pp. (`fuentes/S2300345_es.pdf`) | Equivalencias ENIGH ↔ S.14 clave por clave (cuadro 69, p. 233); rentas efectivas de inmuebles en B.2b (p. 232); celda de negocios = B.3b + D.422 (p. 232); brecha encuesta–SCN repartida ∝ Y^ε con ε = 1.75 (p. 238, ecs. 3–4) y su validación (p. 241); la ENIGH no está truncada, el problema es subreporte (pp. 268–273) | CUAD-3 §4, §4.4, §10 bis; `CEPAL-delCastillo-2023-lecciones.md`; filas 17 y §0.3 de este capítulo |
| INEGI (2025), *Cuenta Satélite de Vivienda de México 2024*, reporte de resultados 47/25, https://www.inegi.org.mx/contenidos/saladeprensa/boletines/2025/viviendasat/CSVM2024_RR.pdf | Alquiler imputado bruto 2024 (p. 7–8), la verificación al peso de B.2b S.14 (FLAG 18) | CUAD-0 §10 bis 7 |
| Lee, R. y A. Mason (eds.) (2011), *Population Aging and the Generational Economy: A Global Perspective*, Edward Elgar / IDRC; manual NTA de Naciones Unidas (2013), *National Transfer Accounts Manual: Measuring and Analysing the Generational Economy* | Identidad del ciclo de vida C − YL = (τ⁺ − τ⁻) + (YA − S) y la escala de equivalencia 0.4 → 1 que `/NTA` contrasta | header de `NTA.do` («Lee–Mason»); `/NTA` nota 1 |

