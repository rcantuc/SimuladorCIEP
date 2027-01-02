****
**** ARMONIZACION SCN + ENIGH 2018
****    INFORMACION DE HOGARES
****
**** Reparto intra-hogar (v8.14; FLAG registrado en v8.12.5): lo que la ENIGH registra por HOGAR (gasto, alquiler
**** imputado, depreciacion) llega aqui ya repartido entre sus miembros por perfilpc.ado (Expenditure.do §2: punto fijo
**** por perfil edad-sexo, conserva el total de cada hogar), NO per capita. El ingreso es por perceptor (ENIGH).
**** Las imputaciones macro-micro de este archivo usan Distribucion.ado (y_i = x_i * MACRO / sum_w x): son per capita
**** solo cuando el relativo es pob; con relativo(factor) reparten en proporcion al factor de expansion de cada persona.
****
**** §4 Decisiones (sesión log-legible, 2026-11-09): aquí vive la descripción de cada parámetro firmado que este módulo lee; SIM.do
**** §0.8/§0.8b solo los declara (una línea: valor firmado // documento · quién lo lee) y §0.9 imprime el cuadro Parámetro · Valor ·
**** Firmado · Documento · Lo lee con FLAG si el valor no es el firmado. Alternativas aceptadas entre «|»; la primera es la firmada.
****
**** Parametros de Cuadratura (v8.15b, 2026-10-31; CUAD-0 §4 y §4.0, la firma). Globals que SIM.do §0.8 declara y este
**** archivo lee en §0.0; sueltos, el default es el valor FIRMADO. Cada valor es un FLAG declarado (tambien en users/$id/NTA/nta-identidad.txt):
****   (SIM.do §0.8, resumen de alternativas) pensiones_en_yl off | on (v8.14.0); ing_mixto_depurado transf_negocios | off (cap5-cap9 dentro,
****   v8.14.0); rentas_celda b2n (CUAD-3: SNA §24.55, del Castillo cuadro 69) | b3n (v8.15b-v8.17.1); ing_mixto_ancla b3n_d422 | b3n; altimir_elasticidad 1.75 (del Castillo) | 1.45 (v8.17.2-v8.21) | 1 (uniforme, v8.17.1); alq_en_capital off
****   (único valor); d4_relativo proxy_propiedad (SELLO ROJO) | enigh (cap6 + cap8); yk_ancla b2n_b3n_d4 | actual (ExNOpSoc residuo BIE +
****   impuestos − OyE); cap4 fuera (enajenaciones con factor 1, fuera de Yl/Yk, siguen en ing_bruto_tax) | dentro; suborrow off (D.1 S.14 ya
****   incluye el exterior) | on (v8.14.0); cuotas_d614 neto | actual; oye_en_hub off («Empresas públicas → Gobierno» en los Sankeys) | on.
****   pensiones_en_yl = off          «pensiones fuera de Yl: D.62» — ing_jubila (P032 de jubilados) sale de ing_t4_cap1 (§2.2) y de exen_t4_cap1 (§3);
****                                  no llega a ing_subor ni a Yl. Alternativa on (v8.14.0).
****   ing_mixto_depurado = transf_negocios  «base de B.3n = honorarios + negocios propios» — ing_mixto = ing_t4_cap2 (honorarios integros) +
****                                  ing_t2_cap1 + ing_t2_cap8 (P068-P081, negocio propio segun el catalogo ENIGH 2024) [+ ing_t4_cap3 con
****                                  rentas_celda = b3n]; TaltimirSelf lo ancla a B.3n S.14 (CSI_115 f.70) sin impuestos embebidos. Donativos
****                                  (cap5), loteria (cap7), remesas crudas, prestamos/retiros/otrocap, benef/heren, autor/trabmenor (cap9),
****                                  intereses (cap6) y dividendos (cap8) quedan con factor 1 FUERA de Yl/Yk (siguen en ing_bruto_tax, donde la
****                                  LISR los grava). Sin particion pf/PM de honorarios y rentas (decision 3: cap3_particion murio; no existen
****                                  las variables *PM ni *pf). Alternativa off: cap5-cap9 (y cap4 si dentro) dentro de ing_mixto × TaltimirSelf.
****   rentas_celda = b2n             «rentas efectivas de hogares en B.2n» (CUAD-3 §4.0, decision 1, 2026-11-08; FLAG 18 de CUAD-0 cerrado: SNA 2008 §24.55
****                                  «all the value added arising from leasing dwellings is treated as operating surplus, not mixed income»; del Castillo
****                                  2023 p. 232 y cuadro 69 ponen X017 alquiler de inmuebles en B.2b). Son dos anclas contra el excedente bruto, B.2b (decisión de
****                                  Ricardo Cantú, 30-dic-2026; en el código desde el 1-ene-2027): ing_estim_alqu va al alquiler imputado que publica el INEGI en la
****                                  Cuenta Satélite de Vivienda (05_scripts/alquiler-imputado-csvm.csv), e ing_t4_cap3 (P023-P025, P031), a lo que resta. Las dos
****                                  llevan la misma depreciación, B.2n / B.2b; suman B.2n y viajan en Yk. Antes compartían un factor, TaltimirHouse. El ISR toma las
****                                  rentas antes de depreciación (rentas_cobradas, §10). Alternativa b3n (v8.15b-v8.17.1: cap3 en ing_mixto con TaltimirSelf; SNA
****                                  §7.9 e INEGI p. 33/45, que se leyeron como «el B.2 de hogares es solo el alquiler imputado»).
****   alq_en_capital = off           «alquiler fuera de la base de capital» — el alquiler imputado vive solo en ing_estim_alqu (ancla B.2n). Unico valor.
****   d4_relativo = proxy_propiedad  «D.4 por proxy de propiedad; la ENIGH cubre <1 % de la celda» (SELLO ROJO) — ing_capital deja de ser suma de
****                                  variables ENIGH: es Distribucion de D.4 neto S.14 (f.95 R/P − U/A; − D.442 con cuotas_d614 = neto) con el
****                                  relativo ing_d4_rel = cap6 + cap8 + cap3 + estim_alqu + t2_cap1 + t2_cap8 (crudos). Alternativa enigh: cap6 + cap8.
****                                  escalar D4CoberturaENIGH = Σ(cap6 + cap8 crudos) / D.4 neto. Correccion por top incomes (SAT) = linea 9.x.
****   ing_mixto_ancla = b3n_d422     «celda de negocios = B.3n + D.422» (CUAD-3 §4.0, decision 2; del Castillo 2023 cuadro 69: el ingreso mixto de la ENIGH
****                                  se compara con B.3b + D.422 retiros de ingresos de cuasisociedades) — la ancla de ing_mixto es B.3n (f.70) + D.422 S.14
****                                  (f.99 R/P, dentro de D.42) y D.422 sale de la celda D.4 de ing_capital: YL sube 2/3 D.422 y YA baja lo mismo; el total
****                                  YL + YA = B.5n S.14 − D.442 no cambia. Alternativa b3n (v8.15b-v8.17.1). Sello amarillo: la ENIGH no identifica cuasisociedades.
****   altimir_elasticidad = 1.75     «brecha ENIGH–SCN repartida ∝ Y^ε dentro de la celda» (CUAD-3 §4.0, decision 3; del Castillo 2023 p. 238, ecs. 3-4) —
****                                  en D.1 y en B.3n (+ D.422) cada persona recibe brecha × Y_i^ε / Σ_j w_j Y_j^ε: g_i = 1 + brecha × Y_i^(ε−1) / Σ w Y^ε;
****                                  con ε = 1 es Altimir uniforme (g_i = ancla / Σ, byte-identico a v8.17.1). No aplica a B.2n, D.4 (d4_relativo entre
****                                  declarantes) ni ROWTrans. Numerico en [1, 3]. Las chars TaltimirSal/TaltimirSelf siguen siendo ancla / Σ (factor medio);
****                                  NTA.do las usa solo en las alternativas pensiones_en_yl = on e ing_mixto_depurado = off, que con ε ≠ 1 son aproximadas
****                                  (FLAG).
****                                  Por qué 1.75 (decisión de Ricardo Cantú, 1-ene-2027; antes 1.45): es la elasticidad que publicó del Castillo (2023, p. 238).
****                                  Acerca el reparto del ISR de personas físicas, por rango de ingreso, al de Hacienda (ITAN 4T 2024): la distancia, estadístico
****                                  L1 de CUAD-3 §4.3, baja de 52.5 a 29.1 puntos, y la mejora se sostiene sin los registros más altos de la encuesta. Con 1.95
****                                  no se sostiene: sin el registro más alto queda más lejos que 1.75. Hacienda es la comprobación, no de donde sale el número.
****                                  Qué es distinto de del Castillo: la fórmula es la suya; el tope, altimir_tope, es del CIEP y él no lo usa. Sin tope, 1.75 se
****                                  aleja de Hacienda. Él propone el número, lo compara con sueldos de mercado y lo considera algo conservador; no lo estima.
****                                  Cita: del Castillo Negrete, M. (2023), «La distribución del ingreso y la riqueza: nuevas aproximaciones conceptuales y
****                                  metodológicas», Documentos de Proyectos (LC/TS.2023/44-LC/MEX/TS.2023/8), CEPAL, Ciudad de México.
****                                  https://hdl.handle.net/11362/48821. Páginas impresas: 232 (celdas), 237 a 239 (ajuste; fórmulas 3 y 4 en la 238). En el visor
****                                  del PDF van dos adelante.
****   altimir_tope = 0.999           «tope del factor de subreporte en el percentil 99.9» (decisión de Ricardo, 24-dic-2026; CUAD-3 §4.0, nota) — con
****                                  ε ≠ 1, Y_cap = percentil 99.9 de Y (ponderado con factor, personas con Y > 0 de la celda) y g_i = 1 + brecha ×
****                                  min(Y_i, Y_cap)^(ε−1) / Σ_j w_j Y_j min(Y_j, Y_cap)^(ε−1): nadie recibe un factor mayor que T = g(Y_cap), la celda cierra
****                                  igual al ancla y el reparto entre los demás sigue la misma regla. Alternativas 0.99 y off (sin tope, v8.17.2-v8.19.4,
****                                  byte-idéntico). Motivo: con ε = 1.45 un registro de la ENIGH 2024 con ingresos muy altos llegaba a 1,679 millones.
****                                  El tope no cambia con ε = 1.75 (decisión de Ricardo Cantú, 1-ene-2027, que reemplaza la del 25-dic-2026). Hace que este ajuste
****                                  sea menos progresivo que el de del Castillo en la punta: arriba del percentil 99.9 todos reciben el mismo factor.
****   yk_ancla = b2n_b3n_d4          «Yk = B.2n + 1/3 B.3n + D.4 neto de S.14» — Yk = ing_capital + ing_mixtoK + ing_estim_alqu (+ cap3 con b2n) +
****                                  depreciacion (CapFij BIE ∝ ing_capital). Gate: Σ Yk − CCF = YAHogS14 (− D.442) a 1e-9. Alternativa actual (v8.14.0).
****   cap4 = fuera                   «enajenaciones fuera de la cuenta corriente» — ing_t4_cap4 con factor 1, fuera de Yl/Yk; sigue en ing_bruto_tax.
****   suborrow = off                 «ROW dentro de D.1» — D.1 S.14 (f.71) ya incluye los 52.721 bn del exterior (CSI_121 f.71): no existen
****                                  ing_suborROW ni ing_capitalROW (D.4 neto S.14 ya es neto del mundo). Alternativa on (v8.14.0).
****   cuotas_d614 = neto             «circuito D.614/D.442 neteado» — D.442 (f.103, 605.932) sale de la celda de ing_capital y NTA.do lo saca de YA
****                                  (D.614 ya estaba fuera de las cuotas de NTA). Alternativa actual (D.442 dentro de YA; brecha de S +605.9).
****   oye_en_hub = off               «OyE fuera del hub» — OyE (P.11 de Pemex/CFE + D.45) no es ingreso de personas: ing_Sector_Publico no se crea;
****                                  en los Sankeys entra como fila de sector «Empresas publicas → Gobierno». Alternativa on (v8.14.0).
****   FLAG ISR PM (decision de Ricardo, 2026-10-31; se corrige en 8.16, ISR_Mod/TasasEfectivas): la base de personas morales
****                                  (ing_bruto_tpm) son hoy los negocios propios (P068-P081), que tributan como PF (actividad empresarial);
****                                  el ISR PM es de sociedades y su incidencia a personas debe ir ∝ d4_relativo (regla P de CUAD-0 Tabla 2).
****   Impuestos embebidos:           ningun Taltimir* lleva impuestos a productos ni a la produccion; ImpNetProductos (BIE 723656 ∝ gastoanualTOT)
****                                  e ImpNetProduccion (D.29 − D.39 BIE ∝ ing_bruto_tax + ing_bruto_tpm) se reparten explicitos en §12, fuera de Yl/Yk.
****   Gates (§9.1 y Sankey, 1e-9 relativo): Σ ing_subor = D.1 S.14; Σ ing_mixto = B.3n (+ D.422 con b3n_d422); Σ ing_estim_alqu (+ cap3) = B.2n; Σ ing_capital = D.4 neto
****                                  (− D.442); componentes de ing_mixto = agregado; Σ Yl = D.1 + 2/3 B.3n; Σ Yk − CCF = YAHogS14 (− D.442); identidad
****                                  PIB (BIE) = YL + YA + D.442 + B.5n S.11 + S.12 + B.5n S.13 + B.5n S.15 + CCF + renta primaria neta al exterior +
****                                  vintage BIE−CSI (output.txt: CUADRATURA). Sello de las anclas S.14: amarillo (vintage BIE vs CSI declarado).
****
**** Parametros de Cuadratura II (v8.16.0, 2026-11-08; CUAD-1 §4 firmado en §4.0, firma CUAD-1-2 §B). SIM.do §0.8b los declara; sueltos rige el
**** valor firmado. Cada valor distinto del firmado imprime FLAG (tambien en nta-identidad.txt):
****   (SIM.do §0.8b, resumen de alternativas) cuotas_por_sector on | off (todo a Gobierno, v8.15.3); isrpm_incidencia propiedad (regla P; TE con
****   denominador B.2n S.11 + S.12, decisión 7 corregida) | negocios (ing_bruto_tpm × 30 %, FLAG 19, v8.15.3); isr_personas_ancla d51_s14 (en NTA:
****   ISR asalariados + PF a D.51 S.14, ISR PM a D.51 S.11 + S.12; fila «LIF vs CSI por sector») | lif (v8.15.3); isras_share acotado [0, 1] | libre
****   (mediana 1.150, v8.15.3); obligacion_isrpf_ancla itan_rangos (ITAN 4T del año ENIGH; AccesoITAN) | enigh (cut-off por probit a la LIF,
****   v8.15.3); informalidad corte (formal = los de mayor p hasta N) | probabilistica (λ·p·obligación; no implementada en 8.16b); ancla_formales
****   imss (N = cotizantes IMSS + ISSSTE al 31-dic del año de la ENIGH, 05_scripts/formales-por-anio.csv; 25,500,447 en 2024) | lif.
****   cuotas_por_sector = on         «D.61 por sector pagador y receptor» — la cuota social y las aportaciones federales (cuotasF) son gasto del gobierno
****                                  (S.13 -> IMSS/ISSSTE), no contribucion de las personas: salen de cuotasTPF (§6). cuotasRCV (retiro: Afores, S.12),
****                                  cuotasViv (Infonavit/FOVISSSTE, S.12) y cuotasSeg (seguros sociales: S.13) viajan a NTA.do, que reparte D.61 por sector
****                                  receptor (CSI f.117 R/P de S.13, S.12, S.11, S.15). Alternativa off (todo a Gobierno, v8.15.3).
****   isrpm_incidencia = propiedad   «ISR PM ∝ d4_relativo» (FLAG 19 cerrado) — el ISR de personas morales es de sociedades: la LIF fija el total y la
****                                  incidencia a personas sigue la regla P (Distribucion ∝ ing_d4_rel, §11.3); los negocios propios (ing_bruto_tpm,
****                                  P068-P081) tributan como PF con actividad empresarial: entran a la base de la tarifa (§10.1) y al probit de PF.
****                                  TasasEfectivas usa B.2n S.11 + S.12 (excedente neto de operacion de las sociedades; firma, decision 7 corregida
****                                  2026-11-08) como denominador de ISRPMTE. Alternativa negocios (ing_bruto_tpm × 30 %, v8.15.3).
****   isras_share = acotado          «parte salarial del ISR en [0, 1]» (FLAG 27) — ISR_asalariados = ISR × min(max(ing_subor/(base − cuotasTPF), 0), 1);
****                                  con libre (v8.15.3) la mediana era 1.150 (gross-up vs cuotas) con extremos ±miles.
****   informalidad = corte           «formal = los de mayor p» — el corte del probit de salarios (§11.1) SE APLICA: ISR_asalariados = 0 para los informales
****                                  (hasta v8.15.3 formal_asalariados se calculaba y no se usaba). probabilistica (λ·p·obligacion) no esta implementada.
****   ancla_formales = imss          «N formales = cotizantes IMSS + ISSSTE al 31-dic del año de la ENIGH» (25,500,447 en 2024) — el corte toma a los N de
****                                  mayor p. N se lee de 05_scripts/formales-por-anio.csv (libro27, 25-dic-2026; hasta v8.19.4 el de 2024 se usaba en toda
****                                  encuesta); un año sin dato usa lif con FLAG. Solo con la ENIGH 2024, donde se comprobo ε contra Hacienda, el residuo se interpreta: el residuo
****                                  Σ obligacion(formales) − LIF (escalar ISRASSubreporte) es, desde CUAD-3 §4 (8.17.2), la EVASION IDENTIFICABLE si sale ≥ 0
****                                  (FLAG 27 cerrado; entra al cuadro de cuatro componentes de CUAD-1 §4 bis) y, si sigue < 0 con el ε firmado, se declara como
****                                  subreporte residual con SELLO ROJO. TasasEfectivas/PerfilesSim reparten la LIF ∝ ISR_asalariados de los formales. Alternativa lif.
****   obligacion_isrpf_ancla = itan_rangos  «ISR PF anclado por rango de ingreso declarado» (decision 9) — master/itan-isr-rangos.dta (AccesoITAN, ITAN 4T
****                                  del año ENIGH): la obligacion estatutaria de PF (ISR − parte salarial, con negocios) se reparte por los 11 rangos de
****                                  ingreso anual declarado (PF con + sin actividad empresarial, mdp) con la distribucion ENIGH dentro de cada rango;
****                                  los rangos con recaudacion negativa (devoluciones) y «Resto» se reparten ∝ ENIGH; los asalariados siguen por total.
****                                  Alternativa enigh (cut-off por probit a la LIF, v8.15.3).
****   isr_personas_ancla, consumo_ancla, iepsnp_macro, ieps_relativo, consumo_precios: los leen NTA.do, Expenditure.do, PerfilesSim.do y TasasEfectivas.ado.
****   Gates nuevos (§11.5, 1e-9): Σ ISR_PF = Σ ITAN PF (pfae + pfsae) con itan_rangos; Σ ISR_PM = LIF ISR PM.
****
**** Parámetros de ley del año de la encuesta (decisión de Ricardo Cantú, 28-dic-2026). §0 fija dos por encuesta: smdf, la UMA diaria, y smg,
**** el salario mínimo general diario. Las exenciones y los topes se miden en UMA; smg decide quién gana el salario mínimo (§3.2, tsm) y es el
**** piso de la base de cotización (§6.1). Antes de esta corrección la encuesta de 2024 llevaba el salario mínimo, 248.93, en smdf.
****   Base de cotización (§6.1): pesos por día cotizado, sin redondear; piso de un salario mínimo; techo de 25 UMA en el IMSS y de 10 UMA en
****   el ISSSTE. En el IMSS, el sueldo bruto con aguinaldo, primas, comisiones, destajo y premios (§6.0; decisión de Ricardo Cantú,
****   30-dic-2026). En el ISSSTE, ing_ss/dias_cot, el sueldo que la persona recibe: falta el sueldo básico.
****   Supuesto: el artículo 17 de la Ley del ISSSTE fija el piso y el techo del sueldo básico en «salario mínimo»; aquí el techo se lee en UMA.
****   Límite: la Zona Libre de la Frontera Norte tiene otro salario mínimo desde 2019. No se distingue: toda persona lleva el general.
****   Días cotizados (§6.1, dias_cot; orden de Ricardo Cantú, 28-dic-2026): 360 × meses con sueldo / 6. La encuesta pregunta el sueldo de seis
****   meses; los que lo traen son los que la persona cotizó. Toda cuota se cobra por esos días, y el piso y el techo son por día cotizado.
****   Antes la base era ing_ss/360 y todo se cobraba por 360 días: quien tuvo sueldo solo parte del año pagaba el piso por el año entero.
****   Límite: un mes con sueldo cuenta completo; la encuesta no dice cuántos días de ese mes se trabajaron.
****   La cuota de riesgos de trabajo del ISSSTE (artículo 75 de su ley, 0.75 % del sueldo básico) no se multiplicaba por los días.
****   Cuota social del ISSSTE (artículos 42 y 102 de su ley): pesos diarios por trabajador, por los días cotizados. Es un porcentaje del
****   salario mínimo del Distrito Federal del 1 de julio de 1997: 26.45 pesos, área geográfica A (CONASAMI). El código llevaba 24.30 y
****   multiplicaba por 52.
****   Es una por seguro: 13.9 % en salud y 5.5 % en retiro, cesantía y vejez; CSS_ISSSTE repetía cada una en dos renglones. Solo la recibe
****   quien cotiza. Se actualiza con el INPC de master/PIBDeflactor.dta: promedio de los cuatro cierres de trimestre que rigen el año de la
****   encuesta, de diciembre anterior a septiembre, sobre junio de 1997. Antes se dividía entre el deflactor del año de la encuesta, que vale 1.
****   Supuesto: la ley dice «por cada trabajador»; el informe actuarial del ISSSTE la cuenta también por pensionado. Aquí, por trabajador.
****   Cuota social del IMSS (artículo 168, fracción IV, de la Ley del Seguro Social): pesos por día cotizado. Las cuotas del IMSS están en
****   CSS_IMSS_Ley.do, por año. Hasta 2022, 6.55 % de la UMA, hasta 15 UMA (informe del IMSS 2021-2022, cuadro A.3, nota 8: 5.87 pesos diarios en
****   promedio en diciembre de 2021). Desde 2023, la tabla de la ley: de 6.25 a 10.75 pesos según el salario, hasta 4 UMA, por el INPC.
****   POR CONFIRMAR: la ley ordena actualizar esos pesos en marzo, junio, septiembre y diciembre, pero no dice desde qué mes. Aquí, desde
****   diciembre de 2022: la tabla rige desde el 1-ene-2023 y su primera actualización es la de marzo de 2023.
****   Límite: en 2023 la ley dio además una cuota social a quien ganaba de 4.01 a 7.09 UMA. No está en la tabla.
****   Retiro, cesantía y vejez, y vivienda del ISSSTE (§6, CSS_ISSSTE; orden de Ricardo Cantú, 28-dic-2026): el artículo 102 de su ley da al
****   trabajador 6.125 % del sueldo básico, una sola vez, y a la dependencia, 2 % de retiro y 3.175 % de cesantía en edad avanzada y vejez;
****   el 194, 5 % de vivienda a la dependencia. La matriz llevaba el 6.125 % dos veces, en la columna del patrón, y lo demás en la del
****   trabajador: la suma de trabajador y patrón baja de 36.895 a 30.770 % de la base. El trabajador paga 10.625 %; la dependencia, 20.145 %.
****
**** Supuestos de la clasificación LISR (sesión 8.18: hasta v8.17.2 eran avisos SUPUESTO en el log, uno por sección; viven aquí y los lee el
**** generador de /metodo. Texto de los avisos tal cual; procedencia: Households.do §2.2–§3.11 y §10.1. Los avisos SUPUESTO que imprimen
**** resultados de la corrida (§11.1–§11.3: N formales, cut-off de PF y PM) siguen en el log):
****   §2.2: Los ingresos por trabajo subordinado se reportan netos de las retenciones de ISR a asalariados
****   §2.3: Los demás ingresos se reportan de manera bruta
****   §3.1: Se dedican exclusivamente a actividades agrícolas si estas superan el 90 %
****   §3.2: Las indemnizaciones se conceden de acuerdo con las leyes
****   §3.2: Las indemnizaciones por daños no exceden el valor de mercado
****   §3.3: Se considera un 63.48 % de los honorarios como remuneración y gastos operativos (Censo Económico 2019)
****   §3.4: Todos los ingresos por rentas optan por deducir el 35 %
****   §3.4: Se supone un 2 % de predial sobre el total de los ingresos por rentas
****   §3.5: Se aplica la tarifa del artículo 152 de la LISR para la enajenación de bienes
****   §3.5: En la enajenación de bienes muebles nunca se sobrepasa el valor de adquisición
****   §3.8: Las personas físicas acumulan los ingresos por premios a sus demás ingresos
****   §3.10: Formales: derechohabientes IMSS, ISSSTE, ISSSTE estatal, Pemex, ISSFAM o con prestaciones laborales
****   §3.10: Si se pagan impuestos en el trabajo principal, también en el secundario
****   §10.1: Las deducciones personales son beneficios para el jefe del hogar
****
**** 9. Especifico de Mexico (plantilla de capitulo §9; alimenta cap0; texto de CUAD-0 §9, 2026-10-30):
****   | Elemento                    | Que requiere genericamente                                  | Por que Mexico lo resuelve asi                                  |
****   | ENIGH bienal                | Encuesta con ingreso y gasto por persona, factor de         | Unica fuente con ingreso por fuente y gasto en el mismo hogar;  |
****   |                             | expansion y folio hogar-persona                              | bienal: anioenigh se separa del anio fiscal y las anclas se     |
****   |                             |                                                              | toman del anio ENIGH                                            |
****   | CONAPO edad simple          | Proyecciones por edad simple, sexo y unidad subnacional      | Proyecciones oficiales por entidad; sostienen perfiles y 2070   |
****   | CSI por sector              | Cuentas integradas con hogares separados, vintage            | INEGI publica S.11-S.15 y S.2 con vintage distinto al del BIE   |
****   |                             | identificable                                                | (canal BIE firmado en CUAD-0 §4 bis, congelado en raw/)         |
****   | Altimir                     | Tabla de correspondencia encuesta -> SCN, una celda por      | La distancia es grande: Yl + Yk crudos son 33.36 % del PIB; se  |
****   |                             | variable                                                     | escala por tipo de ingreso (§9 de este archivo)                 |
****   | Informalidad por cotizacion | Afiliacion o cotizacion por persona y una definicion oficial | La ENIGH trae seguridad social; probit (§10.2-10.4) mas corte   |
****   |                             | para validar                                                 | por ranking contra la recaudacion LIF (§11)                     |
****
if "`1'" == "" {
	clear all
	local 1 = 2024
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.436
	local altimir = "yes"
	local SubsidioEmpleo = 32841000000 	// Presupuesto de gastos fiscales (2024)
	local udis = 8.15			// Promedio de valor de UDIS de enero a diciembre 2024
	local smdf = 108.57			// Unidad de medida y actualizacion (UMA)
	local smg = 248.93			// Salario minimo general
	local aniovp = 2024
	local anioenigh = 2024
	scalar anioenigh = 2024
}
timer on 6
if `1' >= 2024 {
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.436
	local altimir = "yes"
	local SubsidioEmpleo = 32841000000 	// Presupuesto de gastos fiscales (2024)
	local udis = 8.15			// Promedio de valor de UDIS de enero a diciembre 2024
	local smdf = 108.57			// Unidad de medida y actualizacion (UMA)
	local smg = 248.93			// Salario minimo general
	local aniovp = `1'
	local anioenigh = 2024
}
if `1' >= 2022 & `1' < 2024 {
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.436
	local altimir = "yes"
	local SubsidioEmpleo = 43131000000 	// Presupuesto de gastos fiscales (2022)
	local udis = 7.380711			// Promedio de valor de UDIS de enero a diciembre 2022
	local smdf = 96.22			// Unidad de medida y actualizacion (UMA)
	local smg = 172.87			// Salario minimo general
	local aniovp = `1'
	local anioenigh = 2022
}
if `1' >= 2020 & `1' < 2022 {
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.436
	local altimir = "yes"
	local SubsidioEmpleo = 49997000000 	// Presupuesto de gastos fiscales (2020)
	local udis = 6.496487003		// Promedio de valor de UDIS de enero a diciembre 2020
	local smdf = 86.88			// Unidad de medida y actualizacion (UMA)
	local smg = 123.22			// Salario minimo general
	local aniovp = `1'
	local anioenigh = 2020
}
if `1' >= 2018 & `1' < 2020 {
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.25
	local altimir = "yes"
	local SubsidioEmpleo = 50979000000 	// Presupuesto de gastos fiscales (2018)
	local udis = 6.054085			// Promedio de valor de UDIS de enero a diciembre 2018
	local smdf = 80.60			// Unidad de medida y actualizacion (UMA)
	local smg = 88.36			// Salario minimo general
	local aniovp = `1'
	local anioenigh = 2018
}
if `1' >= 2016 & `1' < 2018 {
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.38
	local altimir = "yes"
	local SubsidioEmpleo = 43707000000	// Presupuesto de gastos fiscales (2016)
	local udis = 5.4490872131		// Promedio de valor de UDIS de enero a diciembre 2016
	local smdf = 73.04			// Unidad de medida y actualizacion (UMA)
	local smg = 73.04			// Salario minimo general
	local aniovp = `1'
	local anioenigh = 2016
}
if `1' >= 2014 & `1' < 2016 {
	local enigh = "ENIGH"
	local betamin = 1			// ENIGH: 2.38
	local altimir = "yes"
	local SubsidioEmpleo = 43707000000	// Presupuesto de gastos fiscales (2016)
	local udis = 5.4490872131		// Promedio de valor de UDIS de enero a diciembre 2016
	local smdf = 73.04			// Unidad de medida y actualizacion (UMA)
	local smg = 67.29			// Salario minimo general
	local aniovp = `1'
	local anioenigh = 2014
}


** 0.0 Parametros de Cuadratura (v8.15b; CUAD-0 §4 + §4.0, la firma). Default = valor FIRMADO; ver FLAGs del header.
*    Cada entrada: nombre, valor firmado (default) y alternativas aceptadas. SIM.do §0.8 los declara; sueltos (sin SIM.do) rige el firmado. *
local cuad_params `""pensiones_en_yl off on" "ing_mixto_depurado transf_negocios off" "rentas_celda b2n b3n" "ing_mixto_ancla b3n_d422 b3n" "alq_en_capital off" "d4_relativo proxy_propiedad enigh""'
local cuad_params `"`cuad_params' "yk_ancla b2n_b3n_d4 actual" "cap4 fuera dentro" "suborrow off on" "cuotas_d614 neto actual" "oye_en_hub off on""'
* 8.16b (CUAD-1 §4 firmado; firma CUAD-1-2 §B): Cuadratura II *
local cuad_params `"`cuad_params' "consumo_ancla p3_s14 conhog" "consumo_precios comprador basicos" "cuotas_por_sector on off" "isrpm_incidencia propiedad negocios""'
local cuad_params `"`cuad_params' "isr_personas_ancla d51_s14 lif" "isras_share acotado libre" "obligacion_isrpf_ancla itan_rangos enigh" "informalidad corte probabilistica""'
local cuad_params `"`cuad_params' "ancla_formales imss lif" "iepsnp_macro divsim divciep" "ieps_relativo producto micro proxy""'
* libro27 (entregable 3; decisión de Ricardo 2026-12-24, nota en CUAD-3 §4.0): tope del factor de subreporte en el percentil 99.9 *
local cuad_params `"`cuad_params' "altimir_tope 0.999 off 0.99""'
local cuad_linea ""
local cuad_flag = 0
foreach p of local cuad_params {
	gettoken nombre valores : p
	gettoken firmado : valores
	if "${`nombre'}" == "" global `nombre' "`firmado'"
	local ok : list posof "${`nombre'}" in valores
	if `ok' == 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto(`"Households: `nombre' = "${`nombre'}" no es `=subinstr(trim("`valores'"), " ", " | ", .)'"') ref("CUAD-0 §4.0") rojo
		exit 198
	}
	local cuad_linea "`cuad_linea' `nombre'=${`nombre'}"
	if "${`nombre'}" != "`firmado'" local cuad_flag = 1
}
* 8.17.2 (CUAD-3 §4.0, decision 3): altimir_elasticidad es numerico, ε ∈ [1, 3]; firmado 1.75, la que publicó del Castillo (2023, p. 238). Decisión de
* Ricardo Cantú, 1-ene-2027; antes 1.45. Por qué: encabezado §4. 1 = Altimir uniforme (v8.17.1) *
local cuad3_eps_firmado = 1.75
if "$altimir_elasticidad" == "" global altimir_elasticidad "`cuad3_eps_firmado'"
capture confirm number $altimir_elasticidad
if _rc != 0 {
	noisily _log aviso, tipo(IMPORTANTE) texto(`"Households: altimir_elasticidad = "$altimir_elasticidad" no es un número (ε ∈ [1, 3])"') ref("CUAD-3 §4.0") rojo
	exit 198
}
if $altimir_elasticidad < 1 | $altimir_elasticidad > 3 {
	noisily _log aviso, tipo(IMPORTANTE) texto("Households: altimir_elasticidad = $altimir_elasticidad fuera de [1, 3]") ref("CUAD-3 §4.0") rojo
	exit 198
}
local cuad_linea "`cuad_linea' altimir_elasticidad=$altimir_elasticidad"
if $altimir_elasticidad != `cuad3_eps_firmado' local cuad_flag = 1
if "$cap3_particion" != "" {
	noisily _log aviso, tipo(IMPORTANTE) texto("Households: cap3_particion no existe desde v8.15b (decisión 3: honorarios y rentas íntegros, sin partición pf/PM)") ref("CUAD-0 §4.0") rojo
	exit 198
}
global cuad_params "`cuad_linea'"
if `cuad_flag' {
	noisily _log aviso, tipo(FLAG) texto("Households: algún parámetro CUAD-0/CUAD-1/CUAD-3 está fuera de su valor firmado; los números no comparan con el baseline") ref("manifest baseline") rojo
}
if "$informalidad" == "probabilistica" {
	noisily _log aviso, tipo(FLAG) texto("Households: informalidad = probabilistica no está implementada en 8.16b; se sigue con corte") ref("CUAD-1 §4.0") rojo
	global informalidad "corte"
}


** 0.1 Log-file
capture log close households
capture mkdir "${SIMROOT}/raw"
capture mkdir "${SIMROOT}/raw/temp"
capture mkdir "${SIMROOT}/raw/temp/`anioenigh'"
log using "${SIMROOT}/raw/temp/`anioenigh'/households.smcl", replace name(households)
local dir_enigh "${SIMROOT}/raw/`enigh'/`anioenigh'"


** 0.2 Bienvenida
noisily _log modulo "Households  ·  ingresos de los hogares, `enigh' `anioenigh'" ref("CUAD-0 §4; CUAD-1 §4; header §4 Decisiones")



***
**# 1. VALORES MACROS
***


** 1.1 Producto Interno Bruto
PIBDeflactor, aniovp(`anioenigh') nog

* INPC de la cuota social del ISSSTE (§6.1): junio de 1997 y el promedio de los cuatro cierres de trimestre que rigen el año de la encuesta *
use anio trimestre inpc using "${SIMROOT}/master/PIBDeflactor.dta", clear
summarize inpc if anio == 1997 & trimestre == 2, meanonly
local inpc1997 = r(mean)
local inpc1997_n = r(N)
summarize inpc if (anio == `anioenigh' - 1 & trimestre == 4) | (anio == `anioenigh' & trimestre <= 3), meanonly
local inpcsocial = r(mean)
if `inpc1997_n' != 1 | r(N) != 4 {
	noisily _log aviso, tipo(GATE) texto("Households: master/PIBDeflactor.dta no trae el INPC de junio de 1997 o el de `anioenigh'; sin él no hay cuota social del ISSSTE") rojo
	exit 459
}
* INPC de diciembre de 2022: los pesos de la tabla de la cuota social de retiro del IMSS (§6) *
summarize inpc if anio == 2022 & trimestre == 4, meanonly
local inpc2022 = r(mean)
if r(N) != 1 {
	noisily _log aviso, tipo(GATE) texto("Households: master/PIBDeflactor.dta no trae el INPC de diciembre de 2022; sin él no hay cuota social de retiro del IMSS") rojo
	exit 459
}

SCN, anio(`anioenigh') nographs
local PIBSCN = scalar(PIB)
local RemSal = scalar(RemSal)
local SSEmpleadores = scalar(SSEmpleadores)
local SSImputada = scalar(SSImputada)
local MixL = scalar(MixL)
local ImpNetProduccionL = scalar(ImpNetProduccionL)
local ImpNetProduccionK = scalar(ImpNetProduccionK)
local ImpNetProductos = scalar(ImpNet)

local ExNOpSoc = scalar(ExNOpSoc)
local ExNOpHog = scalar(ExNOpHog)
local MixKN = scalar(MixKN)
local ExNOpGob = scalar(ExNOpGob)

local ROWRem = scalar(ROWRem)
local ROWTrans = scalar(ROWTrans)
local ROWProp = scalar(ROWProp)

local ComprasN = scalar(ComprasN)
local ConCapFij = scalar(CapFij)
local ConGob = scalar(ConGob)
local DepMix = scalar(DepMix)

* v8.15b-pre (yk_ancla): celdas del sector hogares S.14 que SCN.ado deja solo si SCNHogaresS14 corrio (CSI_115 f.69 B.2n y f.95 D.4) *
capture local ExNOpHogS14 = scalar(ExNOpHogS14)
capture local RentaPropHogNeta = scalar(RentaPropHogNeta)

* v8.15b (CUAD-0 firma; E1/E3): celdas del sector hogares S.14 y de los demas sectores (tabulados CSI via SCNHogaresS14) que anclan la Tabla 1
* firmada y la identidad de sectores de §9.1. Sin ellas no hay anclas: se exige (exit 459), no se inventa. *
local faltan ""
foreach s in D1HogS14 MixNHogS14 ExBOpHog ExNOpHogS14 RentaPropHogNeta D442Hog RemesasHogS14 B5nNoFin B5nFin B5nGob B5nISFLSH ImpNetGobR RentaPropGobNeta RemRowU RowPrimNeto PIBCSI CapFijCSI B5nS1 YAHogS14 {
	capture local `s' = scalar(`s')
	if _rc != 0 local faltan "`faltan' `s'"
}
if "`faltan'" != "" {
	noisily _log aviso, tipo(FLAG) texto("Households: SCN.ado no dejó las celdas CSI`faltan' (CSI_1xx.xlsx ausentes o master/SCN.dta anterior a v8.15b); sin anclas S.14") ref("CUAD-0 §4 bis") rojo
	exit 459
}

* Alquiler imputado y rentas cobradas: las dos partes del excedente bruto de los hogares, B.2b (rentas_celda = b2n).
*   Qué hace: lee el alquiler imputado del año de la encuesta y lo resta de B.2b. Lo que queda son las rentas que cobran los hogares.
*   Qué significan los valores: AlqImpB, el alquiler imputado, es la columna excedente_bruto del archivo, que viene en millones de pesos
*     corrientes y aquí queda en pesos. RentCobB es la resta. Los dos son antes de depreciación.
*   Por qué: compartían un solo factor contra B.2n, y la encuesta capta mucho mejor el alquiler imputado que las rentas. Con un solo factor, las
*     rentas salían por debajo de lo que dicen las cuentas nacionales, y el alquiler, por encima.
*   Un año sin dato: el módulo se detiene. No se interpola ni se toma otro año.
*   Edición: el archivo y las cuentas por sector deben ser de la misma edición del INEGI; si no, la resta mezcla revisiones. Al actualizar
*     uno, hay que actualizar el otro.
*   Encuestas anteriores a 2019: B.2b cae en 2019 y el alquiler imputado no, así que la resta de esos años es el doble, en % de B.2b. El INEGI no
*     lo explica en los cuadros. No se corrige: sale un aviso con las cifras.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú del 30-dic-2026.
*   Dónde se usa: los factores de §9 y las comprobaciones de §9.1. *
if "$rentas_celda" == "b2n" {
	local alq`anioenigh' = .
	local alq2019 = .
	local b2b2019 = .
	capture confirm file "${SIMROOT}/05_scripts/alquiler-imputado-csvm.csv"
	if _rc == 0 {
		mata: _hhA = cat("${SIMROOT}/05_scripts/alquiler-imputado-csvm.csv")
		foreach y in `anioenigh' 2019 {
			mata: _hhAy = select(_hhA, substr(_hhA, 1, 5) :== "`y';")
			mata: st_local("alq`y'", rows(_hhAy) != 1 ? "." : strofreal(strtoreal(tokens(subinstr(_hhAy[1], ";", " "))[4])*1e6, "%21.0f"))
		}
		mata: mata drop _hhA _hhAy
	}
	local AlqImpB = `alq`anioenigh''
	if `AlqImpB' >= . | `ExBOpHog' >= . {
		noisily _log aviso, tipo(GATE) texto("Households: falta el alquiler imputado o B.2b de `anioenigh' (alquiler-imputado-csvm.csv); no se inventa") rojo
		exit 459
	}
	local RentCobB = `ExBOpHog' - `AlqImpB'
	if `AlqImpB' <= 0 | `RentCobB' <= 0 {
		noisily _log aviso, tipo(GATE) texto("Households: el alquiler imputado de `anioenigh' no cabe en B.2b; revisa que sean de la misma edición") rojo
		exit 459
	}
	if `anioenigh' < 2019 {
		use anio ExBOpHog using "${SIMROOT}/master/SCN.dta", clear		// aquí no hay datos en memoria que conservar
		foreach y in 2018 2019 {
			summarize ExBOpHog if anio == `y', meanonly
			local b2b`y' = r(mean)
		}
		local b2bcae = (1 - `b2b2019'/`b2b2018')*100
		local pctrent = `RentCobB'/`ExBOpHog'*100
		local pctrent19 = (1 - `alq2019'/`b2b2019')*100
		noisily _log aviso, tipo(FLAG) texto("B.2b cae `=strtrim(string(`b2bcae', "%5.1f"))' % en 2019, sin explicación; rentas: `=strtrim(string(`pctrent', "%5.1f"))' % de B.2b en `anioenigh' y `=strtrim(string(`pctrent19', "%5.1f"))' % en 2019") rojo
	}
}
local D4Hog = `RentaPropHogNeta' - cond("$cuotas_d614" == "neto", `D442Hog', 0)
* 8.17.2 (CUAD-3 §4.0, decision 2): con ing_mixto_ancla = b3n_d422 la celda de ing_mixto es B.3n + D.422 (retiros de cuasisociedades, CSI_115 f.99 R/P,
* del Castillo 2023 cuadro 69) y D.422 sale de la celda D.4 de ing_capital (vive dentro de D.42, f.97): YL + YA no cambia de total, cambia de reparto. *
capture local D422Hog = scalar(D422Hog)
if _rc != 0 {
	if "$ing_mixto_ancla" == "b3n_d422" {
		noisily _log aviso, tipo(FLAG) texto("Households: SCN.ado no dejó D422Hog (CSI_115 f.99): ing_mixto_ancla cae a b3n") ref("CUAD-3 §4.0") rojo
		global ing_mixto_ancla "b3n"
	}
	local D422Hog = 0
}
local D422m = cond("$ing_mixto_ancla" == "b3n_d422", `D422Hog', 0)
local D422ya = `D422m'*2/3
* con b3n los locales se copian como texto (no se recalculan): un `= x − 0' re-renderiza el double y movia el ultimo bit (NTA 1e-14) *
if "$ing_mixto_ancla" == "b3n_d422" {
	local MixAncla = `MixNHogS14' + `D422Hog'
	local D4Hog = `D4Hog' - `D422Hog'
}
else local MixAncla "`MixNHogS14'"
local MixRotulo = cond("$ing_mixto_ancla" == "b3n_d422", "Ingreso mixto neto + retiros de cuasisociedades", "Ingreso mixto neto")
* 8.16a: tabla vertical de anclas (_tabla_anclas.ado + catalogo 05_scripts/scn-cuentas.csv); solo cambia el log *
local scn_razon = cond("$scn_sello" == "verde", "asset raw/SCN congelado, manifest scn_vintage", "sin asset congelado: descarga en caliente")
if regexm(`"$SCN_CONGELADO_RES"', "consulta ([0-9]+-[0-9]+-[0-9]+)") {
	local scn_consulta = regexs(1)
	local scn_razon "asset raw/SCN congelado, consulta INEGI `scn_consulta'"
}
_tabla_anclas clear
_tabla_anclas add, codigo(D.1) sector(S.14) fuente("CSI_115 · f.71 R/P") valor(`D1HogS14') variable(ing_subor)
_tabla_anclas add, codigo(B.3n) sector(S.14) fuente("CSI_115 · f.70 R/P") valor(`MixNHogS14') variable(ing_mixto) nota("ancla de ing_mixto = B.3n + D.422 con ing_mixto_ancla = $ing_mixto_ancla (CUAD-3 §4.0)")
_tabla_anclas add, codigo(D.422) sector(S.14) fuente("CSI_115 · f.99 R/P") valor(`D422Hog') variable("ing_mixto | ing_capital") nota("retiros de cuasisociedades: en la celda de ing_mixto con b3n_d422, en la de D.4 con b3n")
_tabla_anclas add, codigo(B.2n) sector(S.14) fuente("CSI_115 · f.69 R/P") valor(`ExNOpHogS14') variable(ing_estim_alqu) nota("con rentas_celda = b2n, alquiler imputado y rentas cobradas, cada uno con su ancla contra B.2b; suman B.2n (§9)")
if "$rentas_celda" == "b2n" {
	_tabla_anclas add, codigo(B.2b) sector(S.14) rotulo("Excedente bruto de operación") fuente("CSI_115 · f.59 U/A") valor(`ExBOpHog') variable("(§9)")
	_tabla_anclas add, codigo(CSVM) sector(S.14) rotulo("Alquiler imputado, bruto") fuente("INEGI CSVM_5") valor(`AlqImpB') variable(ing_estim_alqu) nota("Cuenta Satélite de Vivienda, 05_scripts/alquiler-imputado-csvm.csv; antes de depreciación")
	_tabla_anclas add, codigo(B.2b) sector(S.14) rotulo("Rentas cobradas, brutas") fuente("B.2b − CSVM_5") valor(`RentCobB') variable(ing_t4_cap3) nota("la resta; antes de depreciación")
}
_tabla_anclas add, codigo(D.4) sector(S.14) fuente("CSI_115 · f.95 R/P − U/A") valor(`RentaPropHogNeta') variable(ing_capital) nota("neta = recibida − pagada; la celda que ancla es D.4 neto − D.442 con cuotas_d614 = neto")
_tabla_anclas add, codigo(D.442) sector(S.14) fuente("CSI_115 · f.103 R/P") valor(`D442Hog') variable("fuera de YA") nota("sale de YA con cuotas_d614 = $cuotas_d614")
noisily _tabla_anclas print, titulo("Anclas al SCN, sector hogares S.14, año `anioenigh'") sello("$scn_sello") razon("`scn_razon'") unidad("MXN `anioenigh'") ref("CUAD-0 §4 bis")


** 1.2 Ajustes Rentas y Servicios Profesionales
* Documento: Tributacion a ingresos por alquileres y servicios profesionales
* BID, SHCP, CIEP, 2018
local ServProf = scalar(Prof541T)
local ConsMedi = scalar(Salud6211)
local ConsDent = scalar(Salud6212)
local ConsOtro = scalar(Salud6213)
local EnfeDomi = scalar(Salud6216)

local ServProfH = scalar(ConsPriv54)
local SaludH = scalar(ConsPriv62)

local SNAAlquiler = scalar(Inmob5311)
local SNAInmobiliarias = scalar(Inmob5312)
local SNAAlojamiento = scalar(AlojT)


** 1.3 Macros: PEF
* Aportaciones al ISSSTE.
*   Qué hace: toma dos cifras del año de la encuesta, en pesos. AportISSSTE es todo lo que el ISSSTE recibe de las dependencias y demás
*     patrones; sale de 05_scripts/issste-aportaciones.csv, con su fuente y su estado. AportPEF es la parte que el Presupuesto identifica.
*   Por qué: el modelo calcula la cuota de todos los que cotizan al ISSSTE, también los de patrones que no están en el Presupuesto.
*     Contra el Presupuesto solo, el modelo salía arriba. Un año sin dato queda vacío: no se estima.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027, Ricardo Cantú. El 30-dic-2026 se habían dejado solo las del Presupuesto.
*   Dónde se usa: cuadro 3.2.1 (§6.1). AportISSSTE, en «ISSSTE» y en «Otros regímenes»; AportPEF, en una nota.
PEF, anio(`anioenigh') min(0) nographs
local AportPEF = r(Neteo_aportaciones)
local AportISSSTE = .
local issste_estado "sin dato"
local issste_fuente ""
local nissste = 0
capture confirm file "${SIMROOT}/05_scripts/issste-aportaciones.csv"
if _rc == 0 {
	mata: _hhI = cat("${SIMROOT}/05_scripts/issste-aportaciones.csv")
	mata: _hhI = select(_hhI, strpos(_hhI, "`anioenigh';total;") :== 1)
	mata: st_local("nissste", strofreal(rows(_hhI)))
	if `nissste' == 1 {
		mata: _hhI = ustrsplit(_hhI, ";")
		mata: st_local("issste_millones", _hhI[3])
		mata: st_local("issste_estado", _hhI[4])
		mata: st_local("issste_fuente", _hhI[5])
		local AportISSSTE = real("`issste_millones'")*1e6
	}
	mata: mata drop _hhI
}
if `AportISSSTE' == . noisily _log aviso, tipo(FLAG) texto("Households: sin las aportaciones que recibe el ISSSTE en `anioenigh'; el cuadro 3.2.1 sale sin esa cifra ni la de Otros regímenes") ref("05_scripts/issste-aportaciones.csv") rojo

* Cuotas y aportaciones federales del ramo 19, programa por programa.
*   Qué hace: suma el gasto del año de la encuesta, en pesos, de cada programa. Los busca por nombre y no por clave, porque las claves
*     cambian: en 2027, J011 y J012 son otra cosa.
*   Qué significan los valores: fed_sem, Seguro de Enfermedad y Maternidad (T001 en 2024); fed_iv, Seguro de Invalidez y Vida (T002);
*     fed_cs, cuota social de retiro (J012); fed_ae, aportaciones estatutarias de retiro (J011); fed_fam, salud para la familia (T003);
*     fed_sal, cuota social de salud del ISSSTE (T006); fed_ris, cuota social de retiro del ISSSTE (J022).
*   Por qué: el modelo calcula la cuota federal de los seguros y del retiro del IMSS. Antes se comparaba completa contra T001, T002, T003
*     y T006: faltaba el retiro y sobraban dos programas que ese renglón del modelo no calcula.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027, Ricardo Cantú.
*   Dónde se usa: cuadro 3.2.1 (§6.1): los dos renglones de la Federación, con FedSeg y FedRet, y su nota. *
tempname fpef
frame create `fpef'
frame `fpef' {
	quietly use anio ramo desc_pp gasto if anio == `anioenigh' & ramo == 19 using "${SIMROOT}/master/PEF.dta", clear
	quietly replace desc_pp = ustrlower(desc_pp)
	local nom_sem "seguro de enfermedad y maternidad"
	local nom_iv "seguro de invalidez y vida"
	local nom_cs "cuota social al seguro de retiro, cesant"
	local nom_ae "aportaciones estatutarias al seguro de retiro, cesant"
	local nom_fam "seguro de salud para la familia"
	local nom_sal "cuota social seguro de salud issste"
	local nom_ris "cuota social seguro de retiro issste"
	foreach k in sem iv cs ae fam sal ris {
		quietly summarize gasto if strpos(desc_pp, "`nom_`k''") == 1, meanonly
		local fed_`k' = cond(r(N) > 0, r(sum), .)
	}
}
frame drop `fpef'
local FedSeg = `fed_sem' + `fed_iv'
local FedRet = `fed_cs' + `fed_ae'
if `FedSeg' == . | `FedRet' == . noisily _log aviso, tipo(FLAG) texto("Households: falta un programa de cuotas federales del ramo 19 en `anioenigh'; el cuadro 3.2.1 sale sin esa cifra") ref("PEF.ado") rojo

PEF if divCIEP == "Educación", anio(`anioenigh') by(desc_subfuncion) min(0) nographs
local Basica = r(educacion_basica)
local Media = r(educacion_media_superio)
local Superior = r(educacion_superior)
local Adultos = r(educacion_para_adultos)

PEF, anio(`anioenigh') by(divCIEP) min(0) nographs
local PenBienestar = r(Pension_AM)
local OtrosGas = r(Otros)
local Pensiones = r(Pensiones)
local Educacion = r(Educación)
local Salud = r(Salud)

PEF if divCIEP == "Otras inversiones", anio(`anioenigh') by(entidad) min(0) nographs
local Aguas = r(Aguascalientes)
local BajaN = r(Baja_California)
local BajaS = r(Baja_California_Sur)
local Campe = r(Campeche)
local Coahu = r(Coahuila)
local Colim = r(Colima)
local Chiap = r(Chiapas)
local Chihu = r(Chihuahua)
local Ciuda = r(Ciudad_de_México)
local Duran = r(Durango)
local Guana = r(Guanajuato)
local Guerr = r(Guerrero)
local Hidal = r(Hidalgo)
local Jalis = r(Jalisco)
local Estad = r(Estado_de_México)
local Micho = r(Michoacán)
local Morel = r(Morelos)
local Nayar = r(Nayarit)
local Nuevo = r(Nuevo_León)
local Oaxac = r(Oaxaca)
local Puebl = r(Puebla)
local Quere = r(Querétaro)
local Quint = r(Quintana_Roo)
local SanLu = r(San_Luis_Potosí)
local Sinal = r(Sinaloa)
local Sonor = r(Sonora)
local Tabas = r(Tabasco)
local Tamau = r(Tamaulipas)
local Tlaxc = r(Tlaxcala)
local Verac = r(Veracruz)
local Yucat = r(Yucatán)
local Zacat = r(Zacatecas)
local InfraT = r(StatTotal)


** 1.4 Macros: LIF
LIF, anio(`anioenigh') nographs min(0) by(divCIEP)
* Por grupo LIF devuelve r() (no escalares globales); Cuotas_IMSS es un
* escalar de "Returns Extras" y sigue global. *
local ISRSalarios = r(ISR_Asa_)
local ISRFisicas = r(ISR_PF)
local ISRMorales = r(ISR_PM)
local CuotasIMSS = scalar(Cuotas_IMSS)
local IMSSpropio = r(IMSS) //-`CuotasIMSS'
local ISSSTEpropio = r(ISSSTE)
local CFEpropio = r(CFE)
local Pemexpropio = r(Pemex)
local FMP = r(FMP_Derechos)
local Mejoras = r(Contrib_de_mejora)
local Derechos = r(Derechos)
local Productos = r(Productos)
local Aprovechamientos = r(Aprovechamientos)
local OtrosTributarios = r(Otros_tributarios)
local OtrasEmpresas = r(Otras_empresas)
local ISAN = r(ISAN)
local Importaciones = r(Importaciones)
local IVA = r(IVA)
local IEPS = r(IEPS)


** 1.4b ISR por rango de ingreso declarado (8.16b, decision 9: obligacion_isrpf_ancla = itan_rangos; CUAD-1 §4, Tabla 1b) **
* master/itan-isr-rangos.dta (AccesoITAN.ado, asset raw/ITAN/itan-congelado.zip, 2019-1 en adelante): recaudacion del ISR de personas fisicas
* con (pfae) y sin (pfsae) actividad empresarial por rango de ingreso anual declarado (miles de pesos), acumulado al 4T del año ENIGH, mdp.
* Los rangos ordenan al contribuyente por su ingreso declarado; en «retenciones por sueldos y salarios» ordenan al retenedor, asi que los
* asalariados siguen anclandose por total (LIF). Sin el archivo o antes de 2019 se cae a enigh con FLAG. *
local itan_cortes "250 500 750 1000 5000 10000 20000 50000 100000 500000"
local itan_rangos `""0 ≤ 250" "250 ≤ 500" "500 ≤ 750" "750 ≤ 1,000" "1,000 ≤ 5,000" "5,000 ≤ 10,000" "10,000 ≤ 20,000" "20,000 ≤ 50,000" "50,000 ≤ 100,000" "100,000 ≤ 500,000" "Más de 500 mil""'
if "$obligacion_isrpf_ancla" == "itan_rangos" {
	capture confirm file "${SIMROOT}/master/itan-isr-rangos.dta"
	if _rc != 0 capture noisily AccesoITAN, nographs
	capture confirm file "${SIMROOT}/master/itan-isr-rangos.dta"
	if _rc != 0 | `anioenigh' < 2019 {
		noisily _log aviso, tipo(FLAG) texto("Households: sin master/itan-isr-rangos.dta o año ENIGH `anioenigh' < 2019 (ITAN por rango desde 2019-1); obligacion_isrpf_ancla cae a enigh") ref("CUAD-1 §8 ter") rojo
		global obligacion_isrpf_ancla "enigh"
	}
	else {
		tempname fitan
		frame create `fitan'
		frame `fitan' {
			use if anio == `anioenigh' & trimestre == 4 using "${SIMROOT}/master/itan-isr-rangos.dta", clear
			count
			if r(N) == 0 {
				noisily _log aviso, tipo(FLAG) texto("Households: el ITAN congelado no trae el 4T de `anioenigh'; obligacion_isrpf_ancla cae a enigh") ref("CUAD-1 §8 ter") rojo
				global obligacion_isrpf_ancla "enigh"
			}
			else {
				local r = 0
				foreach rg of local itan_rangos {
					local ++r
					summarize mdp if rango == "`rg'" & inlist(tipo, "pfae", "pfsae"), meanonly
					local ITANPF_`r' = r(sum)*1e6
				}
				summarize mdp if rango == "Resto" & inlist(tipo, "pfae", "pfsae"), meanonly
				local ITANPF_12 = r(sum)*1e6
				summarize mdp if rango == "Total" & inlist(tipo, "pfae", "pfsae"), meanonly
				local ITANPFTot = r(sum)*1e6
				summarize mdp if rango == "Total" & tipo == "pm", meanonly
				local ITANPMTot = r(sum)*1e6
				summarize mdp if rango == "Total" & inlist(tipo, "ret_ss_pm", "ret_ss_pf"), meanonly
				local ITANSalTot = r(sum)*1e6
				local itan_sello : char _dta[itan_sello]
				local itan_catalogo : char _dta[itan_catalogo_fecha]
			}
		}
		frame drop `fitan'
	}
}
if "$obligacion_isrpf_ancla" == "itan_rangos" {
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("ISR anual") flex
	noisily _log cuadro col, titulo("ITAN 4T `anioenigh'") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("LIF `anioenigh'") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro fila "Personas físicas con y sin actividad empresarial" "`ITANPFTot'" "`ISRFisicas'"
	noisily _log cuadro fila "Retenciones por salarios" "`ITANSalTot'" "`ISRSalarios'"
	noisily _log cuadro fila "Personas morales" "`ITANPMTot'" "`ISRMorales'"
	noisily _log cuadro print, titulo("ISR anual del ITAN 4T `anioenigh' vs LIF `anioenigh'") unidad("MXN `anioenigh', miles de millones") sello("`itan_sello'") razon("asset raw/ITAN/itan-congelado.zip") ref("CUAD-1 §8 ter")
	escalar mxn ITANISRPF = `ITANPFTot'
	escalar mxn ITANISRSalarios = `ITANSalTot'
	escalar mxn ITANISRPM = `ITANPMTot'
}


** 1.5 Macros: ISR
if `anioenigh' < 2018 {
	*			Inferior	Superior	CF		Tasa		
	matrix	ISR	=	(0.00,	5952.84,	0.0,		1.92	\	///	1
				5952.85,	50524.92,	114.24,		6.40	\ 	///	2
				50524.93,	88793.04,	2966.76,	10.88	\ 	///	3
				88793.05,	103218.00,	7130.88,	16.00	\ 	///	4
				103218.01,	123580.20,	9438.60,	17.92	\ 	///	5
				123580.21,	249243.48,	13087.44,	21.36	\ 	///	6
				249243.49,	392841.96,	39929.04,	23.52	\ 	///	7
				392841.97,	750000.00, 	73703.40,	30.00	\ 	///	8
				750000.01,	1000000.00,	180850.82,	32.00	\ 	///	9
				1000000.01,	3000000.00,	260850.81,	34.00	\ 	///	10
				3000000.01,	1E+14, 		940850.81,	35.00)		//	11

	*			Inferior	Superior	Subsidio
	matrix	SE	=	(0.00,	21227.52,	4884.24	\	///	1
				21227.53,	23744.40,	4881.96	\	///	2
				23744.41,	31840.56,	4318.08	\	///	3
				31840.57,	41674.08,	4123.20	\	///	4
				41674.09,	42454.44,	3723.48	\	///	5
				42454.45,	53353.80,	3581.28	\	///	6
				53353.81,	56606.16,	4250.76	\	///	7
				56606.17,	64025.04,	3898.44	\	///	8
				64025.05,	74696.04,	3535.56	\	///	9
				74696.05,	85366.80,	3042.48	\	///	10
				85366.81,	88587.96,	2611.32	\	///	11
				88587.97, 	1E+14,		0)		//	12
}
if `anioenigh' >= 2018 & `anioenigh' <= 2020 {
	*			Inferior	Superior	CF		Tasa		
	matrix	ISR	=	(0.00,	6942.20,	0.0,		1.92	\	///	1
				6942.21,	58922.16,	133.28,		6.40	\ 	///	2
				58922.17,	103550.44,	3460.01,	10.88	\ 	///	3
				103550.45,	120372.83,	8315.57,	16.00	\ 	///	4
				120372.84,	144119.23,	11007.14,	17.92	\ 	///	5
				144119.24,	290667.75,	15262.49,	21.36	\ 	///	6
				290667.76,	458132.29,	46565.26,	23.52	\ 	///	7
				458132.30,	874650.00, 	85952.92,	30.00	\ 	///	8
				874650.01,	1166200.00,	210908.23,	32.00	\ 	///	9
				1166200.01,	3498600.00,	304204.21,	34.00	\ 	///	10
				3498600.01,	1E+14, 		1097220.21,	35.00)		//	11

	*			Inferior	Superior	Subsidio
	matrix	SE	=	(0.00,		1768.96*12,	407.02*12	\	///	1
				1768.96*12+.01,	2653.38*12,	406.83*12	\	///	2
				2653.38*12+.01,	3472.84*12,	406.62*12	\	///	3
				3472.84*12+.01,	3537.87*12,	392.77*12	\	///	4
				3537.87*12+.01,	4446.15*12,	382.46*12	\	///	5
				4446.15*12+.01,	4717.18*12,	354.23*12	\	///	6
				4717.18*12+.01,	5335.42*12,	324.87*12	\	///	7
				5335.42*12+.01,	6224.67*12,	294.63*12	\	///	8
				6224.67*12+.01,	7113.90*12,	253.54*12	\	///	9
				7113.90*12+.01,	7382.33*12,	217.61*12	\	///	10
				7382.33*12+.01,	1E+14,		0)				//	11
}
if `anioenigh' >= 2022 & `anioenigh' < 2024 {
	*			Inferior	Superior	CF		Tasa		
	matrix ISR 	= 	(0.01,		7735.00,	0.0,		1.92	\	/// 1
				7735.01,	65651.07,	148.51,		6.40	\	/// 2
				65651.08,	115375.90,	3855.14,	10.88	\	/// 3
				115375.91,	134119.41,	9265.20,	16.00	\	/// 4
				134119.42,	160577.65,	12264.16,	17.92	\	/// 5
				160577.66,	323862.00,	17005.47,	21.36	\	/// 6
				323862.01,	510451.00,	51883.01,	23.52	\	/// 7
				510451.01,	974535.03,	95768.74,	30.00	\	/// 8
				974535.04,	1299380.04,	234993.95,	32.00	\	/// 9
				1299380.05,	3898140.12,	338944.34,	34.00	\	/// 10
				3898140.13,	1E+14,		1222522.76,	35.00)		//  11

	*             		Inferior	Superior	Subsidio
	matrix	SE	=	(0.00,		1768.96*12,	407.02*12	\	///	1
				1768.96*12+.01,	2653.38*12,	406.83*12	\	///	2
				2653.38*12+.01,	3472.84*12,	406.62*12	\	///	3
				3472.84*12+.01,	3537.87*12,	392.77*12	\	///	4
				3537.87*12+.01,	4446.15*12,	382.46*12	\	///	5
				4446.15*12+.01,	4717.18*12,	354.23*12	\	///	6
				4717.18*12+.01,	5335.42*12,	324.87*12	\	///	7
				5335.42*12+.01,	6224.67*12,	294.63*12	\	///	8
				6224.67*12+.01,	7113.90*12,	253.54*12	\	///	9
				7113.90*12+.01,	7382.33*12,	217.61*12	\	///	10
				7382.33*12+.01,	1E+14,		0)				//	11
}
if `anioenigh' >= 2024 {
	* Anexo 8 de la Resolución Miscelánea Fiscal para 2024 *
	*			Inferior	Superior	CF		Tasa		
	matrix ISR 	= 	(0.01,		8952.49,	0.0,		1.92	\	/// 1
				8952.50,	75984.55,	171.88,		6.40	\	/// 2
				75984.56,	133536.07,	4461.94,	10.88	\	/// 3
				133536.08,	155229.80,	10723.55,	16.00	\	/// 4
				155229.81,	185852.57,	14194.54,	17.92	\	/// 5
				185852.58,	374837.88,	19682.13,	21.36	\	/// 6
				374837.89,	590795.99,	60049.40,	23.52	\	/// 7
				590796.00,	1127926.84,	110842.74,	30.00	\	/// 8
				1127926.85,	1503902.46,	271981.99,	32.00	\	/// 9
				1503902.47,	4511707.37,	392294.17,	34.00	\	/// 10
				4511707.38,	1E+14,		1414947.85,	35.00)		//  11

	*             		Inferior	Superior	Subsidio
	matrix	SE	=	(0.00,		1768.96*12,	407.02*12	\	///	1
				1768.96*12+.01,	2653.38*12,	406.83*12	\	///	2
				2653.38*12+.01,	3472.84*12,	406.62*12	\	///	3
				3472.84*12+.01,	3537.87*12,	392.77*12	\	///	4
				3537.87*12+.01,	4446.15*12,	382.46*12	\	///	5
				4446.15*12+.01,	4717.18*12,	354.23*12	\	///	6
				4717.18*12+.01,	5335.42*12,	324.87*12	\	///	7
				5335.42*12+.01,	6224.67*12,	294.63*12	\	///	8
				6224.67*12+.01,	7113.90*12,	253.54*12	\	///	9
				7113.90*12+.01,	7382.33*12,	217.61*12	\	///	10
				7382.33*12+.01,	1E+14,		0)				//	11
}

* Comprobación de la tarifa: cada cuota fija es la suma del impuesto de los tramos anteriores, con tolerancia de 1 peso; si no, el módulo se detiene *
tempname isr_cuota
scalar `isr_cuota' = 0
forvalues j = 1/`=rowsof(ISR)' {
	if abs(ISR[`j',3] - `isr_cuota') > 1 {
		noisily _log aviso, tipo(GATE) texto("Households: tarifa del ISR `anioenigh', renglón `j': cuota fija `=strtrim(string(ISR[`j',3], "%15.2fc"))'; sus tramos anteriores suman `=strtrim(string(`isr_cuota', "%15.2fc"))'") rojo
		exit 459
	}
	scalar `isr_cuota' = `isr_cuota' + ISR[`j',4]/100*(ISR[`j',2] - ISR[`j',1])
}
noisily _log aviso, tipo(Nota) texto("Tarifa del ISR `anioenigh': las `=rowsof(ISR)' cuotas fijas son la suma de sus tramos anteriores, a 1 peso") ref("Households §1.5")


** 1.6 Micro 1. ENIGH. Gastos
capture confirm file "${SIMROOT}/master/`anioenigh'/deducciones.dta"
if _rc != 0 {
	noisily run "${SIMROOT}/01_modulos/Expenditure.do" `anioenigh'
}



***
**# 2. IDENTIFICAR INGRESOS CONFORME A LA LEY
***
* TITULO II. DE LAS PERSONAS MORALES *
*	2.1 Capitulo VIII. 	REGIMEN DE ACTIVIDADES AGRICOLAS, GANADERAS, SILVICOLAS Y PESQUERAS *
* TITULO IV. DE LAS PERSONAS FISICAS *
*	2.2 Capitulo I. 	DE LOS INGRESOS POR SALARIOS Y EN GENERAL POR LA PRESTACION DE UN SERVICIO PERSONAL SUBORDINADO *
*	2.3 Capitulo II. 	DE LOS INGRESOS POR ACTIVIDADES EMPRESARIALES Y PROFESIONALES *
*	2.4 Capitulo III.	DE LOS INGRESOS POR ARRENDAMIENTO Y EN GENERAL POR OTORGAR EL USO O GOCE TEMPORAL DE BIENES INMUEBLES *
*	2.5 Capitulo IV. 	DE LOS INGRESOS POR ENAJENACION DE BIENES *
*	2.6 Capitulo V. 	DE LOS INGRESOS POR ADQUISICION DE BIENES *
*	2.7 Capitulo VI. 	DE LOS INGRESOS POR INTERESES *
*	2.8 Capitulo VII.	DE LOS INGRESOS POR LA OBTENCION DE PREMIOS *
*	2.9 Capitulo VIII.	DE LOS INGRESOS POR DIVIDENDOS Y EN GENERAL POR LAS GANANCIAS DISTRIBUIDAS POR PERSONAS MORALES *
*	2.10 Capitulo IX. 	DE LOS DEMAS INGRESOS QUE OBTENGAN LAS PERSONAS FISICAS *
use "`dir_enigh'/ingresos.dta", clear
merge m:1 (folioviv foliohog numren) using "`dir_enigh'/poblacion.dta", nogen keep(matched)
merge m:1 (folioviv foliohog) using "`dir_enigh'/concentrado.dta", nogen keepusing(estim_alqu factor)

* Limpiar *
replace numren = "01" if numren == ""
foreach k of varlist ing_*  {
	replace `k' = 0 if `k' == .
}

* Comprobación: el ingreso trimestral de la encuesta contra el que publica el INEGI *
*   Qué hace: suma ing_tri por concepto, ponderado, lo divide entre los hogares y lo compara con el promedio trimestral publicado, que
*     viene redondeado a pesos. Si un concepto difiere, el módulo se detiene. No cambia ninguna variable ni el orden de la base.
*   Qué significan los valores: pesos por trimestre y por hogar, del año de la encuesta. Las cifras del INEGI, las claves de cada concepto y
*     su fuente están en 05_scripts/enigh-ingreso-publicado.csv. Solo van los conceptos que salen completos de ing_tri: quedan
*     fuera el trabajo subordinado y las transferencias en especie, y el alquiler imputado. Un año sin cifras no se comprueba.
*   Por qué: confirma que ing_tri viene en pesos por trimestre, que es lo que justifica el 4 de abajo.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; la pidió Ricardo Cantú el 29-dic-2026.
*   Dónde se usa: solo aquí; el resultado queda en el log. *
local npub = 0
capture confirm file "${SIMROOT}/05_scripts/enigh-ingreso-publicado.csv"
if _rc == 0 {
	mata: _hhP = cat("${SIMROOT}/05_scripts/enigh-ingreso-publicado.csv")
	mata: _hhP = select(_hhP, substr(_hhP, 1, 5) :== "`anioenigh';")
	mata: st_local("npub", strofreal(rows(_hhP)))
}
if `npub' == 0 {
	noisily _log aviso, tipo(Nota) texto("Households: sin cifras del INEGI de `anioenigh'; no se comprueba ing_tri") ref("Households §2")
}
else {
	tempname fhog
	frame create `fhog'
	frame `fhog' {
		use factor using "`dir_enigh'/concentrado.dta", clear
		summarize factor, meanonly
		local hogares = r(sum)
	}
	frame drop `fhog'
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("ENIGH, ing_tri") fmt(%12.2fc)
	noisily _log cuadro col, titulo("INEGI, publicado") fmt(%12.0fc)
	noisily _log cuadro col, titulo("Diferencia") fmt(%9.2f)
	local pub_mal ""
	forvalues p = 1/`npub' {
		mata: st_local("pub_c", tokens(_hhP[`p'], ";")[3])
		mata: st_local("pub_k", tokens(_hhP[`p'], ";")[5])
		mata: st_local("pub_v", tokens(_hhP[`p'], ";")[7])
		summarize ing_tri [aw=factor] if strpos("`pub_k'", clave) > 0, meanonly
		local pub_m = r(sum)/`hogares'
		noisily _log cuadro fila "`pub_c'" "`pub_m'" "`pub_v'" "`=`pub_m' - `pub_v''"
		if !(abs(`pub_m' - `pub_v') <= 0.51) local pub_mal "`pub_mal' `pub_c';"
	}
	mata: mata drop _hhP
	noisily _log cuadro print, titulo("Ingreso trimestral por hogar, ENIGH `anioenigh', contra el publicado") unidad("MXN `anioenigh' por trimestre") ref("Households §2")
	if "`pub_mal'" != "" {
		noisily _log aviso, tipo(GATE) texto("Households: ing_tri no da el promedio trimestral que publica el INEGI:`pub_mal'") rojo
		exit 459
	}
}

* Del trimestre al año *
*   Qué hace: lleva cada ingreso de la encuesta al año. ing_tri viene en pesos por trimestre y un año son cuatro trimestres.
*   Por qué: antes multiplicaba por 4.3333, que es el número de semanas de un mes, y el ingreso anual salía 8.3 % arriba. El gasto ya se
*     llevaba al año por 4 (Expenditure.do §2.2 y NTA.do §2.2).
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; decisión de Ricardo Cantú del 29-dic-2026.
*   Dónde se usa: en todas las ing_* de §2. NTA.do §2.1 y PensionNTA.ado §2 hacen la misma cuenta con los programas que aquí no se leen. *
g ing_anual = ing_tri*4
egen double ing_unico = rsum(ing_1 ing_2 ing_3 ing_4 ing_5 ing_6)

* Alquiler imputado: del trimestre al año, y dividir entre miembros del hogar para evitar duplicación *
*   Qué hace: lleva al año el alquiler que el hogar pagaría por la vivienda que no renta (estim_alqu de concentrado.dta) y lo divide entre
*     las filas del hogar. estim_alqu viene en pesos por trimestre, como ing_tri, y un año son cuatro trimestres.
*   Por qué: entraba por trimestre y se sumaba con ingresos ya anuales en dos lugares: ing_d4_rel (§4.4), que reparte la renta de la
*     propiedad y el ISR de personas morales, y el ancla del excedente de operación (§9), que entonces compartía con las rentas cobradas
*     (ing_t4_cap3). Pesaba la cuarta parte. Que es trimestral se comprueba en concentrado.dta: es sumando de ing_cor, cuyo promedio por hogar es el
*     ingreso corriente trimestral que publica el INEGI.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; decisión de Ricardo Cantú del 29-dic-2026: lo trimestral de la ENIGH va al año por 4.
*   Dónde se usa: ing_estim_alqu entra a ing_d4_rel (§4.4), al cuadro 3.2.0 (§4.7), a su propia ancla (§9) y a Yk (§12). NTA.do y
*     TasasEfectivasMicro.ado la leen de households.dta, ya anclada. *
tempvar miembros_hogar
bysort folioviv foliohog: g `miembros_hogar' = _N
rename estim_alqu ing_estim_alqu
replace ing_estim_alqu = ing_estim_alqu*4/`miembros_hogar'

* Tipo de trabajo *
g id_trabajo = "1" if clave >= "P001" & clave <= "P013"				// Ingresos del trabajo principal
replace id_trabajo = "2" if clave >= "P014" & clave <= "P020"			// Ingresos del trabajo secundario
replace id_trabajo = "0" if id_trabajo == ""					// Ingresos ajenos al trabajo


** 2.1 Titulo II. De las Personas Morales
* Capitulo I. DISPOSICIONES GENERALES
/* Artículo 7. Cuando en esta Ley se haga mención a persona moral, se entienden comprendidas, entre
otras, las sociedades mercantiles, los organismos descentralizados que realicen preponderantemente
actividades empresariales, las instituciones de crédito, las sociedades y asociaciones civiles y la
asociación en participación cuando a través de ella se realicen actividades empresariales en México. */

* a. Actividades empresariales *
g ing_empre = 0
replace ing_empre = ing_anual if clave == "P068" | clave == "P069" | clave == "P070" ///
	| clave == "P075" | clave == "P076" | clave == "P077"
egen double ing_t2_cap1 = rsum(ing_empre)


* Capitulo VIII. REGIMEN DE ACTIVIDADES AGRICOLAS, GANADERAS, SILVICOLAS Y PESQUERAS
/*Artículo 74. Deberan cumplir con sus obligaciones fiscales en materia del impuesto sobre la renta conforme 
al regimen establecido en el presente Capitulo, los siguientes contribuyentes:

III. Las personas fisicas que se dediquen exclusivamente a actividades agricolas, ganaderas, silvicolas o pesqueras. */

* b. Agricultura *
g ing_agri = ing_anual if clave == "P071" | clave == "P072" | clave == "P073" | clave == "P074" ///
	| clave == "P078" | clave == "P079" | clave == "P080" | clave == "P081"
egen double ing_t2_cap8 = rsum(ing_agri)


** 2.2 Titulo IV De las Personas Fisicas
* Capitulo I. DE LOS INGRESOS POR SALARIOS Y EN GENERAL POR LA PRESTACION DE UN SERVICIO PERSONAL SUBORDINADO
* c. Sueldos, Salarios o Jornal *

g ing_ss = ing_anual if clave == "P001" | clave == "P011" | clave == "P006" | clave == "P014" | clave == "P018"
g p001 = ing_anual if clave == "P001"
g p011 = ing_anual if clave == "P011"
g p014 = ing_anual if clave == "P014"
g p018 = ing_anual if clave == "P018"

* d. Destajo *
g ing_desta = ing_anual if clave == "P002"

* e. Comisiones y Propinas *
g ing_prop = ing_anual if clave == "P003"

* f. Horas extras *
g ing_horas = ing_anual if clave == "P004"

* g. Incentivos, gratificaciones o premios *
g ing_grati = ing_anual if clave == "P005"

* h. Primas vacacionales y otras prestaciones en efectivo *
g ing_prima = ing_anual if clave == "P007"

* i. Reparto de utilidades *
g ing_util = ing_anual if clave == "P008" | clave == "P015"

* j. Aguinaldo *
g ing_agui = ing_anual if clave == "P009" | clave == "P016"

* k. Indemnizaciones *
g jubilacion = act_pnea1 == "2"
g ing_indemn = ing_anual if clave == "P035" | (clave == "P032" & jubilacion == 0)

* l. Indemnizaciones 2 *
g ing_indemn2 = ing_anual if clave == "P036"

* m. Indeminizaciones 3 *
g ing_indemn3 = ing_anual if clave == "P034"

* n. Jubilaciones y ahorros *
g ing_jubila = ing_anual if clave == "P032" & jubilacion == 1

* TOTAL *
* v8.15b-pre (CUAD-0 §4; FLAG pensiones_en_yl): "on" (default, v8.14.0) mete ing_jubila a ing_t4_cap1 y por ahi a ing_subor y Yl;
* "off" las deja fuera (D.62: transferencia, no ingreso laboral). ing_jubila sigue existiendo para PerfilesSim.do y NTA.do. *
if "$pensiones_en_yl" == "on" {
	egen double ing_t4_cap1 = rsum(ing_ss ing_desta ing_prop ing_horas ing_grati ing_prima ing_util ing_agui ing_indemn ing_indemn2 ing_indemn3 ing_jubila)
}
else {
	egen double ing_t4_cap1 = rsum(ing_ss ing_desta ing_prop ing_horas ing_grati ing_prima ing_util ing_agui ing_indemn ing_indemn2 ing_indemn3)
}


** 2.3 Capitulo II. DE LOS INGRESOS POR ACTIVIDADES EMPRESARIALES Y PROFESIONALES
* p. Honorarios *
g ing_honor = 0
replace ing_honor = ing_anual if clave == "P012" | clave == "P013" ///
	| clave == "P019" | clave == "P020" | clave == "P021" | clave == "P022" ///
	| clave == "P049"

* TOTAL *
egen double ing_t4_cap2 = rsum(ing_honor)


** 2.4 Capitulo III. DE LOS INGRESOS POR ARRENDAMIENTO Y EN GENERAL POR OTORGAR EL USO O GOCE TEMPORAL DE BIENES INMUEBLES
* q. Renta de bienes inmuebles *
g ing_rent = ing_anual if clave == "P023" | clave == "P024" | clave == "P025" | clave == "P031"

* TOTAL *
egen double ing_t4_cap3 = rsum(ing_rent)


** 2.5 Capitulo IV. DE LOS INGRESOS POR ENAJENACION DE BIENES
* r. Enajenaciones diversas *
g ing_enaje = ing_anual if clave == "P054" | clave == "P055" | clave == "P056" | clave == "P060"

* s. Enajenacion casa habitacion *
g ing_enajecasa = ing_anual if clave == "P059"

* t. Enajenacion de bienes muebles *
g ing_enajem = ing_anual if clave == "P061" | clave == "P062" | clave == "P063"

* TOTAL *
egen double ing_t4_cap4 = rsum(ing_enajecasa ing_enajem ing_enaje) // 3


** 2.6 Capitulo V. DE LOS INGRESOS POR ADQUISICION DE BIENES
* u. Donaciones *
g ing_dona = ing_anual if clave == "P039" | clave == "P040"

* TOTAL *
egen double ing_t4_cap5 = rsum(ing_dona)


** 2.7 Capitulo VI. DE LOS INGRESOS POR INTERESES
* v. Intereses *
g ing_intereses = ing_anual if clave == "P026" | clave == "P027" | clave == "P028" | clave == "P029"

* TOTAL *
egen double ing_t4_cap6 = rsum(ing_intereses)


** 2.8 Capitulo VII. DE LOS INGRESOS POR LA OBTENCION DE PREMIOS
* w. Loterias *
g ing_loter = ing_anual if clave == "P058"

* TOTAL *
egen double ing_t4_cap7 = rsum(ing_loter)


** 2.9 Capitulo VIII. DE LOS INGRESOS POR DIVIDENDOS Y EN GENERAL POR LAS GANANCIAS DISBRIBUIDAS POR PERSONAS MORALES
* x. Acciones *
g ing_acc = ing_anual if clave == "P050"

* TOTAL *
egen double ing_t4_cap8 = rsum(ing_acc)


** 2.10 Capitulo IX. DE LOS DEMAS INGRESOS QUE OBTENGAN LAS PERSONAS FISICIAS
* y. Derechos de autor *
g ing_autor = ing_anual if clave == "P030"

* z. Remesas *
g ing_remesas = ing_anual if clave == "P033" | clave == "P041"

* aa. Ingreso por trabajo de menores de 12 anios *
g ing_trabmenor = ing_anual if clave == "P067"

* ab. Ingreso por prestamos *
g ing_prest = ing_anual if clave == "P052" | clave == "P053" | clave == "P064"

* ac. Ingreso por otras percepciones de capital *
g ing_otrocap = ing_anual if clave == "P066"

* ad. Retiros de ahorro o seguro de vida *
g ing_ahorro = ing_anual if clave == "P051" | clave == "P065"

* ae. Prestaciones de Seguridad Social y Prevision Social *
g ing_benef = ing_anual if clave == "P037" | clave == "P038" | (clave >= "P042" & clave <= "P048")

* af. Herencias o Legados *
g ing_heren = ing_anual if clave == "P057"

* ag. PAM *
if `anioenigh' >= 2020 {
	g ing_PAM = ing_anual if clave == "P104" | clave == "P105"
}
else {
	g ing_PAM = ing_anual if clave == "P044" | clave == "P045"
}

* TOTAL *
egen double ing_t4_cap9 = rsum(ing_autor ing_remesas ing_trabmenor ing_prest ing_otrocap ing_ahorro ing_benef ing_heren)



***
**# 3. IDENTIFY EXEMPTIONS
***
* v8.14 (REPRO-FIX, FLAG del ultimo bit): el merge m:1 de la l. 341 reordena las lineas de ingreso de una misma persona
* con el RNG de sort y collapse (sum) las acumula en ese orden; con la llave unica el orden (y la suma en punto
* flotante) ya no depende del camino de la corrida (dos caminos -> 11 JSON byte-identicos). *
sort folioviv foliohog numren id_trabajo clave
collapse (sum) ing_* p0* (max) jubilado=jubilacion factor, by(folioviv foliohog numren id_trabajo)
sort folioviv foliohog numren id_trabajo

* Ingreso con el que se decide quién se dedica solo al campo *
*   Qué hace: suma, concepto por concepto, el ingreso contra el que se compara el agrícola. Si el agrícola pasa de 90 % de esta suma, la
*     persona cuenta como exclusivamente agrícola (agri, §3.1) y su exención llega a 423 UMA anuales; si no, a 40.
*   Por qué: se armaba con el rango ing_agri - ing_autor, que en el orden de la base incluye también los nueve subtotales (ing_t2_cap8 e
*     ing_t4_cap1 a ing_t4_cap8). Todo entraba dos veces, y a quien solo tenía ingreso agrícola le salía 50 %. Además restaba ing_benef, que
*     está fuera del rango: los únicos que pasaban de 90 % eran quienes recibían esos beneficios.
*   Qué queda fuera: los donativos (ing_dona) y los beneficios sociales (ing_benef), que ya se querían excluir, y lo que el rango no cubría:
*     los negocios no agrícolas (ing_empre) y los demás ingresos del capítulo IX. Límite declarado: la base está aquí por persona y tipo de
*     trabajo (id_trabajo), y el ingreso agrícola va en un renglón aparte del salario; el salario de la misma persona no entra en la cuenta.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; revisión pedida y aprobada por Ricardo Cantú.
*   Dónde se usa: solo en agri (§3.1), que decide el tope de exen_agri. *
egen double ing_exclusivo = rsum(ing_agri ing_ss ing_desta ing_prop ing_horas ing_grati ing_prima ing_util ing_agui ///
	ing_indemn ing_indemn2 ing_indemn3 ing_jubila ing_honor ing_rent ing_enaje ing_enajecasa ing_enajem ing_intereses ///
	ing_loter ing_acc ing_autor)


** 3.1 Titulo II. De las Personas Morales
** Capitulo I. REGIMEN DE ACTIVIDADES AGRICOLAS, GANADERAS, SILVICOLAS Y PESQUERAS
* a. Actividades empresariales *
g exen_empre = min(0,ing_empre)

* TOTAL *
egen double exen_t2_cap1 = rsum(exen_empre)


** Capitulo VIII. REGIMEN DE ACTIVIDADES AGRICOLAS, GANADERAS, SILVICOLAS Y PESQUERAS
/* Art. 74. Deberan cumplir con sus obligaciones fiscales en materia del impuesto sobre la renta conforme 
al regimen establecido en el presente Capitulo, los siguientes contribuyentes:

III. Las personas fisicas que se dediquen exclusivamente a actividades agricolas, ganaderas, silvicolas o pesqueras.

(...)

II. Para calcular y enterar el impuesto del ejercicio de cada uno de sus integrantes, determinaran la utilidad 
gravable del ejercicio aplicado al efecto de lo dispuesto en el articulo 109 de esta Ley. A la utilidad gravable 
determinada en los terminos de esta fraccion, se le aplicara la tarifa del articulo 152 de esta Ley, tratandose de 
personas fisicas, o la tasa establecida en el articulo 9 de la misma, tratandose de personas morales. 

(...)

En el caso de las personas fisicas, no pagaran el impuesto sobre la renta por los ingresos provenientes de dichas 
actividades hasta por un monto, en el ejercicio, de 40 veces el salario minimo general correspondiente al area 
geografica del contribuyente, elevado al anio.

(...)

Tratandose de personas fisicas y morales que se dediquen exclusivamente a las actividades agricolas, ganaderas, 
silvicolas o pesqueras, cuyos ingresos en el ejercicio excedan de 20 o 40 veces el salario minimo general del area 
geografica del contribuyente elevado al anio, segun corresponda, pero sean inferiores de 423 veces el salario minimo 
general del area geografica del contribuyente elevado al anio, les sera aplicable lo dispuesto en el parrafo anterior, 
por el excedente se pagara el impuesto en los terminos de septimo parrafo de este articulo, reduciendose el impuesto 
determinado conforme a la fraccion II de dicho parrafo, en un 40% tratandose de personas fisicas y en un 30% para 
personas morales. 

(...) 

Las personas fisicas y morales que se dediquen exclusivamente a las actividades agricolas, ganaderas, silvicolas o 
pesqueras, cuyos ingresos en el ejercicio rebasen los montos senialados en el decimo segundo parrafo, les sera aplicable 
la exencion prevista en el decimo primer parrafo de este articulo, por el excedente, se pagara el impuesto en los 
terminos del septimo parrafo de este articulo y sera aplicable la reduccion a que se refiere el decimo segundo
parrafo de este articulo hasta por los montos en el establecidos.*/

* b. Agricultura *
g agri = ing_agri/ing_exclusivo > .9 & ing_agri > 0			// Dummy exclusivamente agricola
g exen_agri = min(40*`smdf'*360,ing_agri) if agri == 0		// General
replace exen_agri = min(423*`smdf'*360,ing_agri) if agri == 1		// Exclusivamente agricola

* TOTAL *
egen double exen_t2_cap8 = rsum(exen_agri)


** 3.2 Titulo IV De las Personas Fisicas
* Capitulo I. DE LOS INGRESOS POR SALARIOS Y EN GENERAL POR LA PRESTACION DE UN SERVICIO PERSONAL SUBORDINADO **
/* Articulo 94. Se consideran ingresos por la prestacion de un servicio personal subordinado, los salarios y demas 
prestaciones que deriven de una relacion laboral, incluyendo la participacion de los trabajadores en las utilidades 
de las empresas y las prestaciones percibidas como consecuencia de la terminacion de la relacion laboral. (...) */

* c. Sueldos, Salarios o Jornal *
g exen_ss = min(0,ing_ss)

* d. Destajo *
g exen_desta = min(0,ing_desta)

* e. Comisiones y Propinas *
g exen_prop = min(0,ing_prop)

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos:
I. Las prestaciones distintas del salario que reciban los trabajadores del salario minimo general para una
o varias areas geograficas, calculadas sobre la base de dicho salario, cuando no excedan de los minimos 
senialados por la legislacion laboral, asi como las remuneraciones por by de tiempo extraordinario
o de prestacion de servicios que se realicen en los dias de descanso sin disfrutar de otros en
sustitucion, hasta el limite establecido en la legislacion laboral, que perciban dichos trabajadores.
Tratandose de los demas trabajadores, el 50% de las remuneraciones por by de tiempo 
extraordinario o de la prestacion de servicios que se realice en los dias de descanso sin disfrutar
de otros en sustitucion, que no exceda el limite previsto en la legislacion laboral y sin que esta
exencion exceda del equivalente de cinco veces el salario minimo general del area geografica del trabajador
por cada semana de servicios. 

II. Por el excedente de las prestaciones exceptuadas del pago del impuesto a que se refiere la fraccion
anterior, se pagara el impuesto en los terminos de este Titulo*/

* f. Horas extras *
g tsm = p001/360/`smg' if p001 > 0
g exen_horas = min(.5*ing_horas,5*`smdf'*52,ing_horas)
replace exen_horas = ing_horas if tsm <= 1

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XIV. Las gratificaciones que reciban los trabajadores de sus patrones, durante un anio de calendario, 
hasta el equivalente del salario minimo general del area geografica del trabajador elevado a 30 dias,
cuando dichas gratificaciones se otorguen en forma general; asi como las primas vacacionales que 
otorguen los patrones durante el anio de calendario a sus trabajadores en forma general y la participacion
de los trabajadores en las utilidades de las empresas, hasta por el equivalente a 15 dias de salario
general del area geografica del trabajador, por cada uno de los bys senialados. Tratandose de primas 
dominicales hasta por el equivalente de un salario minimo general del area geografica del trabajador por 
cada domingo que se labore.

XV. Por el excedente de los ingresos a que se refiere la fraccion anterior se pagara el impuesto
en los terminos de este Titulo.*/

* g. Incentivos, gratificaciones o premios *
g exen_grati = min(30*`smdf',ing_grati)

* h. Primas vacacionales y otras prestaciones en efectivo *
g exen_prima = min(15*`smdf',ing_prima)

* i. Reparto de utilidades *
g exen_util = min(15*`smdf',ing_util)

* j. Aguinaldo *
g exen_agui = min(30*`smdf',ing_agui)

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
III. Las indemnizaciones por riesgos de trabajo o enfermedades, que se concedan de acuerdo con las leyes, por 
contratos colectivos de trabajo o por contratos Ley. */

* k. Indemnizaciones *
g exen_indemn = ing_indemn

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XIII. Los que obtengan las personas que han estado sujetas a una relacion laboral en el momento de su separacion, 
por by de primas de antiguedad, retiro e indemnizaciones u otros pagos, asi como los obtenidos con cargo a 
la subcuenta del seguro de retiro o a la subcuenta de retiro, cestania en edad avanada y vejez, previstas en la 
Ley del Seguro Social y los que obtengan los trabajadores al servicio del Estado con cargo a la cuenta individual 
del sistema de ahorro para el retiro, prevista en la Ley del Instituto de Seguridad y Servicios Sociales de los 
Trabajadores del Estado, hasta por el equivalente a noventa veces el salario minimo general del area geografica 
del contribuyente por cada anio de servicio o de contribucion en el caso de la subcuenta del seguro de retiro, de 
la subcuenta de retiro, cestania en edad avanzada y vejez o de la cuenta individual del sistema de ahorro para el 
retiro (...) Toda fraccion de mas de seis meses se considerara un anio completo. Por el excedente se pagara el 
impuesto en los terminos de este Titulo.

Articulo 95. Cuando se obtengan ingresos por by de primas de antiguedad, retiro e indemnizaciones u otros 
pagos, por separacion, se calculara el impuesto anual, conforme a las siguientes reglas:

I. Del total de percepciones por este by, se separara una cantidad igual a la del ultimo sueldo mensual ordinario, 
la cual se sumara a los demas ingresos por los que se deba pagar el impuesto en el anio de calendario de que se trate 
y se calculara, en los terminos de este Titulo, el impuesto correspondiente a dichos ingresos. Cuando el total de las 
percepciones sean inferiores al ultimo sueldo mensual ordinario, estas se sumaran en su totalidad a los demas ingresos 
por los que se deba pagar el impuesto y no se aplicara la fraccion II de este articulo.

II. Al total de percepciones por este by se restara una cantidad igual a la del ultimo sueldo mensual ordinario y 
al resultado se le aplicara la tasa que correspondio al impuesto que seniala la fraccion anterior. El impuesto que 
resulte se sumara al calculado conforme a la fraccion que antecede.

La tasa a que se refiere la fraccion II que antecede se calculara dividiendo el impuesto senialado en la fraccion I 
anterior entre la cantidad a la cual se le aplico la tarifa del articulo 152 de esta Ley; el cociente asi obtenido 
se multiplica por cien y el producto se expresa en por ciento. */

* l. Indemnizaciones 2 *
egen double salario = sum(p001), by(folioviv foliohog numren)
g exen_indemn2 = min(90*`smdf'*round(ing_indemn2/salario,1),ing_indemn2)
replace exen_indemn2 = exen_indemn2 - salario/12 if exen_indemn2 - salario/12 > 0

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XXV. Las indemnizaciones por danios que no excedan al valor de mercado del bien de que se trate. Por el excedente 
se pagara el impuesto en los terminos de este Titulo. */

* m. Indemnizaciones 3 *
g exen_indemn3 = ing_indemn3

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
IV. Las jubilaciones, pensiones, haberes de retiro, asi como las pensiones vitalicias u otras formas de retiro, 
provenientes de la subcuenta del seguro de retiro o de la subcuenta de retiro, cesantia en edad avanzada y vejez, 
previstas en la Ley del Seguro Social y las provenientes de la cuenta individual del sistema de ahorro para el 
retiro prevista en la Ley del Instituto de Seguridad y Servicios Sociales de los Trabajadores del Estado, en los 
casos de invalidez, incapacidad, cesantia, vejez, retiro y muerte, cuyo monto diario no exceda de quince veces el 
salario minimo general del area geografica del contribuyente, y el beneficio previsto en la Ley de Pension Universal. 
Por el excedente se pagara el impuesto en los terminos de este Titulo.

V. Para aplicar la exencion sobre los bys a que se refiere la fraccion anterior, se debera consdierar la 
totalidad de las pensiones y de los haberes de retiro pagados al trabajador a que se refiere la misma, independientemente 
de quien los pague. Sobre el excedente se debera efectuar la retencion en los terminos que al efecto establezca el 
Reglamento de esta Ley.*/

* n. Jubilaciones y ahorros *
g exen_jubila = min(15*`smdf'*360,ing_jubila) if jubilado == 1

* TOTAL *
* v8.15b-pre (pensiones_en_yl): la exencion de pensiones sale con el ingreso cuando las pensiones quedan fuera de ing_t4_cap1 *
if "$pensiones_en_yl" == "on" {
	egen double exen_t4_cap1 = rsum(exen_ss exen_desta exen_prop exen_horas exen_grati exen_prima exen_agui exen_util ///
		exen_indemn exen_indemn2 exen_jubila)
}
else {
	egen double exen_t4_cap1 = rsum(exen_ss exen_desta exen_prop exen_horas exen_grati exen_prima exen_agui exen_util ///
		exen_indemn exen_indemn2)
}


** 3.3 Capitulo II. DE LOS INGRESOS POR ACTIVIDADES EMPRESARIALES Y PROFESIONALES
/* Articulo 100. (...)
Para efectos de este Capitulo se consideran:
	I. Ingresos por actividades empresariales, los provenientes de la realizacion de actividades comerciales, 
	industriales, agricolas, ganaderas, de pesca o silvicolas.
	II. Ingresos por la prestacion de un servicio profesional, las remuneraciones que deriven de un servicio 
	personal independiente y cuyos ingresos no esten considerados en el Capitulo I de este Titulo. 

Articulo 109. Los contribuyentes a que se refiere esta Seccion, deberan calcular el impuesto del ejercicio a su 
cargo en los terminos del articulo 152 de esta Ley. (...) */

* s. Honorarios *
g exen_honor = min(0.634768962*ing_honor,ing_honor)
egen double exen_t4_cap2 = rsum(exen_honor)



** 3.4 Capitulo III. DE LOS INGRESOS POR ARRENDAMIENTO Y EN GENERAL POR OTORGAR EL USO O GOCE TEMPORAL DE BIENES INMUEBLES
/* Articulo 115. Las personas que obtengan ingresos por bys a que se refiere este Capitulo, podran efectuar 
las siguientes deducciones:

(...)

(Segundo Parrafo) Los contribuyentes que otorguen el uso o goce temporal de bienes inmuebles podran optar por deducir 
el 35% de los ingresos a que se refiere este Capitulo, en substitutcion de las deducciones a que este articulo se 
refiere. Quienes ejercen esta opcion podran deducir, ademas, el monto de las erogaciones por by del impuesto 
predial de dichos inmuebles correspondiente al anio de calendario o al periodo durante el cual se obtuvieron los 
ingresos en el ejercicio segun corresponda.*/

* t. Rentas de bienes inmuebles *
g exen_rent = .35*ing_rent+.02*ing_rent

* TOTAL *
egen double exen_t4_cap3 = rsum(exen_rent)


** 3.5 Capitulo IV. DE LOS INGRESOS POR ENAJENACION DE BIENES
/* Articulo 120. Las personas que obtengan ingresos por enajenacion de bienes, podran efectuar las deducciones a 
que se refiere el articulo 121 de esta Ley; con la ganancia asi determinada se calculara el impuesto anual como sigue:

I. La ganancia se dividira entre el numero de anios transcurrido entre la fecha de adquisicion y la enajenacion, 
sin exceder de 20 anios.
II. El resultado que se obtenga conforme a la fraccion anterior, sera la parte de la ganancia que se sumara a los 
demas ingresos acumulables del anio de calendario de que se trate y se calculara, en los terminos de este Titulo, el 
impuesto correspondiente a los ingresos acumulables.
III. La parte de la ganancia no acumulable se multiplicara por la tasa de impuesto que se obtenga conforme al siguiente 
parrafo. El impuesto que resulte se sumara al calculado conforme a la fraccion que antecede.

El contribuyente podra optar por calcular la tasa a que se refiere el parrafo que antecede, conforme a lo dispuesto en 
cualquiera de los dos incisos siguientes:
a) Se aplicara la tarifa que resulte conforme al articulo 152 de esta Ley a la totalidad de los ingresos acumulable 
obtenidos en el anio en que se realizo la enajenacion, disminuidos por las deduccones autorizada por la propia Ley, 
excepto las establecidas en las fracciones I, II y III del articulo 151 de la misma. El resultado asi obtenido se 
dividira entre la cantidad a la que se aplico la tarifa y el cociente sera la tasa. */

* u. Enajenacion de bienes *
g exen_enaje = min(0,ing_enaje)

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XIX. Los derivados de la enajenacion de:
a) La casa habitacion del contribuyente, siempre que el monto de la contraprestacion obtenida no exceda de 
setecientas mil unidades de inversion y (...)

Por el excedente se determinara la ganancia y se calcularan el impuesto anual y el pago provisional en los terminos 
del Capitulo IV de este Titulo, considerando las deducciones en la proporcion que resulte de dividir el excedente 
entre el monto de la contraprestacion obtenida. (...) 

La exencion prevista en este inciso sera aplicable siempre que durante los cinco anios inmediatos anteriores a la 
fecha de enajenacion de que se trate el contribuyente no hubiere enajenado otra casa habitacion por la que hubiera 
obtenido la exencion prevista en este inciso (...) 

El limite establecido en el primer parrafo de este inciso no sera aplicable cuando el enajenante demuestre haber 
residido en su casa habitacion durante los cinco anios inmediatos anteriores a la fecha de su enajenacion */

* v. Enajenacion casa habitacion *
local limudis = 700000
g exen_enajecasa = min(`limudis'*`udis',ing_enajecasa)

/* b) Bienes muebles, distintos de las acciones, de las partes sociales, de los titulos de valor y de las 
inversiones del contribuyente, cuando en un anio de calendario la diferencia entre el total de las enajenaciones 
y el costo comprobado de la adquisicion de los bienes enajeandos, no exceda de tres veces el salario minimo general 
del area geografica del contribuyente elevado al anio. Por la utilidad que exceda se pagara el impuesto en los
terminos de este Titulo. */

* w. Enajenacion de bienes muebles *
g exen_enajem = min(3*`smdf'*360,ing_enajem)

* TOTAL *
egen double exen_t4_cap4 = rsum(exen_enaje exen_enajecasa exen_enajem)


** 3.6 Capitulo V. DE LOS INGRESOS POR ADQUISICION DE BIENES
/* Articulo 130. Se consideran ingresos por adquisicion de bienes:
I. La donacion (...)

Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XXIII. Los donativos en los siguientes casos: (...)
c) Los demas donativos, siempre que el valor total de los recibidos en un anio de calendario no exceda de tres veces 
el salario minimo general del area geografica del contribuyente elevado al anio. Por el excedente se pagara impuesto 
en los termino de este Titulo. */

* x. Donaciones *
g exen_dona = min(3*`smdf'*360,ing_dona)

* TOTAL *
egen double exen_t4_cap5 = rsum(exen_dona)


** 3.7 Capitulo VI. DE LOS INGRESOS POR INTERESES
/* Articulo 8. Para los efectos de esta Ley, cualquiera que sea el nombre con que se les designe, a los 
rendimientos de credito de cualquier clase. Se entiende que, entre otros, son intereses: los rendimientos 
de la deuda publica, de los bonos u obligaciones, incluyendo descuentos, primas y premios; los premios de 
reportos o de prestamos de valores; el monto de las comisiones que correspondan con motivo de apertura o 
garantia de creditos; el monto de las contraprestaciones correspondientes a la aceptacion de un aval, del 
otorgamiento de una garantia o responsabilidad e cualquier clase, excepto cuando dichas contraprestaciones
deban hacerse a instituciones de seguros o fianzas; la ganancia en la enajenacion de bonos, valores y otros 
titulos de credito, siempre que sean de los que se colocan entre el gran publico inversionista, conforme a las 
reglas generales que al efecto expida el SAT.

Ariculo 54. Las instituciones que componen el sistema financiero que efectuen pagos por intereses, deberan retener 
y enterar el impuesto aplicando la tasa que al efecto establezca el Congreso de la Union para el ejercicio de que 
se trate en el LIF sobre el monto de capital que de lugar al pago de los intereses, como pago provisional. la 
retencion se enterara ante las oficinas autorizadas, a mas tardar el dia 17 del mes inmediato siguiente a aquel al
que corresponda, y se debera expedir comprobante fiscal en el que conste el monto del pago de intereses, asi como 
el impuesto retenido.

Articulo 133. Se consideran ingresos por intereses para los efectos de este Capitulo, los establecidos en el 
articulo 8 de esta Ley y los demas que conforma a la misma tengan tratamiento de interes. 

Articulo 134. Las personas fisicas deberan acumular a sus demas ingresos lo intereses percibidos en el ejercicio. 
Tratandose de intereses pagados por sociedades que no se consideren integrantes del sistema financiero en los 
terminos de esta Ley y que deriven de titulos valor que no sean colocados entre el gran publico inversionista a 
traves de bolsas de valores autorizadas o mercados de amplia bursatilidad, los mismos se acumularan en el ejercicio 
en que se devenguen.

Articulo 135. Quienes paguen los intereses a que se refiere el articulo 133 de esta Ley, estan obligados a retener 
y enterar el impuesto aplicando la tasa que al efecto establezca el Congreso de la Union para el ejercicio de que 
se trate en la LIF sobre el monto del capital que de lugar al pago de los intereses, como pago provisional. Tratandose 
de los intereses senialados en el segundo parrafo del articulo 134 de la misma, la retencion se efectuara a la 
tasa del 20% sobre los intereses nominales.

Las personas fisicas que unicamente obtengan ingresos acumulables de los senialados en este Capitulo, podran optar 
por considerar la retencion que se efectue en los terminos de este articulo como pago definitivo, siempre que dichos 
ingresos correspondan al ejercicio de que se trate y no excedan de $100,000.00

LIF 2014. Art. 21. Durente el ejercicio fiscal de 2014 la tasa de retencion anual a que se refieren los articulos 54 y 
135 de la LISR sera del 0.60%. 

RMF 2015.
I.3.5.2. Las instituciones que componen el sistema financiero podran optar por efectuar la retencion a que se refiere 
el parrafo anterior, multiplicando la tasa de 0.00167% por el promedio diario de la inversion que de lugar al pago 
de los intereses, el resultado obtenido se multiplcara por el numero de dias a que corresponda a la inversion de 
que se trate.*/

* y. Intereses *
g exen_intereses = min(0,ing_intereses)

* TOTAL *
egen double exen_t4_cap6 = rsum(exen_intereses)


** 3.8 Capitulo VII. DE LOS INGRESOS POR LA OBTENCION DE PREMIOS
/* Articulo 137. Se consideran ingresos por la obtencion de premios, los que deriven de la celebracion de loterias, 
rifas, sorteos, juegos con apuestas y concursos de toda clase, autorizados legalmente.

Cuando la persona que otorgue el premio pague por cuenta del contribuyente el impuesto que corresponde como retencion, 
el importe del impuesto pagado por cuenta del contribuyente se considerara como ingreso de los comprendidos en 
este Capitulo. No se considerara como premio el reintegro correspondiente al billete que permitio participar en las loterias.

Articulo 138. El impuesto por los premios de loterias, rifas, sorteos y concursos, organizados en territorio nacional, 
se calculara aplicando la tasa del 1% sobre el valor del premio correspondiente a cada boleto o billete entero, sin 
deduccion alguna, siempre que las Entidades Federativas no graven con un impuesto local los ingresos a que se refiere 
este parrafo, o el gravamen establecido no exceda del 6%. La tasa del impuesto a que se refiere este articulo sera del 
21%, en aquellas Entidades Federativas que apliquen un impuesto local sobre los ingresos a que se refiere este parrafo,
a una tasa que exceda del 6%. (...) 

Las personas fisicas que no efectuen la declaracion a que se refeire el segundo parrafo del articulo 90 de esta Ley, 
no podran considerar la retencion efectuada en los terminos de este articulo como pago definitivo y deberan acumular 
a sus demas ingresos el monto de los ingresos obtenidos en los terminos de este Capitulo. En este caso, la persona que 
obtenga el ingreso podra acreditar contra el impuesto que se determine en la delcaracion anual, la retencion del 
impuesto federal que le hubiera efectuado la persona que pago el premio en los terminos de este percepto. */

* z. Loterias *
g exen_loter = min(0,ing_loter)

* TOTAL *
egen double exen_t4_cap7 = rsum(exen_loter)


** 3.9 Capitulo VIII. DE LOS INGRESOS POR DIVIDENDOS Y EN GENERAL POR LAS GANANCIAS DISTRIBUIDAS POR PERSONAS MORALES
/* Articulo 140. Las personas fisicas deberan acumular a sus demas ingresos, los percibidos por dividendos o 
utilidades. (...) */

* aa. Acciones *
g exen_acc = min(0,ing_acc)

* TOTAL *
egen double exen_t4_cap8 = rsum(exen_acc)


** 3.10 Capitulo IX. DE LOS DEMAS INGRESOS QUE OBTENGAN LAS PERSONAS FISICIAS
/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XXIX. Lo que se obtenga, hasta el equivalente de veinte salarios minimos generales del area geografica del 
contribuyente elevados al anio, por permitir a terceros la publicacion de obras escritas de su creacion en libros, 
periodicos o revistas, o bien, la reproduccion en serie de grabaciones de obras musicales de su creacion (...) 
Por el excedente se pagara el impuesto en los terminos de este Titulo.

Articulo 142. Se entiende que, entre otros, son ingresos en los terminos de este Capitulo los siguientes:
XI. Los que perciban por derechos de autor, personas distintas a este. */

* ab. `Derechos' de autor *
g exen_autor = min(20*`smdf'*360,ing_autor)

* ac. Remesas *
g exen_remesas = ing_remesas

* ad. Ingreso por trabajo de menores de 12 anios *
g exen_trabmenor = ing_trabmenor

* ae. Ingreso por prestamos *
g exen_prest = ing_prest

* af. Ingreso por otras percepciones de capital *
g exen_otrocap = ing_otrocap

/* VIII. Los provenientes de cajas de ahorro de trabajadores y de fondos de ahorro establecidos por las empresas 
para sus trabajadores cuando reunan los requisitos de deducibilidad del Titulo II de esta Ley o, en su caso, del 
presente Titulo.

Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XXI. Las cantidades que paguen las instituciones de seguros a los asegurados o a sus beneficiarios cuando ocurra 
el riesgo amparado por las polizas contratadas y siempre que no se trate de seguros relacionados con bienes de 
activo fijo. Tratandose de seguros en los que el riesgo amparado sea la supervivencia del asegurado, no se pagara 
el impuesto sobre la renta por las cantidades que paguen las instituciones de seguros a sus asegurados o 
beneficiarios, siempre que la indemnizacion se pague cuando el asegurado llegue a la edad de sesenta anios y ademas 
hubieran transcurrido al menos cinco anios desde la fecha de contratacion del seguro y el momento en el que se pague 
la indemnizacion. Lo dispuesto en este parrafo solo sera aplicable cuando la prima sea pagada por el asegurado.

Tampoco se pagara el impuesto sobre la renta por las cantidades que paguen las instituciones de seguros a sus 
asegurados o a sus beneficiarios, que provengan de contratos de seguros de vida cuando la prima haya sido pagada 
directamente por el empleador en favor de sus trabajadores, siempre que los beneficios de dichos seguros se entreguen 
unicamente por muerte, invalidez, perdidas organicas o incapacidad del asegurado para realizar un trabajo personal 
remunerado(...) La exencion prevista en este parrafo no sera aplicable tratandose de las cantidades que paguen las 
instituciones de seguros por by de dividendos derivados de la poliza de seguros o su colectividad. */

* o. Retiros de ahorro *
g exen_ahorro = ing_ahorro

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
XXII.Los que se reciban por herencia o legado. */

* p. Herencias o Legados *
g exen_heren = ing_heren

/* Articulo 93. No se pagara el impuesto sobre la renta por la obtencion de los siguientes ingresos: (...)
VII. Las prestaciones de seguridad social que otorguen las instituciones publicas.
VIII. Los percibidos con motivo de subsidios por incapacidad, becas educacionales para los trabajadores o sus hijos,
guarderias infantiles, actividades culturales y deportivas, y otras prestaciones de prevision social, de naturaleza 
analoga, que se concedan de manera general, de acuerdo con las leyes o por contratos de trabajo.*/

* q. Prestaciones de Seguridad Social y Prevision Social *
g exen_benef = ing_benef

* TOTAL *
egen double exen_t4_cap9 = rsum(exen_autor exen_remesas exen_prest exen_otrocap ///
	exen_ahorro exen_indemn3 exen_heren exen_benef exen_trabmenor)



***
**# 4. SUMAR LOS TOTALES DE LAS VARIABLES
***

* 4.1 Sueldos
g ing_sueldos = ing_t4_cap1
label var ing_sueldos "Remuneración de asalariados"
g exen_sueldos = exen_t4_cap1
label var exen_sueldos "Exenciones a las remuneraciones de asalariados"

* 4.2 Mixto
* v8.15b (CUAD-0 firma, decision 3; FLAG ing_mixto_depurado, rentas_celda, cap4): base de B.3n = honorarios (ing_t4_cap2 integro, sin particion
* pf/PM) + negocios propios (ing_t2_cap1, ing_t2_cap8: P068-P081, trabajo independiente segun el catalogo ENIGH 2024); con rentas_celda = b3n
* tambien las rentas efectivas (ing_t4_cap3; con b2n van a B.2n, con ancla propia, §9). Transferencias y flujos financieros (cap5, cap7,
* cap9), intereses y dividendos (cap6, cap8) quedan FUERA (factor 1: su celda es D.4 via ing_capital o no son ingreso corriente); con
* ing_mixto_depurado = off siguen dentro como en v8.14.0. cap4 (enajenaciones) entra solo con cap4 = dentro. §9 escala ing_mixto a B.3n. *
local mixbase "ing_t4_cap2 ing_t2_cap1 ing_t2_cap8"
local exmixbase "exen_t4_cap2 exen_t2_cap1 exen_t2_cap8"
if "$rentas_celda" == "b3n" {
	local mixbase "`mixbase' ing_t4_cap3"
	local exmixbase "`exmixbase' exen_t4_cap3"
}
if "$ing_mixto_depurado" == "off" {
	local mixbase "`mixbase' ing_t4_cap5 ing_t4_cap6 ing_t4_cap7 ing_t4_cap8 ing_t4_cap9"
	local exmixbase "`exmixbase' exen_t4_cap5 exen_t4_cap6 exen_t4_cap7 exen_t4_cap8 exen_t4_cap9"
}
if "$cap4" == "dentro" {
	local mixbase "`mixbase' ing_t4_cap4"
	local exmixbase "`exmixbase' exen_t4_cap4"
}
egen double ing_mixto = rsum(`mixbase')
egen double exen_mixto = rsum(`exmixbase')
global cuad_mixbase "`mixbase'"
label var ing_mixto "Ingreso mixto"
label var exen_mixto "Exenciones a los ingresos mixtos"

* 4.2.1 Laboral
g ing_mixtoL = ing_mixto*2/3
label var ing_mixtoL "Ingreso mixto laboral"
g exen_mixtoL = exen_mixto*2/3
label var exen_mixtoL "Exenciones a los ingresos mixtos laborales"

* 4.2.2 Capital
g ing_mixtoK = ing_mixto*1/3
label var ing_mixtoK "Ingreso mixto capital"
g exen_mixtoK = exen_mixto*1/3
label var exen_mixtoK "Exenciones a los ingresos mixtos capital"

* 4.3 Laboral
egen double ing_laboral = rsum(ing_sueldos ing_mixtoL)
label var ing_laboral "Ingreso laboral (anual)"
egen double exen_laboral = rsum(exen_sueldos exen_mixtoL)
label var exen_laboral "Exenciones a los ingresos laborales"

* 4.4 Capital
* v8.15b (CUAD-0 firma, d4_relativo): ing_capital = renta de la propiedad. Aqui, antes de Altimir, es lo que la ENIGH observa de D.4
* (intereses cap6 + dividendos cap8: < 1 % de la celda; escalar D4CoberturaENIGH); en §9 se sustituye por la Distribucion de D.4 neto S.14
* con el relativo ing_d4_rel (crudo, antes de escalar): proxy_propiedad = cap6 + cap8 + cap3 + estim_alqu + t2_cap1 + t2_cap8; enigh = cap6 + cap8
* (factor ≈ 250: no se usa). SELLO ROJO: la celda del SCN fija el total; el relativo es un parametro declarado. *
egen double ing_capital = rsum(ing_t4_cap6 ing_t4_cap8)
label var ing_capital "Renta de la propiedad (D.4 neto S.14; antes de §9: cap6 + cap8 crudos)"
if "$d4_relativo" == "proxy_propiedad" {
	egen double ing_d4_rel = rsum(ing_t4_cap6 ing_t4_cap8 ing_t4_cap3 ing_estim_alqu ing_t2_cap1 ing_t2_cap8)
}
else {
	egen double ing_d4_rel = rsum(ing_t4_cap6 ing_t4_cap8)
}
label var ing_d4_rel "Relativo de reparto de D.4 neto S.14 (d4_relativo = $d4_relativo; crudo ENIGH)"
egen double exen_capital = rsum(exen_t4_cap6 exen_t4_cap8)
label var exen_capital "Exenciones a los ingresos de capital"

* 4.5 Total
egen double ing_total = rsum(ing_sueldos ing_mixto ing_capital)
label var ing_total "Ingreso total (anual)"
egen double exen_total = rsum(exen_sueldos exen_mixto exen_capital)
label var exen_total "Exenciones a los ingresos totales"
replace ing_total = 0 if ing_total == .
replace exen_total = 0 if exen_total == .

* 4.6 Results
foreach k of varlist ing_total ing_sueldos ing_mixto* ing_capital ing_estim_alqu ing_laboral {
	Gini `k', hogar(folioviv foliohog) factor(factor)
	local gini_`k' = r(gini_`k')
}
tabstat ing_sueldos ing_mixto ing_total ing_estim_alqu ing_capital [aw=factor], stat(sum) f(%25.0fc) save
local ing_sueldos = r(StatTotal)[1,1]
local ing_mixtoL = r(StatTotal)[1,2]*2/3
local ing_mixtoK = r(StatTotal)[1,2]*1/3
local ing_total = r(StatTotal)[1,3]
local ing_estim_alqu = r(StatTotal)[1,4]
local ing_capital = r(StatTotal)[1,5]

* 4.7 ENIGH As Is
noisily _log seccion "3.2.0" "`enigh' vs SCN antes de las anclas" ref("CUAD-0 §3")
noisily _log cuadro clear
noisily _log cuadro col, titulo("Código") ancho(9)
noisily _log cuadro col, titulo("Sector") ancho(6)
noisily _log cuadro col, titulo("Cuenta") flex
noisily _log cuadro col, titulo("Gini") fmt(%6.3f)
noisily _log cuadro col, titulo("`enigh'") fmt(%7.3f)
noisily _log cuadro col, titulo("SCN") fmt(%7.3f)
noisily _log cuadro col, titulo("Dif %") fmt(%7.1f)

* Remuneración de asalariados
escalar pctpib RemSalSCNPIB = `D1HogS14'/`PIBSCN'*100
escalar pctpib RemSalHHSPIB = `ing_sueldos'/`PIBSCN'*100
escalar pctpib giniRemSal = `gini_ing_sueldos'
escalar pct DifRemSal = (`ing_sueldos'/`D1HogS14'-1)*100
noisily _log cuadro fila "D.1" "S.14" "Remuneración de los asalariados" "giniRemSal" "RemSalHHSPIB" "RemSalSCNPIB" "DifRemSal"

* Contribuciones sociales
escalar pctpib CSSSCNPIB = (`SSEmpleadores'+`SSImputada')/`PIBSCN'*100
escalar pctpib CSSIHHSPIB = 0
escalar pctpib giniCSSI = 0
escalar pct DifCSSI = (0/(`SSEmpleadores'+`SSImputada')-1)*100
noisily _log cuadro fila "D.61" "S.14" "Contribuciones sociales de empleadores e imputadas" "giniCSSI" "CSSIHHSPIB" "CSSSCNPIB" "DifCSSI"

* Ingreso mixto (laboral)
escalar pctpib MixLSCNPIB = `=`MixAncla'*2/3'/`PIBSCN'*100
escalar pctpib MixLHHSPIB = `ing_mixtoL'/`PIBSCN'*100
escalar pctpib giniMixL = `gini_ing_mixtoL'
escalar pct DifMixL = (`ing_mixtoL'/`=`MixAncla'*2/3'-1)*100
noisily _log cuadro fila "B.3n" "S.14" "Ingreso mixto neto, 2/3 laboral" "giniMixL" "MixLHHSPIB" "MixLSCNPIB" "DifMixL", nota("SCN = B.3n + D.422 retiros de cuasisociedades con ing_mixto_ancla = $ing_mixto_ancla (CUAD-3 §4.0)")

* Impuestos producción (laboral)
escalar pctpib ImpNetProduccionLSCNPIB = `ImpNetProduccionL'/`PIBSCN'*100
escalar pctpib ImpNetProduccionLHHSPIB = 0
escalar pctpib giniImpNetProduccionL = 0
escalar pct DifImpNetProduccionL = (0/`ImpNetProduccionL'-1)*100
noisily _log cuadro fila "D.29−D.39" "S.1" "Impuestos netos a la producción, laboral" "giniImpNetProduccionL" "ImpNetProduccionLHHSPIB" "ImpNetProduccionLSCNPIB" "DifImpNetProduccionL"

* Ingreso laboral (L)
escalar pctpib IngLabSCNPIB = (`RemSal'+`SSEmpleadores'+`SSImputada'+`MixL'+`ImpNetProduccionL')/`PIBSCN'*100
escalar pctpib IngLabHHSPIB = (`ing_sueldos'+`ing_mixtoL')/`PIBSCN'*100
escalar pctpib giniIngLab = `gini_ing_laboral'
escalar pct DifIngLab = ((`ing_sueldos'+`ing_mixtoL')/(`RemSal'+`SSEmpleadores'+`SSImputada'+`MixL'+`ImpNetProduccionL')-1)*100
noisily _log cuadro fila "" "" "(=) Ingreso laboral, L" "giniIngLab" "IngLabHHSPIB" "IngLabSCNPIB" "DifIngLab", sep negrita


* Sociedades e ISFLSH
escalar pctpib SocSCNPIB = `D4Hog'/`PIBSCN'*100
escalar pctpib SocHHSPIB = `ing_capital'/`PIBSCN'*100
escalar pctpib giniSoc = `gini_ing_capital'
escalar pct DifSoc = (`ing_capital'/`D4Hog'-1)*100
noisily _log cuadro fila "D.4" "S.14" "Renta de la propiedad, neta" "giniSoc" "SocHHSPIB" "SocSCNPIB" "DifSoc", sep nota("ENIGH: cap6 + cap8 crudos frente a la celda D.4 neto S.14 (d4_relativo = proxy_propiedad, sello rojo)")

* Ingreso mixto (capital)
escalar pctpib MixKSCNPIB = `=`MixAncla'/3'/`PIBSCN'*100
escalar pctpib MixKHHSPIB = (`ing_mixtoK')/`PIBSCN'*100
escalar pctpib giniMixK = `gini_ing_mixtoK'
escalar pct DifMixK = ((`ing_mixtoK')/`=`MixAncla'/3'-1)*100
noisily _log cuadro fila "B.3n" "S.14" "Ingreso mixto neto, 1/3 capital" "giniMixK" "MixKHHSPIB" "MixKSCNPIB" "DifMixK"

* Alquiler imputado
escalar pctpib AlqSCNPIB = `ExNOpHogS14'/`PIBSCN'*100
escalar pctpib AlqHHSPIB = `ing_estim_alqu'/`PIBSCN'*100
escalar pctpib giniAlq = `gini_ing_estim_alqu'
escalar pct DifAlq = (`ing_estim_alqu'/`ExNOpHogS14'-1)*100
noisily _log cuadro fila "B.2n" "S.14" "Alquiler imputado de vivienda propia" "giniAlq" "AlqHHSPIB" "AlqSCNPIB" "DifAlq"

* Gobierno
escalar pctpib GovSCNPIB = `ExNOpGob'/`PIBSCN'*100
escalar pctpib GovHHSPIB = 0
escalar pctpib giniGov = 0
escalar pct DifGov = (0/`ExNOpGob'-1)*100
noisily _log cuadro fila "B.2n" "S.13" "Excedente de operación del gobierno" "giniGov" "GovHHSPIB" "GovSCNPIB" "DifGov"

* Impuestos a los productos
escalar pctpib ImpNetProductosSCNPIB = `ImpNetProductos'/`PIBSCN'*100
escalar pctpib ImpNetProductosHHSPIB = 0
escalar pctpib giniImpNetProductos = 0
escalar pct DifImpNetProductos = (0/`ImpNetProductos'-1)*100
noisily _log cuadro fila "D.21−D.31" "S.1" "Impuestos netos a los productos" "giniImpNetProductos" "ImpNetProductosHHSPIB" "ImpNetProductosSCNPIB" "DifImpNetProductos"

* Impuestos producción (capital)
escalar pctpib ImpNetProduccionKSCNPIB = `ImpNetProduccionK'/`PIBSCN'*100
escalar pctpib ImpNetProduccionKHHSPIB = 0
escalar pctpib giniImpNetProduccionK = 0
escalar pct DifImpNetProduccionK = (0/`ImpNetProduccionK'-1)*100
noisily _log cuadro fila "D.29−D.39" "S.1" "Impuestos netos a la producción, capital" "giniImpNetProduccionK" "ImpNetProduccionKHHSPIB" "ImpNetProduccionKSCNPIB" "DifImpNetProduccionK"

* Ingreso de capital neto (K)
escalar pctpib IngCapSCNPIB = `ExNOpSoc'/`PIBSCN'*100
escalar pctpib IngCapHHSPIB = (`ing_capital'+`ing_mixtoK')/`PIBSCN'*100
escalar pctpib giniIngCap = `gini_ing_capital'
escalar pct DifIngCap = ((`ing_capital'+`ing_mixtoK')/`ExNOpSoc'-1)*100
noisily _log cuadro fila "" "" "(=) Ingreso de capital neto, K" "giniIngCap" "IngCapHHSPIB" "IngCapSCNPIB" "DifIngCap", sep negrita


* Producto Interno Neto (L + K)
escalar pctpib PINSCNPIB = (`RemSal'+`SSEmpleadores'+`SSImputada'+`MixL'+`ImpNetProduccionL'+`ExNOpSoc'+`ExNOpHog' ///
	+`MixKN'+`ImpNetProduccionK'+`ImpNetProductos')/`PIBSCN'*100
escalar pctpib PINHHSPIB = `ing_total'/`PIBSCN'*100
escalar pctpib giniPIN = `gini_ing_total'
escalar pct DifPIN = (`ing_total'/(`RemSal'+`SSEmpleadores'+`SSImputada'+`MixL'+`ImpNetProduccionL'+`ExNOpSoc'+`ExNOpHog'+`MixKN'+`ImpNetProduccionK'+`ImpNetProductos')-1)*100
noisily _log cuadro fila "B.1n" "S.1" "(=) Producto interno neto, L + K" "giniPIN" "PINHHSPIB" "PINSCNPIB" "DifPIN", sep negrita

* Depreciación
escalar pctpib DEPFSCNPIB = `ConCapFij'/`PIBSCN'*100
escalar pctpib DEPFHHSPIB = 0
escalar pctpib giniDEPF = 0
escalar pct DifDEPF = (0/`ConCapFij'-1)*100
noisily _log cuadro fila "P.51c" "S.1" "Consumo de capital fijo" "giniDEPF" "DEPFHHSPIB" "DEPFSCNPIB" "DifDEPF"


* Producto Interno Bruto
escalar pctpib PIBSCNPIB = (`RemSal'+`SSEmpleadores'+`SSImputada'+`MixL'+`MixKN'+`ExNOpSoc'+`ExNOpHog' ///
	+`ImpNetProduccionL'+`ImpNetProduccionK'+`ImpNetProductos'+`ConCapFij')/`PIBSCN'*100
escalar pctpib PIBHHSPIB = (`ing_total')/`PIBSCN'*100
escalar pctpib giniPIB = `gini_ing_total'
escalar pct DifPIB = ((`ing_total')/(`RemSal'+`SSEmpleadores'+`SSImputada'+`MixL'+`MixKN'+`ExNOpSoc'+`ExNOpHog' ///
	+`ImpNetProduccionL'+`ImpNetProduccionK'+`ImpNetProductos'+`ConCapFij')-1)*100
escalar pct DifPIBSCN = (`ing_total'/(`PIBSCN')-1)*100
noisily _log cuadro fila "B.1b" "S.1" "(=) Producto interno bruto" "giniPIB" "PIBHHSPIB" "PIBSCNPIB" "DifPIB", sep negrita
noisily _log cuadro print, titulo("`enigh' `anioenigh' crudos vs SCN, por celda del ingreso; Dif = ENIGH / SCN − 1") unidad("% del PIB `anioenigh'") ref("CUAD-0 §3")



************************************
***                              ***
**# 5. IDENTIFICAR LA FORMALIDAD ***
***                              ***
************************************
merge m:1 (folioviv foliohog numren id_trabajo) using "`dir_enigh'/trabajos.dta", ///
	nogen keepusing(htrab pres_* pago scian sinco subor tam_emp clas_emp)
replace scian = substr(scian,1,2)
replace sinco = substr(sinco,1,2)
destring scian sinco subor pres_* tam_emp clas_emp, replace

collapse (sum) ing_* exen_* htrab (max) factor* pres_* scian sinco jubilado tam_emp clas_emp (min) subor, by(folioviv foliohog numren)
merge m:1 (folioviv foliohog numren) using "`dir_enigh'/poblacion.dta", ///
	nogen keepusing(sexo edad trabajo_mp inscr_* inst_* atemed hablaind)
merge m:1 (folioviv foliohog) using "`dir_enigh'/concentrado.dta", ///
	nogen update replace keepusing(tot_integ ubica_geo factor)
merge m:1 (folioviv) using "`dir_enigh'/vivienda.dta", ///
	nogen keepusing(tenencia renta)
merge m:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/deducciones.dta", ///
	nogen keepus(deduc_*)
tostring inst_* inscr_* pres_*, replace
destring hablaind, replace

replace deduc_STrans_escolar = deduc_STrans_escolar
replace deduc_honor_medicos = deduc_honor_medicos
replace deduc_segur_medicos = deduc_segur_medicos
replace deduc_gasto_funerar = min(deduc_gasto_funerar,`smdf'*360)
replace deduc_gasto_donativ = deduc_gasto_donativ
replace deduc_gasto_colegi1 = min(deduc_gasto_colegi1,14200)
replace deduc_gasto_colegi2 = min(deduc_gasto_colegi2,12900)
replace deduc_gasto_colegi3 = min(deduc_gasto_colegi3,19900)
replace deduc_gasto_colegi4 = min(deduc_gasto_colegi4,17100)
replace deduc_gasto_colegi5 = min(deduc_gasto_colegi5,24500)
egen deduc_isr = rsum(deduc_*)

capture replace factor = factor_hog
tempvar tag tag2
duplicates tag folioviv foliohog numren, g(`tag')
bysort folioviv foliohog numren: g `tag2' = sum(`tag')
replace deduc_isr = 0 if numren != "01" | `tag2' > 1 | deduc_isr == .

* Tipo de contribuyente
g tipo_contribuyente = 1 if (ing_t4_cap1 != 0 & ing_t4_cap1 != .)
replace tipo_contribuyente = 2 if ((ing_t4_cap2 != 0 & ing_t4_cap2 != .) ///
	| (ing_t4_cap3 != 0 & ing_t4_cap3 != .) ///
	| (ing_t4_cap5 != 0 & ing_t4_cap5 != .) ///
	| (ing_t4_cap6 != 0 & ing_t4_cap6 != .) ///
	| (ing_t4_cap7 != 0 & ing_t4_cap7 != .) ///
	| (ing_t4_cap8 != 0 & ing_t4_cap8 != .) ///
	| (ing_t2_cap8 != 0 & ing_t2_cap8 != .) ///
	| (ing_autor != 0 & ing_autor != .)) ///
	& tipo_contribuyente == .
label define tipo_contribuyente 1 "Asalariado" 2 "Persona fisica"
label values tipo_contribuyente tipo_contribuyente


* Tamaño de la empresa
g emp_tam = 1 if tam_emp == 1 | tam_emp == 2 | tam_emp == 3
replace emp_tam = 2 if tam_emp == 4 | tam_emp == 5 | tam_emp == 6 | tam_emp == 7
replace emp_tam = 3 if tam_emp == 8 | tam_emp == 9
replace emp_tam = 4 if tam_emp == 10 | tam_emp == 11
label define emp_tam 1 "micro" 2 "pequena" 3 "mediana" 4 "grande"
label values emp_tam emp_tam
label var emp_tam "Tamano empresa"

* Tipo de empresa
g emp_clasif = 1 if clas_emp == 1
replace emp_clasif = 2 if clas_emp == 2
replace emp_clasif = 3 if clas_emp == 3
replace emp_clasif = 4 if clas_emp == 4
label define emp_clasif 1 "familiar" 2 "sector privado" 3 "gobierno" 4 "institucion no gobierno"
label values emp_clasif emp_clasif
label var emp_clasif "Tipo de empresa"

* Pre-calculate repeated conditions for optimization
tempvar tiene_inscripcion tiene_prestacion
g byte `tiene_inscripcion' = (inscr_1 == "1" | inscr_2 == "2" | inscr_6 == "6")
g byte `tiene_prestacion' = (pres_1 == "01" | pres_2 == "02" | pres_3 == "03" | pres_4 == "04" ///
	| pres_5 == "05" | pres_6 == "06" | pres_7 == "07" | pres_8 == "08" | pres_9 == "09" | pres_10 == "10" ///
	| pres_11 == "11" | pres_12 == "12" | pres_13 == "13" | pres_14 == "14" | pres_15 == "15" | pres_16 == "16" ///
	| pres_17 == "17" | pres_18 == "18" | pres_19 == "19" | atemed == "1")

* IMSS
g byte formal = inst_1 == "1"
g byte formal2 = inst_1 == "1" & `tiene_inscripcion'

* ISSSTE
replace formal = 2 if inst_2 == "2"
replace formal2 = 2 if inst_2 == "2" & `tiene_inscripcion'

* ISSSTE Estatal
replace formal = 5 if inst_3 == "3"
replace formal2 = 5 if inst_3 == "3" & `tiene_inscripcion'

* Pemex
replace formal = 3 if inst_4 == "4"
replace formal2 = 3 if inst_4 == "4" & `tiene_inscripcion'

* Institucion medica otro
replace formal = 4 if inst_5 == "5"
replace formal2 = 4 if inst_5 == "5" & `tiene_inscripcion'

* Independiente
replace formal = 6 if formal == 0 & `tiene_prestacion'
replace formal2 = 6 if formal2 == 0 & `tiene_prestacion' & inscr_1 == "1"

* Formal max
tempvar formal_max
egen `formal_max' = max(formal), by(folioviv foliohog numren)
replace formal = `formal_max'

* Formal dummy
g formal_dummy = formal != 0

* Labels
label define formalidad 1 "IMSS" 2 "ISSSTE" 3 "Pemex" 4 "Otra institución" 5 "ISSSTE estatal" 6 "Independiente" 0 "Sin acceso"
label values formal formalidad
label values formal2 formalidad

label define formalidad_dummy 1 "Formal" 0 "Informal"
label values formal_dummy formalidad_dummy

* Segun el SAT, habia 41,255,409 de asalariados en Agosto de 2018 *
di _newline(2) _col(04) in g "{bf:Paso 0: Información inicial}"
di _newline _col(04) in g "{bf:0.1. Trabajos asalariados formales}"
table formal2 [fw=factor] if formal2 != 0, nformat(%12.0fc)

di _newline _col(04) in g "{bf:0.2. Personas formales asalariados + personas físicas}"
table formal [fw=factor] if formal != 0, nformat(%12.0fc)



***
**# 6. RECUPERAR LOS INGRESOS BRUTOS DE LOS INGRESOS POR TRABAJO SUBORDINADO
***
* Cuotas del IMSS: la ley del año de la encuesta.
*   Qué hace: define las matrices LSSPct, LSSPar y LSSRango y la rutina _cuotas_imss, que cobra cada cuota.
*   Por qué el año de la encuesta: aquí se recupera el sueldo bruto de quien contestó ese año. Para simular se usa la del año del Paquete
*     (PerfilesSim.do §5 e ISR_Mod.do §6.1).
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; orden de Ricardo Cantú del 28-dic-2026, aplicar la ley como está escrita.
*   Dónde se usa: _hh_base_imss (§6.0) y §6.1. Los valores y su fuente están en 01_modulos/CSS_IMSS_Ley.do.
run "${SIMROOT}/01_modulos/CSS_IMSS_Ley.do" `anioenigh'
local isalud = `inpcsocial'/`inpc1997'		// pesos del año de la encuesta por peso de julio de 1997: cuota social de salud
local iretiro = `inpcsocial'/`inpc2022'		// pesos del año de la encuesta por peso de diciembre de 2022: cuota social de retiro

* Informe Financiero Actuarial ISSSTE 2021 *
* Retiro, cesantía en edad avanzada y vejez, y vivienda del ISSSTE: cada cuota en la columna de quien la paga.
*   Qué hace: el renglón de retiro lleva la aportación de la dependencia y la cuota social del seguro; el de cesantía y vejez, la aportación
*     de la dependencia y la cuota del trabajador; el de vivienda, la aportación de la dependencia.
*   Qué significan los valores: porcentajes del sueldo básico, salvo la columna del Gobierno Federal, que es un porcentaje del salario
*     mínimo del Distrito Federal de 1997 (cuota social). Artículo 102 de la Ley del ISSSTE: el trabajador paga 6.125 %, una sola vez,
*     por el seguro completo; la dependencia, 2 % de retiro y 3.175 % de cesantía en edad avanzada y vejez. Artículos 167, 168 y 194: la
*     dependencia aporta 5 % al Fondo de la Vivienda. Con los demás seguros, el trabajador paga 10.625 % y la dependencia, 20.145 %.
*   Por qué: la matriz llevaba el 6.125 % en los dos renglones y en la columna del patrón, el 2 % y el 3.175 % en la del trabajador, y el
*     5 % de vivienda en la del trabajador. La suma de trabajador y patrón era 36.895 % de la base; con la ley es 30.770 %.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: las cuotas del ISSSTE de §6.1 (cuotasT, cuotasP, cuotasRCV y cuotasViv), que NTA.do reparte por sector receptor. La
*     matriz de SIM.do §4.4, la que lee ISR_Mod.do, es otra: tiene estas columnas cruzadas, pero sus sumas son las de la ley.
matrix CSS_ISSSTE = ///
///	PATRONES	TRABAJADORES	GOBIERNO FEDERAL
	(7.375,		2.750,		13.90	\				/// Seguro de salud, trabajadores en activo y familiares
	0.720,		0.625,		0.000	\				/// Seguro de salud, pensionados y familiares
	0.750,		0.000,		0.000	\				/// Riesgo de trabajo
	0.625,		0.625,		0.000	\				/// Invalidez y vida
	0.500,		0.500,		0.000	\				/// Servicios sociales y culturales
	2.000,		0.000,		5.500	\				/// Retiro
	3.175,		6.125,		0.000	\				/// Cesantia en edad avanzada y vejez
	5.000,		0.000,		0.000)					//  Vivienda

* INFONAVIT *
local Tinfonavit = 5								// Infonavit

* 6.0 Dos rutinas: del sueldo que se recibe al sueldo bruto, y la base de cotización del IMSS.
* _hh_bruto: el ingreso bruto que, con la tarifa y el subsidio al empleo, deja a la persona lo que declaró en la encuesta.
*   Qué hace: args cuotas (las que §6.2 suma a la persona, en pesos al año) e ingse (ingreso con que se busca el renglón del subsidio). Deja
*     ing_subor (bruto con las cuotas), categ (renglón de la tarifa y del subsidio; vacío si no hay) y SE (subsidio al empleo).
*   Por qué: es el ciclo de §6.2, sin cambios. Ahora lo usan dos partes, y así las dos hacen la misma cuenta.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 30-dic-2026, la base del IMSS va sobre el sueldo bruto.
*   Dónde se usa: _hh_base_imss, abajo, y §6.2.
capture program drop _hh_bruto
program define _hh_bruto
	args cuotas ingse
	foreach v in ing_subor categ SE {
		capture drop `v'
	}
	tempvar ing_grav_subor htrab_factor tiene_ingreso
	g double `ing_grav_subor' = .
	g double `htrab_factor' = cond(htrab < 40, htrab/40, 1)
	g byte `tiene_ingreso' = (ing_t4_cap1 != 0 & ing_t4_cap1 != .)

	g double ing_subor = .
	g categ = ""
	g double SE = 0

	* Ciclo optimizado: solo procesa observaciones con ingreso
	forvalues j=`=rowsof(ISR)'(-1)1 {
		local cf = ISR[`j',3]
		local tasa = ISR[`j',4]/100
		local lim_inf = ISR[`j',1]
		local lim_sup = ISR[`j',2]
		local denom = 1 - `tasa'

		forvalues k=`=rowsof(SE)'(-1)1 {
			local se_cf = SE[`k',3]
			local se_inf = SE[`k',1]
			local se_sup = SE[`k',2]

			* Calcular ing_subor solo para observaciones sin categoría
			quietly replace ing_subor = (ing_t4_cap1 + `cf' - `se_cf'*`htrab_factor' + `cuotas' ///
				- `tasa'*(`lim_inf' + exen_t4_cap1 + `cuotas')) / `denom' ///
				if `tiene_ingreso' & categ == ""

			* Calcular variable auxiliar para verificación
			quietly replace `ing_grav_subor' = ing_subor - exen_t4_cap1 - `cuotas' if categ == ""

			* Asignar categoría si cumple condiciones
			quietly replace categ = "i`j's`k'" ///
				if `ing_grav_subor' >= `lim_inf' & `ing_grav_subor' <= `lim_sup' ///
				& `ingse' >= `se_inf' & `ingse' <= `se_sup' ///
				& categ == ""

			* Asignar subsidio al empleo
			quietly replace SE = `se_cf'*`htrab_factor' if categ == "i`j's`k'" & tipo_contribuyente == 1
		}
	}

	* Ingreso bruto informales *
	replace ing_subor = ing_t4_cap1 if categ == ""
end

* _hh_base_imss: la base diaria de cotización del IMSS, sobre el sueldo bruto.
*   Qué hace: base = (lo que integra el salario + la parte del ISR que le toca + la cuota del trabajador) / días cotizados, con piso de un
*     salario mínimo y tope de 25 UMA. Args: smg, uma, tasa de vivienda en %, e isalud e iretiro, los factores de la cuota social (§6).
*   Qué integra (artículo 27 de la Ley del Seguro Social: cuota diaria, gratificaciones, percepciones, primas, comisiones y cualquier otra
*     cantidad que se entregue por el trabajo), por clave de la encuesta:
*     dentro  sueldos y bonos (ing_ss: P001, P006, P011, P014, P018), destajo (P002), comisiones y propinas (P003), incentivos,
*             gratificaciones y premios (P005), primas vacacionales y otras prestaciones en dinero (P007) y aguinaldo (P009, P016).
*     fuera   reparto de utilidades (P008, P015), que el artículo excluye, y horas extra (P004), que excluye dentro del límite de la Ley
*             Federal del Trabajo. Cada clave está en una sola variable: nada se suma dos veces.
*   POR CONFIRMAR, porque la encuesta no los separa: los premios de puntualidad y asistencia solo integran lo que pasa de 10 % de la base;
*     las despensas, lo que pasa de 40 % de la UMA; las propinas que el patrón no controla podrían no integrar; las horas extra arriba del
*     límite de la ley sí integran. Aquí los tres primeros entran completos y las horas extra quedan completas fuera.
*   El ISR: es el de todo el ingreso por trabajo. A la base entra la parte de lo que integra, según lo gravado de cada concepto. Es neto del
*     subsidio al empleo: lo que la persona recibió por subsidio no es salario.
*   La cuota del trabajador se suma solo a quien §6.2 se la suma: los inscritos en el IMSS por su trabajo. Los demás regímenes que usan las
*     tasas del IMSS (Pemex, otra institución, independientes e IMSS sin inscripción) llevan la misma base, sin esa cuota.
*   El círculo: la cuota depende de la base y la base, de la cuota. Con el ISR dado se despeja: base = (integra + ISR)/(días × (1 − tasa del
*     trabajador)). Si pasa del límite del excedente, 3 UMA, el trabajador paga además una tasa sobre lo que pasa: base = ((integra +
*     ISR)/días − tasa del excedente × límite)/(1 − tasa del trabajador − tasa del excedente). La cuota fija y la de cesantía y vejez por
*     rango son del patrón: no entran a la base. El ISR solo depende de las cuotas por el renglón del subsidio al empleo; se repite hasta
*     que el de nadie cambia más de una millonésima de peso.
*   Quien alterna: junto a un límite de la tabla del subsidio, con subsidio la persona pasa el límite y sin él no llega. No hay renglón que
*     cumpla. Después de diez vueltas se queda en el de menos subsidio (imss_alterna = 1). Su base también cierra con el ISR de ese renglón.
*   Límite: el artículo 36 hace pagar al patrón la cuota del trabajador de salario mínimo; aquí se le suma. Su base es el piso: no cambia.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 30-dic-2026. Antes la base era ing_ss, lo que la persona
*     recibe, ya sin ISR ni cuotas.
*   Dónde se usa: sbc, §6.1. Deja imss_*, que §6.2 y la comprobación de §6.3 leen y borran.
capture program drop _hh_base_imss
program define _hh_base_imss, rclass
	args smg uma tviv isalud iretiro
	tempvar aplica exento isr cuotas nueva isrn dif fila liga diaria
	tempname tT tE uE marco
	quietly {
		g byte `aplica' = inlist(formal, 1, 3, 4, 6) & ing_ss > 0 & ing_ss != .
		g byte imss_descuenta = `aplica' & formal == 1 & formal2 == 1
		egen double imss_integra = rsum(ing_ss ing_desta ing_prop ing_grati ing_prima ing_agui)
		egen double `exento' = rsum(exen_ss exen_desta exen_prop exen_grati exen_prima exen_agui)
		g double imss_parte = (imss_integra - `exento')/(ing_t4_cap1 - exen_t4_cap1)
		replace imss_parte = cond(imss_parte == ., 0, min(max(imss_parte, 0), 1))

		* Lo que paga el trabajador: tasa sobre toda la base (tT) y tasa sobre lo que pasa del límite (tE y uE, en pesos por día)
		scalar `tT' = 0
		forvalues j = 1/6 {
			scalar `tT' = `tT' + LSSPct[`j',2]/100
		}
		scalar `tE' = LSSPar[1,3]/100
		scalar `uE' = LSSPar[1,4]*`uma'

		* Las vueltas van en un marco aparte, solo con quien cotiza y las variables que usan: sobre la encuesta completa tardan diez minutos
		g long `fila' = _n
		frame put `fila' htrab tipo_contribuyente ing_t4_cap1 exen_t4_cap1 dias_cot imss_descuenta imss_integra imss_parte if `aplica', into(`marco')
		local vueltas = 0
		local cambio = 1
		frame `marco' {
			g double imss_base = .
			g double imss_ingse = .
			g byte imss_alterna = 0
			g double `isr' = 0
			g double `cuotas' = 0
			while `cambio' > 1e-6 & `vueltas' < 40 {
				local ++vueltas
				g double `diaria' = (imss_integra + `isr'*imss_parte)/dias_cot
				replace imss_base = `diaria'/(1 - `tT'*imss_descuenta)
				replace imss_base = (`diaria' - `tE'*`uE')/(1 - `tT' - `tE') if imss_descuenta & imss_base > `uE'
				replace imss_base = min(max(imss_base, `smg'), 25*`uma')
				* Todo lo que §6.2 suma al ingreso bruto: las cuotas del patrón y del trabajador, y la vivienda
				_cuotas_imss imss_c1 imss_c2 imss_c3 imss_c4 imss_c5 imss_c6 imss_c7, base(imss_base) dias(dias_cot) aplica(imss_descuenta) ///
					federal(imss_descuenta) uma(`uma') smg(`smg') isalud(`isalud') iretiro(`iretiro')
				replace `cuotas' = imss_base*dias_cot*`tviv'/100 if imss_descuenta
				forvalues j = 1/7 {
					replace `cuotas' = `cuotas' + imss_c`j'P + imss_c`j'T if imss_descuenta
					if "$cuotas_por_sector" != "on" replace `cuotas' = `cuotas' + imss_c`j'F if imss_descuenta
				}
				drop `diaria' imss_c?P imss_c?T imss_c?F
				g double `nueva' = ing_t4_cap1 - exen_t4_cap1 - `cuotas'
				if `vueltas' > 10 {
					replace imss_alterna = 1 if imss_descuenta & `nueva' < imss_ingse - 1e-6
					replace `nueva' = max(`nueva', imss_ingse) if imss_alterna == 1
				}
				replace imss_ingse = `nueva'
				_hh_bruto `cuotas' imss_ingse
				g double `isrn' = cond(categ == "", 0, ing_subor - ing_t4_cap1 - `cuotas')
				g double `dif' = abs(`isrn' - `isr')
				summarize `dif', meanonly
				local cambio = cond(r(N) == 0, 0, r(max))
				replace `isr' = `isrn'
				drop `nueva' `isrn' `dif' ing_subor categ SE
			}
		}
		frlink 1:1 `fila', frame(`marco') generate(`liga')
		frget imss_base imss_ingse imss_alterna, from(`liga')
		replace imss_alterna = 0 if imss_alterna == .
	}
	return scalar vueltas = `vueltas'
	return scalar cambio = `cambio'
end

* 6.1 CUOTAS A LA SSEmpleadores
* Días cotizados en el año (dias_cot).
*   Qué hace: cuenta, de los seis meses que la encuesta pregunta, los que traen sueldo en las claves de ing_ss (P001, P006, P011, P014 y
*     P018) y los lleva al año de 360 días. La base de cotización es el sueldo del año entre esos días (el bruto, con lo que integra, en el
*     IMSS; ing_ss en el ISSSTE); el piso y el techo se aplican a esa base diaria, y cada cuota se cobra por esos días.
*   Qué significan los valores: dias_cot = 360 × meses con sueldo / 6. Va de 60 a 360 y vale 0 para quien no cotiza. Quien tiene sueldo y
*     ningún mes con ingreso en esas claves cotiza 360 días, con aviso en el log.
*   Por qué: la ley fija el piso y el techo por día de salario (artículo 28 de la Ley del Seguro Social; artículos 12 y 17 de la Ley del
*     ISSSTE) y cobra por día cotizado. Antes la base era ing_ss/360 y todo se cobraba por 360 días: a quien tuvo sueldo solo parte del
*     año se le cobraba el piso de un salario mínimo por el año entero.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: todas las cuotas de §6.1, la cuota social federal e Infonavit. Viaja en households.dta y, por PerfilesSim.do, en
*     master/perfiles<año>.dta, donde lo lee ISR_Mod.do.
*   Límite: un mes con sueldo cuenta completo; la encuesta no dice cuántos días de ese mes se trabajaron.
local orden_previo : sortedby
tempvar orden_cot
tempfile meses_ss
g long `orden_cot' = _n
preserve
use folioviv foliohog numren clave ing_1 ing_2 ing_3 ing_4 ing_5 ing_6 using "`dir_enigh'/ingresos.dta", clear
keep if clave == "P001" | clave == "P011" | clave == "P006" | clave == "P014" | clave == "P018"
replace numren = "01" if numren == ""
collapse (sum) ing_1 ing_2 ing_3 ing_4 ing_5 ing_6, by(folioviv foliohog numren)
g byte meses_ss = (ing_1 > 0) + (ing_2 > 0) + (ing_3 > 0) + (ing_4 > 0) + (ing_5 > 0) + (ing_6 > 0)
keep folioviv foliohog numren meses_ss
save `meses_ss'
restore
merge 1:1 (folioviv foliohog numren) using `meses_ss', nogen keep(master match)
sort `orden_cot'
if "`orden_previo'" != "" sort `orden_previo', stable
quietly count if ing_ss > 0 & ing_ss != . & !(meses_ss >= 1 & meses_ss <= 6)
if r(N) > 0 noisily _log aviso, tipo(Nota) texto("Households: `r(N)' registros con sueldo y ningún mes con ingreso; cotizan 360 días") ref("Households §6.1")
g double dias_cot = 360*cond(meses_ss >= 1 & meses_ss <= 6, meses_ss, 6)/6 if ing_ss > 0 & ing_ss != .
replace dias_cot = 0 if dias_cot == .
label var dias_cot "Días cotizados en el año (360 × meses con sueldo / 6; 0 si no cotiza)"
drop meses_ss

* Salario Base de Cotizacion: IMSS, sobre el sueldo bruto (qué integra, cómo cierra y límites: §6.0, _hh_base_imss) *
_hh_base_imss `smg' `smdf' `Tinfonavit' `isalud' `iretiro'
local imss_vueltas = r(vueltas)
g sbc = imss_base if (formal == 1 | formal == 3 | formal == 4 | formal == 6) & ing_ss > 0 & ing_ss != .

* Sueldo Basico: ISSSTE. Sigue sobre ing_ss, lo que la persona recibe: la encuesta no trae el sueldo básico (Ricardo Cantú, 30-dic-2026)
replace sbc = ing_ss/dias_cot if (formal == 2 | formal == 5) & ing_ss > 0 & ing_ss != .
replace sbc = `smg' if sbc > 0 & sbc < `smg' & (formal == 2 | formal == 5)
replace sbc = 10*`smdf' if sbc > 10*`smdf' & (formal == 2 | formal == 5) & ing_ss > 0 & ing_ss != .

* Ajustes
replace sbc = 0 if formal == 0 | sbc == .
replace dias_cot = 0 if sbc == 0

* IMSS: los siete renglones de la ley (§6). El Gobierno Federal paga por quien tiene IMSS o Pemex
tempvar imss_aplica imss_federal
g byte `imss_aplica' = inlist(formal, 1, 3, 4, 6)
g byte `imss_federal' = inlist(formal, 1, 3)
_cuotas_imss gmasg gmpen invyv riesg guard cesty cuota, base(sbc) dias(dias_cot) aplica(`imss_aplica') federal(`imss_federal') ///
	uma(`smdf') smg(`smg') isalud(`isalud') iretiro(`iretiro')

* INFONAVIT *
g infonavit = sbc*`Tinfonavit'/100*dias_cot if (formal == 1 | formal == 3 | formal == 4 | formal == 6)
replace infonavit = 0 if infonavit == .

* ISSSTE *
g fondoP = sbc*CSS_ISSSTE[1,1]/100*dias_cot if (formal == 2 | formal == 5)
g fondoT = sbc*CSS_ISSSTE[1,2]/100*dias_cot if (formal == 2 | formal == 5)
g fondoF = CSS_ISSSTE[1,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g pensjP = sbc*CSS_ISSSTE[2,1]/100*dias_cot if (formal == 2 | formal == 5)
g pensjT = sbc*CSS_ISSSTE[2,2]/100*dias_cot if (formal == 2 | formal == 5)
g pensjF = CSS_ISSSTE[2,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g segriP = sbc*CSS_ISSSTE[3,1]/100*dias_cot if (formal == 2 | formal == 5)
g segriT = sbc*CSS_ISSSTE[3,2]/100*dias_cot if (formal == 2 | formal == 5)
g segriF = CSS_ISSSTE[3,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g prespP = sbc*CSS_ISSSTE[4,1]/100*dias_cot if (formal == 2 | formal == 5)
g prespT = sbc*CSS_ISSSTE[4,2]/100*dias_cot if (formal == 2 | formal == 5)
g prespF = CSS_ISSSTE[4,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g servsP = sbc*CSS_ISSSTE[5,1]/100*dias_cot if (formal == 2 | formal == 5)
g servsT = sbc*CSS_ISSSTE[5,2]/100*dias_cot if (formal == 2 | formal == 5)
g servsF = CSS_ISSSTE[5,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g adminP = sbc*CSS_ISSSTE[6,1]/100*dias_cot if (formal == 2 | formal == 5)
g adminT = sbc*CSS_ISSSTE[6,2]/100*dias_cot if (formal == 2 | formal == 5)
g adminF = CSS_ISSSTE[6,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g cestaP = sbc*CSS_ISSSTE[7,1]/100*dias_cot if (formal == 2 | formal == 5)
g cestaT = sbc*CSS_ISSSTE[7,2]/100*dias_cot if (formal == 2 | formal == 5)
g cestaF = CSS_ISSSTE[7,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

g fovivP = sbc*CSS_ISSSTE[8,1]/100*dias_cot if (formal == 2 | formal == 5)
g fovivT = sbc*CSS_ISSSTE[8,2]/100*dias_cot if (formal == 2 | formal == 5)
g fovivF = CSS_ISSSTE[8,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal == 2) & sbc > 0

* TOTALES *
* Qué hace: suma los ramos por su nombre (siete del IMSS y ocho del ISSSTE), los mismos y en el mismo orden que antes.
* Por qué: antes sumaba con comodín (*T, *P, *F), y ahí entraba cualquier variable temporal de Stata cuyo nombre terminara en esa letra.
*   En una prueba de la base nueva entró el número de renglón: las cuotas dieron 65.9 % del PIB.
* Cuándo cambió: 31-dic-2026, con la base del IMSS sobre el sueldo bruto. Dónde se usa: todo lo que sigue de cuotas.
local ramos "gmasg gmpen invyv riesg guard cesty cuota fondo pensj segri presp servs admin cesta foviv"
foreach q in T P F {
	local ramos`q' ""
	foreach k of local ramos {
		local ramos`q' "`ramos`q'' `k'`q'"
	}
}
egen double cuotasT = rsum(`ramosT')
label var cuotasT "Seguridad social (trabajadores)"

egen double cuotasP = rsum(`ramosP')
label var cuotasP "Seguridad social (patrón)"

egen double cuotasF = rsum(`ramosF')
label var cuotasF "Seguridad social (federación)"

egen double cuotasTP = rsum(cuotasP cuotasT)
label var cuotasTP "Seguridad social (trabajadores y patrón)"

* 8.16b (cuotas_por_sector = on; CUAD-1 Tabla 1b): la cuota social y las aportaciones del gobierno federal (cuotasF) las paga S.13 a IMSS/ISSSTE (D.73/D.62
* dentro del gobierno general): no son contribucion de las personas y salen de cuotasTPF. Con off (v8.15.3) siguen dentro. *
if "$cuotas_por_sector" == "on" egen double cuotasTPF = rsum(cuotasP cuotasT)
else egen double cuotasTPF = rsum(cuotasP cuotasT cuotasF)
label var cuotasTPF "Contribuciones a la seguridad social (trabajador + patron + infonavit; cuota social federal fuera con cuotas_por_sector = on)"

replace cuotasTPF = cuotasTPF + infonavit

* 8.16b: componentes por sector receptor para NTA.do (cuotas_por_sector = on; CSI f.117 R/P): retiro, cesantia y vejez (Afores y PENSIONISSSTE: S.12),
* vivienda (Infonavit y FOVISSSTE: S.12) y seguros sociales (salud, invalidez, riesgos, guarderias, servicios: IMSS e ISSSTE, S.13) *
egen double cuotasRCV = rsum(cestyP cestyT adminP adminT cestaP cestaT)
label var cuotasRCV "Cuotas de retiro, cesantia en edad avanzada y vejez (IMSS RCV, ISSSTE retiro y cesantia): receptor S.12 (Afores)"
egen double cuotasViv = rsum(infonavit fovivP fovivT)
label var cuotasViv "Cuotas de vivienda (Infonavit, FOVISSSTE): receptor S.12"
tempvar fovivPT
egen double `fovivPT' = rsum(fovivP fovivT)
g double cuotasSeg = cuotasTP - cuotasRCV - `fovivPT'
label var cuotasSeg "Cuotas de los seguros sociales (salud, invalidez, riesgos, guarderias, servicios): receptor S.13 (IMSS, ISSSTE)"

* IMSS *
g cuotasIMSS = cuotasTP if formal2 == 1
replace cuotasIMSS = 0 if cuotasIMSS == .

* ISSSTE *
g cuotasISSSTE = cuotasTP if formal2 == 2
replace cuotasISSSTE = 0 if cuotasISSSTE == .

* Lo que se compara con la cifra observada, concepto contra concepto.
*   Qué hace: separa, de lo que da la ley, la parte que mide cada cifra observada, y deja el resto en un renglón aparte.
*   Qué significan los valores:
*     cuotasIMSSobs, los seguros del IMSS (cuotasSeg), del patrón y del trabajador, sin retiro, cesantía y vejez ni vivienda. La Ley de
*       Ingresos (artículo 1, rubro 2) lleva en renglones aparte las aportaciones de vivienda (21), las cuotas para el seguro social (22) y
*       las de ahorro para el retiro (23). La de 2024 (DOF, 13-nov-2023) pone 535,254.7 millones en la 22 y cero en la 21 y la 23: ese
*       dinero va al Infonavit y a las Afores.
*     cuotasISSSTEobs, la parte del patrón: salud, riesgos, invalidez y vida, servicios sociales, y cesantía y vejez. Sin el 2 % de
*       retiro, sin vivienda y sin la cuota del trabajador; el ahorro solidario no está en el modelo.
*     cuotasRVT, lo demás que pagan esas mismas personas: retiro, cesantía y vejez e Infonavit en el IMSS; 2 % de retiro, vivienda y
*       cuota del trabajador en el ISSSTE. No tiene cifra observada propia en este cuadro.
*     cuotasFEDSEG, la parte federal de los seguros del IMSS: enfermedades y maternidad, pensionados, invalidez y vida, riesgos y guarderías.
*     cuotasFEDRET, la parte federal del retiro del IMSS: la cuota social y la aportación a cesantía y vejez. Las dos suman cuotasFED.
*   Por qué: antes el IMSS se comparaba con retiro, cesantía y vejez dentro, y el ISSSTE, completo, contra una resta con tarifas eléctricas.
*     La cuota federal se comparaba completa contra programas que no traían el retiro.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026, IMSS e ISSSTE; 1-ene-2027, la Federación en dos renglones. Ricardo Cantú.
*   Dónde se usa: solo en el cuadro 3.2.1; se borran después. Lo que paga cada persona (cuotasTPF, cuotasTP, cuotasRCV, cuotasViv,
*     cuotasIMSS y cuotasISSSTE) no cambia. ISR_Mod.do §6.1 aplica el mismo criterio a las cuotas del IMSS.
g double cuotasIMSSobs = cond(formal2 == 1, cuotasSeg, 0)
egen double cuotasISSSTEobs = rsum(fondoP pensjP segriP prespP servsP cestaP) if formal2 == 2
replace cuotasISSSTEobs = 0 if cuotasISSSTEobs == .
g double cuotasRVT = cond(inlist(formal2, 1, 2), cuotasTP + infonavit - cuotasIMSSobs - cuotasISSSTEobs, 0)
foreach k in IMSSobs ISSSTEobs RVT {
	tabstat cuotas`k' [aw=factor], stat(sum) f(%20.0fc) save
	tempname SBC`k'
	matrix `SBC`k'' = r(StatTotal)
}

* Federación IMSS *
g cuotasFED = cuotasF if formal2 == 1
replace cuotasFED = 0 if cuotasFED == .
tabstat cuotasFED [aw=factor], stat(sum) f(%20.0fc) save
tempname SBCFED
matrix `SBCFED' = r(StatTotal)

* Sus dos partes, cada una contra los programas del ramo 19 que miden lo mismo (qué es cada una, arriba)
egen double cuotasFEDSEG = rsum(gmasgF gmpenF invyvF riesgF guardF) if formal2 == 1
egen double cuotasFEDRET = rsum(cestyF cuotaF) if formal2 == 1
foreach k in FEDSEG FEDRET {
	replace cuotas`k' = 0 if cuotas`k' == .
	tabstat cuotas`k' [aw=factor], stat(sum) f(%20.0fc) save
	tempname SBC`k'
	matrix `SBC`k'' = r(StatTotal)
}
if reldif(`SBCFEDSEG'[1,1] + `SBCFEDRET'[1,1], `SBCFED'[1,1]) > 1e-9 {
	noisily _log aviso, tipo(FLAG) texto("Households: los dos renglones de la Federación no suman la cuota federal del IMSS; revisar §6.1") ref("cuadro 3.2.1") rojo
}

* Solo para la nota del total: la cuota del trabajador, que el total de la encuesta incluye, y la federal, que no. De todos los regímenes
foreach k in T F {
	tabstat cuotas`k' [aw=factor], stat(sum) f(%20.0fc) save
	tempname SBCTODO`k'
	matrix `SBCTODO`k'' = r(StatTotal)
}

* Imputado *
g cuotasIMP = cuotasTPF if formal == 6
replace cuotasIMP = 0 if cuotasIMP == .
tabstat cuotasIMP [aw=factor], stat(sum) f(%20.0fc) save
tempname SBCIMP
matrix `SBCIMP' = r(StatTotal)

* Otros *
g cuotasOTR = cuotasTPF if formal == 3 | formal == 4 | formal == 5 | (formal2 != 1 & formal == 1) | (formal2 != 2 & formal == 2)
replace cuotasOTR = 0 if cuotasOTR == .
tabstat cuotasOTR [aw=factor], stat(sum) f(%20.0fc) save
tempname SBCOTR
matrix `SBCOTR' = r(StatTotal)

* Total *
tabstat cuotasTPF [aw=factor], stat(sum) f(%20.0fc) save
tempname SBCTOTAL
matrix `SBCTOTAL' = r(StatTotal)

* Seguridad social *
noisily _log seccion "3.2.1" "Contribuciones a la seguridad social" ref("CUAD-0 §4")
noisily _log cuadro clear
noisily _log cuadro col, titulo("Concepto") flex
noisily _log cuadro col, titulo("Gini") fmt(%6.3f)
noisily _log cuadro col, titulo("`enigh'") fmt(%7.3f)
noisily _log cuadro col, titulo("Macro") fmt(%7.3f)
noisily _log cuadro col, titulo("Dif %") fmt(%7.1f)

* IMSS: los seguros, sin retiro, cesantía y vejez ni vivienda, contra las cuotas obrero-patronales de la Ley de Ingresos
Gini cuotasIMSSobs, hogar(folioviv foliohog) factor(factor)
local gini_cuotasIMSS = r(gini_cuotasIMSSobs)
escalar pctpib IMSSCSSSCNPIB = `CuotasIMSS'/`PIBSCN'*100
escalar pctpib IMSSCSSHHSPIB = `SBCIMSSobs'[1,1]/`PIBSCN'*100
escalar pctpib giniIMSSCSS = `gini_cuotasIMSS'
escalar pct DifIMSSCSS = (`SBCIMSSobs'[1,1]/`CuotasIMSS'-1)*100
noisily _log cuadro fila "IMSS, sin retiro ni vivienda" "giniIMSSCSS" "IMSSCSSHHSPIB" "IMSSCSSSCNPIB" "DifIMSSCSS"

* ISSSTE: lo que paga el patrón contra lo que el ISSSTE recibe de las dependencias y demás patrones (§1.3)
Gini cuotasISSSTEobs, hogar(folioviv foliohog) factor(factor)
local gini_cuotasISSSTE = r(gini_cuotasISSSTEobs)
escalar pctpib ISSSTECSSSCNPIB = `AportISSSTE'/`PIBSCN'*100
escalar pctpib ISSSTECSSHHSPIB = `SBCISSSTEobs'[1,1]/`PIBSCN'*100
escalar pctpib giniISSSTECSS = `gini_cuotasISSSTE'
escalar pct DifISSSTECSS = (`SBCISSSTEobs'[1,1]/`AportISSSTE'-1)*100
noisily _log cuadro fila "ISSSTE, lo que pagan dependencias y demás patrones" "giniISSSTECSS" "ISSSTECSSHHSPIB" "ISSSTECSSSCNPIB" "DifISSSTECSS"

* Lo demás que pagan las personas del IMSS y del ISSSTE: no tiene cifra observada propia; en lo macro va dentro de «Otros regímenes», el residuo
Gini cuotasRVT, hogar(folioviv foliohog) factor(factor)
local gini_cuotasRVT = r(gini_cuotasRVT)
escalar pctpib RVTCSSHHSPIB = `SBCRVT'[1,1]/`PIBSCN'*100
escalar pctpib giniRVTCSS = `gini_cuotasRVT'
noisily _log cuadro fila "Retiro y vivienda, y cuota del trabajador al ISSSTE" "giniRVTCSS" "RVTCSSHHSPIB" "—" "—"
drop cuotasIMSSobs cuotasISSSTEobs cuotasRVT

* Federación. Los escalares FEDCSS, que ya se exportaban al libro, son la suma de los dos renglones: conservan su nombre y no salen en el cuadro
Gini cuotasFED, hogar(folioviv foliohog) factor(factor)
local gini_cuotasFED = r(gini_cuotasFED)
escalar pctpib FEDCSSSCNPIB = (`FedSeg'+`FedRet')/`PIBSCN'*100
escalar pctpib FEDCSSHHSPIB = `SBCFED'[1,1]/`PIBSCN'*100
escalar pctpib giniFEDCSS = `gini_cuotasFED'
escalar pct DifFEDCSS = (`SBCFED'[1,1]/(`FedSeg'+`FedRet')-1)*100

Gini cuotasFEDSEG, hogar(folioviv foliohog) factor(factor)
local gini_cuotasFEDSEG = r(gini_cuotasFEDSEG)
escalar pctpib FEDSEGCSSSCNPIB = `FedSeg'/`PIBSCN'*100
escalar pctpib FEDSEGCSSHHSPIB = `SBCFEDSEG'[1,1]/`PIBSCN'*100
escalar pctpib giniFEDSEGCSS = `gini_cuotasFEDSEG'
escalar pct DifFEDSEGCSS = (`SBCFEDSEG'[1,1]/`FedSeg'-1)*100
noisily _log cuadro fila "Federación, seguros del IMSS" "giniFEDSEGCSS" "FEDSEGCSSHHSPIB" "FEDSEGCSSSCNPIB" "DifFEDSEGCSS"

Gini cuotasFEDRET, hogar(folioviv foliohog) factor(factor)
local gini_cuotasFEDRET = r(gini_cuotasFEDRET)
escalar pctpib FEDRETCSSSCNPIB = `FedRet'/`PIBSCN'*100
escalar pctpib FEDRETCSSHHSPIB = `SBCFEDRET'[1,1]/`PIBSCN'*100
escalar pctpib giniFEDRETCSS = `gini_cuotasFEDRET'
escalar pct DifFEDRETCSS = (`SBCFEDRET'[1,1]/`FedRet'-1)*100
noisily _log cuadro fila "Federación, retiro del IMSS" "giniFEDRETCSS" "FEDRETCSSHHSPIB" "FEDRETCSSSCNPIB" "DifFEDRETCSS"
drop cuotasFEDSEG cuotasFEDRET

* Otros
Gini cuotasOTR, hogar(folioviv foliohog) factor(factor)
local gini_cuotasOTR = r(gini_cuotasOTR)
* La cifra macro es el residuo.
*   Qué hace: a las contribuciones de los patrones, D.121, les resta las cuotas del IMSS y lo que recibe el ISSSTE de sus patrones.
*   Por qué: no resta los programas de seguridad social del ramo 19. Son gasto del gobierno federal, no contribuciones, y no están en D.121:
*     restarlos dejaba el residuo 0.569 puntos del PIB abajo en 2024.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027, Ricardo Cantú. Ese día también pasó a restar todo lo que recibe el ISSSTE.
*   Dónde se usa: renglón «Otros regímenes» del cuadro 3.2.1. No entra al reparto entre personas ni al total.
escalar pctpib OTROCSSSCNPIB = (`SSEmpleadores'-`AportISSSTE'-`CuotasIMSS')/`PIBSCN'*100
escalar pctpib OTROCSSHHSPIB = (`SBCOTR'[1,1])/`PIBSCN'*100
escalar pctpib giniOTROCSS = `gini_cuotasOTR'
escalar pct DifOTROCSS = ((`SBCOTR'[1,1])/(`SSEmpleadores'-`AportISSSTE'-`CuotasIMSS')-1)*100
noisily _log cuadro fila "Otros regímenes" "giniOTROCSS" "OTROCSSHHSPIB" "OTROCSSSCNPIB" "DifOTROCSS"

* Independientes y otros sin institución, con tasas del IMSS.
*   Qué hace: imprime lo que pagarían con las tasas del IMSS, sin cifra observada.
*   Por qué: antes se llamaba «Contribuciones imputadas» y se comparaba con D.122 del INEGI, que mide otra cosa: las prestaciones que el
*     patrón paga directo a sus trabajadores, sin pasar por una institución de seguridad social. Aquí no hay patrón.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027, Ricardo Cantú.
*   Dónde se usa: IMPCSSSCNPIB sigue siendo D.122 y va en la nota. DifIMPCSS queda vacío, para que el libro lo encuentre.
Gini cuotasIMP, hogar(folioviv foliohog) factor(factor)
local gini_cuotasIMP = r(gini_cuotasIMP)
escalar pctpib IMPCSSSCNPIB = `SSImputada'/`PIBSCN'*100
escalar pctpib IMPCSSHHSPIB = (`SBCIMP'[1,1])/`PIBSCN'*100
escalar pctpib giniIMPCSS = `gini_cuotasIMP'
escalar pct DifIMPCSS = .
noisily _log cuadro fila "Independientes y otros sin institución, con tasas del IMSS" "giniIMPCSS" "IMPCSSHHSPIB" "—" "—"

* Cuotas a la Seguridad Social
Gini cuotasTPF, hogar(folioviv foliohog) factor(factor)
local gini_cuotasTPF = r(gini_cuotasTPF)
escalar pctpib CSSESCNPIB = (`SSEmpleadores'+`SSImputada')/`PIBSCN'*100
escalar pctpib CSSEHHSPIB = (`SBCTOTAL'[1,1])/`PIBSCN'*100
escalar pct DifCSSE = ((`SBCTOTAL'[1,1])/(`SSEmpleadores'+`SSImputada')-1)*100
escalar pctpib giniCSSE = `gini_cuotasTPF'
noisily _log cuadro fila "(=) Cuotas a la seguridad social" "giniCSSE" "CSSEHHSPIB" "CSSESCNPIB" "DifCSSE", sep negrita
* Notas: qué mide cada cifra macro, qué no se compara y cuánto es. Los montos, en miles de millones de pesos, salen de los locales de arriba
foreach k in fed_sal fed_ris fed_fam AportISSSTE AportPEF SSImputada {
	local n_`k' = cond(``k'' == ., "sin dato", strtrim(string(``k''/1e9, "%12.1fc")))
}
foreach k in T F {
	local n_todo`k' = strtrim(string(`SBCTODO`k''[1,1]/`PIBSCN'*100, "%9.3f"))
}
foreach k in RVTCSSHHSPIB IMPCSSHHSPIB {
	local n_`k' = strtrim(string(scalar(`k'), "%9.3f"))
}
* estado «estimado» (1-ene-2027): el ISSSTE no publica junta esta cifra; sale de su nómina básica por la tasa de ley. La cuenta está en issste-aportaciones.csv.
local issste_sello = cond("`issste_estado'" == "POR CONFIRMAR", ", POR CONFIRMAR en `issste_fuente'", cond("`issste_estado'" == "estimado", ", estimados con su nómina básica y las tasas de ley", ""))
if `AportISSSTE' == . local issste_nota "No hay cifra de lo que el ISSSTE recibió en `anioenigh', así que tampoco hay residuo."
else local issste_nota "La cifra macro es lo que recibe de dependencias y demás patrones, `n_AportISSSTE' miles de millones de pesos`issste_sello'. Son los mismos seguros, sin el 2 % de retiro."
noisily _log cuadro nota "IMSS: cuotas obrero-patronales de la Ley de Ingresos, que no traen retiro, cesantía y vejez ni vivienda."
noisily _log cuadro nota "ISSSTE: el modelo suma salud, riesgos, invalidez y vida, servicios sociales, y cesantía y vejez. `issste_nota' El Presupuesto identifica `n_AportPEF'."
noisily _log cuadro nota "Retiro y vivienda, y cuota del trabajador al ISSSTE: las pagan las mismas personas; su cifra macro va dentro de Otros regímenes, que es el residuo."
noisily _log cuadro nota "Federación: ramo 19, claves de 2024. Seguros del IMSS, T001 y T002; retiro del IMSS, J012 y J011. No están en estos renglones, en miles de millones de pesos: salud del ISSSTE, T006, `n_fed_sal'; retiro del ISSSTE, J022, `n_fed_ris'; salud para la familia, T003, `n_fed_fam'."
noisily _log cuadro nota "Independientes y otros sin institución: lo que pagarían con las tasas del IMSS. El INEGI registra `n_SSImputada' miles de millones de pesos de contribuciones imputadas, D.122. No se comparan: son prestaciones que el patrón paga directo a sus trabajadores."
if "$cuotas_por_sector" == "on" noisily _log cuadro nota "El total se compara con D.121 más D.122. Queda fuera toda la cuota federal del modelo, `n_todoF' % del PIB, que es gasto del gobierno. Dentro del total, sin cifra macro propia: retiro y vivienda, `n_RVTCSSHHSPIB', e independientes, `n_IMPCSSHHSPIB'. También trae la cuota del trabajador, `n_todoT', que el INEGI cuenta en la remuneración y no en D.121."
noisily _log cuadro print, titulo("Contribuciones a la seguridad social por institución, `enigh' vs macro; Dif = ENIGH / macro − 1") unidad("% del PIB `anioenigh'") ref("CUAD-0 §4")


********************************************/
** 6.2 Ingresos brutos trabajo subordinado **
* Calculo de ISR retenciones por salarios *

* Pre-calcular variables intermedias (optimización)
* La base del IMSS (§6.1) ya se calculó con este ISR y estas cuotas, pero no los suma al ingreso: se suman aquí, una sola vez.
tempvar cuotas_netas ing_grav_base
g double `cuotas_netas' = cuotasTPF - cuotasIMP - cuotasOTR
g double `ing_grav_base' = ing_t4_cap1 - exen_t4_cap1 - `cuotas_netas'
quietly summarize factor if imss_alterna == 1, meanonly
local imss_palt = r(sum)
replace `ing_grav_base' = imss_ingse if imss_alterna == 1		// quien alterna entre dos renglones del subsidio: el mismo de §6.1
_hh_bruto `cuotas_netas' `ing_grav_base'


**********************
** 6.3 ISR salarios **
g isrE = ing_subor - ing_t4_cap1 - (cuotasTPF - cuotasIMP - cuotasOTR) if formal != 0
replace isrE = 0 if isrE == .
label var isrE "ISR retenciones a asalariados"

* Comprobación: el círculo de la base del IMSS cierra, persona por persona.
*   Qué hace: vuelve a armar la base con el ISR de aquí y la cuota del trabajador ya cobrada (cuotasT), y la compara con sbc. Si la de alguien
*     difiere más de 1e-9, en proporción, el módulo se detiene. Quien no tiene renglón de tarifa o de subsidio (categ vacío) va con ISR cero.
*   Por qué: la base se despeja en §6.1 antes de cobrar las cuotas y de calcular este ISR; aquí se confirma que son los mismos.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 30-dic-2026.
*   Dónde se usa: solo aquí. No cambia ninguna cifra; borra las variables de paso de _hh_base_imss.
tempvar imss_error
g double `imss_error' = abs(min(max((imss_integra + cond(categ == "", 0, isrE)*imss_parte + cuotasT*imss_descuenta)/dias_cot, `smg'), 25*`smdf')/sbc - 1) ///
	if inlist(formal, 1, 3, 4, 6) & ing_ss > 0 & ing_ss != .
quietly count if `imss_error' > 1e-9 & inlist(formal, 1, 3, 4, 6) & ing_ss > 0 & ing_ss != .
local imss_abiertos = r(N)
quietly summarize `imss_error', meanonly
local imss_emax = r(max)
if `imss_abiertos' > 0 {
	noisily _log aviso, tipo(GATE) texto("Households: la base del IMSS no cierra con el ISR y las cuotas en `imss_abiertos' registros") ref("Households §6.3") rojo
	exit 459
}
noisily _log aviso, tipo(Nota) texto("Base del IMSS: `imss_vueltas' vueltas, error máximo `=strtrim(string(`imss_emax', "%8.1e"))'; alternan `=strtrim(string(`imss_palt', "%12.0fc"))' personas") ref("Households §6.0")
drop imss_*

tabstat ing_subor cuotasTPF [aw=factor], stats(sum) f(%25.0fc) by(formal) save
tempname GROSS
matrix `GROSS' = r(StatTotal)

tabstat isrE SE [aw=factor] if formal != 0, stats(sum) f(%25.0fc) by(formal) save
tempname GROSSISR
matrix `GROSSISR' = r(StatTotal)


*****************
** 6.4 Results **
noisily _log seccion "3.2.2" "Ingreso bruto salarial e ISR retenido por salarios" ref("CUAD-0 §4")

noisily _log cuadro clear
noisily _log cuadro col, titulo("Concepto") flex
noisily _log cuadro col, titulo("Gini") fmt(%6.3f)
noisily _log cuadro col, titulo("`enigh'") fmt(%7.3f)
noisily _log cuadro col, titulo("Macro") fmt(%7.3f)
noisily _log cuadro col, titulo("Dif %") fmt(%7.1f)

* Remuneración a asalariados
Gini ing_subor, hogar(folioviv foliohog) factor(factor)
local gini_ing_subor = r(gini_ing_subor)
escalar pctpib YBSCNPIB = (`RemSal'/`PIBSCN'*100)
escalar pctpib YBHHSPIB = ((`GROSS'[1,1]-`GROSS'[1,2])/`PIBSCN'*100)
escalar pctpib giniYB = `gini_ing_subor'
escalar pct DifYB = (((`GROSS'[1,1]-`GROSS'[1,2])/`RemSal'-1)*100)
noisily _log cuadro fila "Remuneración de los asalariados" "giniYB" "YBHHSPIB" "YBSCNPIB" "DifYB"

* CSS
escalar pctpib CSSCNPIB = (`SSEmpleadores'+`SSImputada')/`PIBSCN'*100
escalar pctpib CSSHHSPIB = (`GROSS'[1,2]/`PIBSCN'*100)
escalar pctpib giniCSS = `gini_cuotasTPF'
escalar pct DifCSS = ((`GROSS'[1,2]/(`SSEmpleadores'+`SSImputada'))-1)*100
noisily _log cuadro fila "Contribuciones a la seguridad social" "giniCSS" "CSSHHSPIB" "CSSCNPIB" "DifCSS"

* ISR retenciones a asalariados
Gini isrE, hogar(folioviv foliohog) factor(factor)
local gini_isrE = r(gini_isrE)
escalar pctpib ISRASSCNPIB = (`ISRSalarios'/`PIBSCN'*100)
escalar pctpib ISRASHHSPIB = (`GROSSISR'[1,1]/`PIBSCN'*100)
escalar pctpib giniISRAS = `gini_isrE'
escalar pct DifISRAS = ((`GROSSISR'[1,1]/`ISRSalarios'-1)*100)
noisily _log cuadro fila "ISR retenido a asalariados" "giniISRAS" "ISRASHHSPIB" "ISRASSCNPIB" "DifISRAS"

* Subsidio al empleo
Gini SE, hogar(folioviv foliohog) factor(factor)
local gini_SE = r(gini_SE)
escalar pctpib SESCNPIB = (`SubsidioEmpleo'/`PIBSCN'*100)
escalar pctpib SEHHSPIB = (`GROSSISR'[1,2]/`PIBSCN'*100)
escalar pctpib giniSE = `gini_SE'
escalar pct DifSE = ((`GROSSISR'[1,2]/`SubsidioEmpleo'-1)*100)
noisily _log cuadro fila "Subsidio al empleo" "giniSE" "SEHHSPIB" "SESCNPIB" "DifSE"
noisily _log cuadro print, titulo("Ingreso bruto salarial e ISR retenido, `enigh' vs macro; Dif = ENIGH / macro − 1") unidad("% del PIB `anioenigh'") ref("CUAD-0 §4")



**********************/
**# 7. COLA DERECHA ***
***********************
if `betamin' > 1 {
	preserve
	*egen double ing_cola = rsum(ing_subor ing_mixto ing_capital)
	egen double ing_cola = rsum(ing_subor)
	local ingreso "ing_cola"
	*local sort "folioviv foliohog numren"
	local sort "folioviv foliohog"
	collapse (sum) `ingreso' ing_capital (mean) factor, by(`sort')
	gsort -`ingreso' `sort' -ing_capital

	g n = sum(factor)
	g lnxi = ln(`ingreso')
	g lnxi2 = ln(`ingreso')*factor
	g lnxm = lnxi*n
	g slnxi = sum(lnxi2)

	g alfa = n/(slnxi - lnxm)
	g beta = alfa / (alfa - 1)

	sort `ingreso' `sort' ing_capital

	local N = _N
	tabstat `ingreso' if beta <= `betamin' & beta > 0, stats(min) save

	tempname R
	matrix `R' = r(StatTotal)
	count if `ingreso' >= `R'[1,1]
	local count = `N' - r(N) + 1
	display `count'

	egen factorn = sum(factor) if `ingreso' >= `R'[1,1]

	g n2 = sum(factor) if `ingreso' >= `R'[1,1]
	g cdfe = n2/factorn * 100

	* Metodo 2 *
	local N1 = _N + 1
	set obs `N1'

	g media = .
	forvalues l = `N1'(-1)`count' {
		local minn = `l' - 1
		summ `ingreso' in `minn'/`l', meanonly
		tempname A
		matrix `A' = r(mean)
		replace media = `A'[1,1] in `minn'
	}

	g cdft = (1-(`R'[1,1]/media)^(`betamin'/(`betamin'-1)))*100 if `ingreso' >= `R'[1,1]
	g pdft = 0 if `ingreso' >= `R'[1,1]

	g cola = 0
	forvalues l = `N1'(-1)`count' {
		local minn = `l' - 1
		local min = cdft in `minn'
		local max = cdft in `l'
		local pdf = `max' - `min'
		replace pdft = `pdf' in `l'
		replace cola = 1 in `l'
	}

	replace pdft = cdft in `count'
	
	local cdfmax = cdft in `N'
	replace pdft = 100 - `cdfmax' in `N1'

	local s`ingreso' = `ingreso' in `N'
	replace `ingreso' = `s`ingreso''*`betamin' in `N1'

	local sfactorn = factorn in `N'
	replace factorn = `sfactorn' in `N1'
	replace cola = 1 in `N1'

	g factor_cola = pdft*factorn/100 if `ingreso' >= `R'[1,1]
	replace factor_cola  = factor if factor_cola  == .
	replace factor_cola  = round(factor_cola)

	tabstat `ingreso' [aw=factor_cola], stats(sum) f(%25.2fc) save

	keep `sort' factor factor_cola cola `ingreso'

	local ingreso_cola = `ingreso'[_N]
	tempfile isr_cola
	save `isr_cola'

	restore
}



************************/
**# 8. FINALIZAR BASE ***
*************************
tempvar ingformalidadmax formalidadmax
egen `ingformalidadmax' = max(ing_total), by(folioviv foliohog numren formal)
g formalmax = formal if ing_total == `ingformalidadmax'

egen `formalidadmax' = max(formalmax), by(folioviv foliohog numren)
replace formalmax = `formalidadmax'

collapse (mean) ing_* exen_* cuotas* infonavit htrab isrE renta deduc_isr SE ///
	(max) factor* sbc dias_cot tot_integ scian formal* tipo_contribuyente sinco hablaind jubilado emp_clasif emp_tam ///
	(min) subor, by(folioviv foliohog numren)
merge 1:1 (folioviv foliohog numren) using "`dir_enigh'/poblacion.dta", nogen ///
	keepusing(sexo edad nivelaprob gradoaprob asis_esc tipoesc nivel grado inst_* disc*)

* Formalidad *
tabstat edad [fw=factor] if ing_subor != 0 | ing_mixto != 0, stat(count) f(%15.0fc) save by(formal)
tempname FORIMSS FORISSSTE FORPemex FOROtro FORISSSTEestatal FORIndependiente INFOR FORTOTMAT
matrix `INFOR' = r(Stat1)
matrix `FORIMSS' = r(Stat2)
matrix `FORISSSTE' = r(Stat3)
matrix `FORPemex' = r(Stat4)
matrix `FOROtro' = r(Stat5)
matrix `FORISSSTEestatal' = r(Stat6)
matrix `FORIndependiente' = r(Stat7)
matrix `FORTOTMAT' = r(StatTotal)

// Formalidad //
di in g "  IMSS " ///
	_col(44) in y %7.1fc `FORIMSS'[1,1]/`FORTOTMAT'[1,1]*100 "%"
di in g "  ISSSTE " ///
	_col(44) in y %7.1fc `FORISSSTE'[1,1]/`FORTOTMAT'[1,1]*100 "%"
di in g "  Pemex " ///
	_col(44) in y %7.1fc `FORPemex'[1,1]/`FORTOTMAT'[1,1]*100 "%"
di in g "  Otro " ///
	_col(44) in y %7.1fc `FOROtro'[1,1]/`FORTOTMAT'[1,1]*100 "%"
di in g "  ISSSTE estatal " ///
	_col(44) in y %7.1fc `FORISSSTEestatal'[1,1]/`FORTOTMAT'[1,1]*100 "%"
di in g "  Independiente " ///
	_col(44) in y %7.1fc `FORIndependiente'[1,1]/`FORTOTMAT'[1,1]*100 "%"
di in g "  Informal " ///
	_col(44) in y %7.1fc `INFOR'[1,1]/`FORTOTMAT'[1,1]*100 "%"


**********************************************
** 8.1 Imputar resultados a la Cola Derecha **
if `betamin' > 1 {
	*merge 1:1 (`sort') using `isr_cola', nogen keepus(factor_cola ing_cola)
	merge m:1 (`sort') using `isr_cola', nogen keepus(factor_cola ing_cola)

	replace `ingreso' = `ingreso_cola' in `=_N'
	replace factor_cola = factor if factor_cola == .

	tabstat factor_cola, stat(sum) f(%20.0fc) save
	tempname POBTOT
	matrix `POBTOT' = r(StatTotal)

	sort `ingreso'
	local topincomes = factor_cola[_N]
	local percentcola = `topincomes'/`POBTOT'[1,1]*100

	tempvar ingresocola
	egen double `ingresocola' = sum(`ingreso'), by(folioviv foliohog)

	tempvar ingpercentcola factorcola
	local ingcola = `ingreso'[_N]
	egen double `ingpercentcola' = sum(`ingreso') in -111/-1 if folioviv != ""
	egen double `factorcola' = sum(factor_cola) in -111/-1 if folioviv != ""

	replace `ingreso' = `ingreso' + `ingcola'*`ingreso'/`ingpercentcola' ///
		in -111/-1 if folioviv != ""
	replace factor_cola = round(factor_cola + `topincomes'*factor_cola/`factorcola') ///
		in -111/-1 if folioviv != ""
	replace isrE = isrE + `ingcola'*`ingreso'/`ingpercentcola'*.3 ///
		in -111/-1 if folioviv != ""

	foreach k of varlist ing_* {
		tabstat `k', stat(max) f(%15.0fc) save
		tempname TOPING
		matrix `TOPING' = r(StatTotal)

		tempvar temp`k'
		egen double `temp`k'' = sum(factor_cola) in -111/-1 if folioviv != "" & `k' != 0
		replace `k' = `k' + `TOPING'[1,1]*`betamin'*factor_cola/`temp`k'' ///
			in -111/-1 if folioviv != "" & `k' != 0
	}
	drop if folioviv == ""

	* Resultados de la Cola Derecha *
	tabstat ing_subor isrE [aw=factor_cola], stat(sum) f(%20.0fc) save by(formal)
	tempname TOP
	matrix `TOP' = r(StatTotal)

	Gini ing_subor, hogar(folioviv foliohog) factor(factor_cola)
	local gini_ing_subor_cola = r(gini_ing_subor)
	
	Gini isrE, hogar(folioviv foliohog) factor(factor_cola)
	local gini_isrE_cola = r(gini_isrE)

	noisily _log seccion "3.2.2b" "Cola derecha, beta = `betamin'"
	noisily _log linea "Hogares en la cola derecha: `=strtrim(string(`percentcola', "%7.3f"))' %"

	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("Gini") fmt(%6.3f)
	noisily _log cuadro col, titulo("`enigh'") fmt(%7.3f)
	noisily _log cuadro col, titulo("Macro") fmt(%7.3f)
	noisily _log cuadro col, titulo("Dif %") fmt(%7.1f)
	noisily _log cuadro fila "Remuneración de los asalariados y contribuciones" "`gini_ing_subor_cola'" "`TOP'[1,1]/`PIBSCN'*100" "(`RemSal'+`SSEmpleadores'+`SSImputada')/`PIBSCN'*100" "(`TOP'[1,1]/(`RemSal'+`SSEmpleadores'+`SSImputada')-1)*100"
	noisily _log cuadro fila "ISR retenido a asalariados" "`gini_isrE_cola'" "`TOP'[1,2]/`PIBSCN'*100" "`ISRSalarios'/`PIBSCN'*100" "(`TOP'[1,2]/`ISRSalarios'-1)*100"
	noisily _log cuadro print, titulo("Cola derecha, beta = `betamin': ingreso bruto salarial, `enigh' vs macro") unidad("% del PIB `anioenigh'")

	g factor_original = factor
	replace factor = factor_cola
}

*********************
** 8.3 Escolaridad **
destring gradoaprob nivelaprob, replace
tostring nivelaprob, replace
g aniosesc = 0 //if nivelaprob == "0"
replace aniosesc = 1 if nivelaprob == "1"
replace aniosesc = gradoaprob + 1 if nivelaprob == "2"
replace aniosesc = gradoaprob + 7 if nivelaprob == "3"
replace aniosesc = gradoaprob + 10 if nivelaprob == "4"
replace aniosesc = gradoaprob + 12 if nivelaprob == "6"
replace aniosesc = gradoaprob + 13 if nivelaprob == "5" | nivelaprob == "7"
replace aniosesc = gradoaprob + 18 if nivelaprob == "8"
replace aniosesc = gradoaprob + 20 if nivelaprob == "9"

replace nivelaprob = trim(nivelaprob)
g escol = 0 if nivelaprob == "0" | nivelaprob == ""
replace escol = 1 if nivelaprob == "1" | nivelaprob == "2" | nivelaprob == "3"
replace escol = 2 if nivelaprob == "4" | nivelaprob == "6"
replace escol = 3 if nivelaprob == "5" | nivelaprob == "7"
replace escol = 4 if nivelaprob == "8" | nivelaprob == "9"
replace escol = 0 if escol == .

* Labels *
label define escol 0 "Sin escolaridad" 1 "Básica" 2 "Media Superior" 3 "Superior" 4 "Posgrado"
label values escol escol
label var escol "Nivel de escolaridad"

label values tipo_contribuyente tipo_contribuyente

label var ing_jubila "Pensiones"
label var ing_subor "Sueldos y salarios"
label var ing_mixto "Ingreso mixto"
label var ing_capital "Renta de la propiedad (D.4 neto S.14)"
label var ing_estim_alqu "Imputación de alquiler"

* v8.15b (oye_en_hub): con "on" (v8.14.0) OyE de la LIF se reparte per capita a las personas ANTES de Altimir; con "off" (firmado) no se crea
* ing_Sector_Publico: OyE (P.11 de Pemex/CFE + D.45) no es ingreso de personas y entra a los Sankeys como fila «Empresas publicas → Gobierno». *
g pob = 1
local OyE = `IMSSpropio'+`ISSSTEpropio'+`CFEpropio'+`Pemexpropio'+`FMP'+`OtrasEmpresas'
if "$oye_en_hub" == "on" {
	Distribucion ing_cap_imss, relativo(pob) macro(`IMSSpropio')
	Distribucion ing_cap_issste, relativo(pob) macro(`ISSSTEpropio')
	Distribucion ing_cap_cfe, relativo(pob) macro(`CFEpropio')
	Distribucion ing_cap_pemex, relativo(pob) macro(`Pemexpropio')
	Distribucion ing_cap_fmp, relativo(pob) macro(`FMP')
	Distribucion ing_cap_otrasempr, relativo(pob) macro(`OtrasEmpresas')
	egen ing_Sector_Publico = rsum(ing_cap_imss ing_cap_issste ing_cap_cfe ing_cap_pemex ing_cap_fmp ing_cap_otrasempr)
	Gini ing_Sector_Publico, hogar(folioviv foliohog) factor(factor)
	local gini_ing_Sector_Publico = r(gini_ing_Sector_Publico)
}
else {
	local gini_ing_Sector_Publico = 0
}


*******************
**# 9. Altimirs ***
*******************
* v8.15b (CUAD-0 firma; principio C: una celda S.14 por variable, sin impuestos embebidos):
*   ing_subor      -> D.1 S.14 (CSI_115 f.71; con suborrow = on, menos los 52.721 del exterior que ing_suborROW vuelve a sumar)
*   ing_mixto      -> B.3n S.14 (f.70): honorarios + negocios propios (+ rentas efectivas con la alternativa rentas_celda = b3n)
*   ing_estim_alqu -> alquiler imputado del INEGI × B.2n / B.2b (rentas_celda = b2n, firmado); con b3n, todo B.2n S.14 (f.69)
*   ing_t4_cap3    -> (B.2b − alquiler imputado) × B.2n / B.2b (rentas_celda = b2n); con el anterior suma B.2n
*   ing_capital    -> Distribucion de D.4 neto S.14 (f.95 R/P − U/A; − D.442 f.103 con cuotas_d614 = neto) ∝ ing_d4_rel (d4_relativo)
*   ing_remesas    -> ROWTrans BIE (transferencias netas del exterior), como en v8.14.0; D.752 S.14 (1,188.474) se reporta
* yk_ancla = actual reproduce las formulas de v8.14.0 para el capital (ExNOpSoc residuo BIE + impuestos − OyE; ExNOpHog + impuestos) y rompe
* los gates de §9.1 (declarado). cap4..cap9 fuera de ing_mixto quedan con factor 1 (fuera de Yl/Yk; siguen en ing_bruto_tax). *
tabstat ing_subor ing_mixto ing_estim_alqu ing_remesas ing_t4_cap3 ing_d4_rel ing_capital [aw=factor], stat(sum) f(%20.0fc) save
tempname ALTIMIR0
matrix `ALTIMIR0' = r(StatTotal)
local D1Hog = `D1HogS14' - cond("$suborrow" == "on", `RemRowU', 0)
local cap3b2n = cond("$rentas_celda" == "b2n", "ing_t4_cap3", "")
scalar TaltimirSal = `D1Hog'/`ALTIMIR0'[1,1]
scalar TaltimirSelf = `MixAncla'/`ALTIMIR0'[1,2]
scalar TaltimirROWTrans = `ROWTrans'/`ALTIMIR0'[1,4]
local MacroCap = `D4Hog'
local B2nHog = `ExNOpHogS14'
if "$yk_ancla" == "actual" {
	local B2nHog = `ExNOpHog' ///
		+`ImpNetProduccionK'*(`ExNOpHog')/(`MixKN'+`ExNOpSoc'+`ExNOpHog') ///
		+`ImpNetProductos'*(`ExNOpHog')/(`MixKN'+`ExNOpSoc'+`ExNOpHog')
	local MacroCap = `ExNOpSoc' ///
		+`ImpNetProduccionK'*(`ExNOpSoc')/(`MixKN'+`ExNOpSoc'+`ExNOpHog') ///
		+`ImpNetProductos'*(`ExNOpSoc')/(`MixKN'+`ExNOpSoc'+`ExNOpHog') ///
		-`IMSSpropio'-`ISSSTEpropio'-`CFEpropio'-`Pemexpropio'-`FMP'-`OtrasEmpresas'
	noisily _log aviso, tipo(FLAG) texto("Households: yk_ancla = actual ancla el capital al residuo BIE con impuestos embebidos (v8.14.0); los gates de §9.1 no cierran") ref("CUAD-0 §4.0") rojo
}
* Dos factores para el excedente de los hogares: alquiler imputado y rentas cobradas.
*   Qué hace: divide cada ancla (§1.1) entre lo que suma la encuesta. Da un factor antes de depreciación, TaltimirAlquB y TaltimirRentB, y otro
*     después, TaltimirAlqu y TaltimirRent, que es el anterior por DepHog.
*   Qué significan los valores: un factor de 2 duplica lo que reporta la encuesta. DepHog = B.2n / B.2b es la parte del excedente que queda después
*     de la depreciación. Es la misma para los dos, porque el INEGI no publica la de cada uno: por eso la suma sigue siendo B.2n.
*   Por qué: un solo factor, TaltimirHouse, suponía que la encuesta capta igual de bien las dos cosas.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú del 30-dic-2026.
*   Dónde se usa: los factores después de depreciación, en ing_estim_alqu e ing_t4_cap3, abajo; TaltimirRentB, en rentas_cobradas y
*     exen_t4_cap3, que van al ISR (§10). TaltimirAlqu, TaltimirRent y TaltimirRentB viajan como características de households.dta. *
if "$rentas_celda" == "b2n" {
	local DepHog = `B2nHog'/`ExBOpHog'
	local AlqNeto = `AlqImpB'*`DepHog'
	local RentNeta = `RentCobB'*`DepHog'
	* custom: factores de ajuste (razon), no caben en el catalogo de tipos de escalar *
	escalar custom(%7.4f) TaltimirAlquB = `AlqImpB'/`ALTIMIR0'[1,3]
	escalar custom(%7.4f) TaltimirRentB = `RentCobB'/`ALTIMIR0'[1,5]
	escalar custom(%7.4f) TaltimirAlqu = TaltimirAlquB*`DepHog'
	escalar custom(%7.4f) TaltimirRent = TaltimirRentB*`DepHog'
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("Encuesta") fmt(%10.3fc) escala(1e9)
	noisily _log cuadro col, titulo("Ancla bruta") fmt(%11.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% de B.2b") fmt(%9.3f)
	noisily _log cuadro col, titulo("Captación %") fmt(%11.2f)
	noisily _log cuadro col, titulo("Factor") fmt(%7.4f)
	noisily _log cuadro col, titulo("Ancla neta") fmt(%10.3fc) escala(1e9)
	noisily _log cuadro col, titulo("Factor neto") fmt(%11.4f)
	noisily _log cuadro fila "Alquiler imputado" "`ALTIMIR0'[1,3]" "`AlqImpB'" "`=`AlqImpB'/`ExBOpHog'*100'" "`=`ALTIMIR0'[1,3]/`AlqImpB'*100'" "TaltimirAlquB" "`AlqNeto'" "TaltimirAlqu", nota("INEGI, Cuenta Satélite de Vivienda, cuadro CSVM_5")
	noisily _log cuadro fila "Rentas cobradas" "`ALTIMIR0'[1,5]" "`RentCobB'" "`=`RentCobB'/`ExBOpHog'*100'" "`=`ALTIMIR0'[1,5]/`RentCobB'*100'" "TaltimirRentB" "`RentNeta'" "TaltimirRent", nota("B.2b menos alquiler imputado; el ISR toma el monto de «Ancla bruta»")
	noisily _log cuadro fila "Excedente de los hogares" "`=`ALTIMIR0'[1,3] + `ALTIMIR0'[1,5]'" "`ExBOpHog'" "100" "`=(`ALTIMIR0'[1,3] + `ALTIMIR0'[1,5])/`ExBOpHog'*100'" "`=`ExBOpHog'/(`ALTIMIR0'[1,3] + `ALTIMIR0'[1,5])'" "`B2nHog'" "`=`B2nHog'/(`ALTIMIR0'[1,3] + `ALTIMIR0'[1,5])'", sep negrita
	noisily _log cuadro nota "Bruta: antes de depreciación, B.2b. Neta: después, B.2n. Las dos partes llevan la misma depreciación: queda `=strtrim(string(`DepHog'*100, "%6.2f"))' %"
	if `anioenigh' < 2019 noisily _log cuadro nota "B.2b cae `=strtrim(string(`b2bcae', "%5.1f"))' % en 2019 y el alquiler imputado no. Las rentas son `=strtrim(string(`pctrent', "%5.1f"))' % de B.2b en `anioenigh' y `=strtrim(string(`pctrent19', "%5.1f"))' % en 2019. El INEGI no lo explica en los cuadros y aquí no se corrige: las rentas de esta encuesta pueden estar sobrestimadas"
	noisily _log cuadro print, titulo("Alquiler imputado y rentas cobradas: dos anclas contra B.2b, `enigh' `anioenigh'") unidad("MXN `anioenigh', miles de millones") ref("§9")
}
else {
	escalar custom(%7.4f) TaltimirAlqu = `B2nHog'/`ALTIMIR0'[1,3]
}
scalar TaltimirCap = `MacroCap'/`ALTIMIR0'[1,6]
escalar pct D4CoberturaENIGH = `ALTIMIR0'[1,7]/`D4Hog'*100
* 8.16a: Σ motor antes del ancla, factor Altimir y cobertura ENIGH (la Tabla 1 de CUAD-0 viva en el log; _tabla_anclas.ado) *
_tabla_anclas clear
_tabla_anclas add, codigo(D.1) sector(S.14) fuente("CSI_115 · f.71 R/P") valor(`D1Hog') variable(ing_subor) motor(`ALTIMIR0'[1,1]) factor(TaltimirSal) nota("suborrow=$suborrow; factor medio: la brecha se reparte ∝ Y^ε con ε = $altimir_elasticidad (cuadro siguiente)")
_tabla_anclas add, codigo(B.3n) sector(S.14) rotulo("`MixRotulo'") fuente("CSI_115 · f.70 (+ f.99) R/P") valor(`MixAncla') variable(ing_mixto) motor(`ALTIMIR0'[1,2]) factor(TaltimirSelf) nota("ing_mixto_depurado=$ing_mixto_depurado; rentas_celda=$rentas_celda; ing_mixto_ancla=$ing_mixto_ancla; ε = $altimir_elasticidad")
if "$rentas_celda" == "b2n" {
	_tabla_anclas add, codigo(B.2n) sector(S.14) rotulo("Alquiler imputado, neto") fuente("CSVM_5, neto") valor(`AlqNeto') variable(ing_estim_alqu) motor(`ALTIMIR0'[1,3]) factor(TaltimirAlqu) nota("rentas_celda=$rentas_celda: alquiler imputado del INEGI, después de depreciación")
	_tabla_anclas add, codigo(B.2n) sector(S.14) rotulo("Rentas cobradas, netas") fuente("B.2b − CSVM_5, neto") valor(`RentNeta') variable(ing_t4_cap3) motor(`ALTIMIR0'[1,5]) factor(TaltimirRent) nota("rentas_celda=$rentas_celda: lo que resta de B.2b, después de depreciación; con el renglón anterior suma B.2n")
}
else _tabla_anclas add, codigo(B.2n) sector(S.14) fuente("CSI_115 · f.69 R/P") valor(`ExNOpHogS14') variable(ing_estim_alqu) motor(`ALTIMIR0'[1,3]) factor(TaltimirAlqu) nota("rentas_celda=$rentas_celda")
_tabla_anclas add, codigo(D.4) sector(S.14) fuente("CSI_115 · f.95 (− D.442)") valor(`MacroCap') variable(ing_capital) motor(`ALTIMIR0'[1,6]) factor(TaltimirCap) cobertura(D4CoberturaENIGH) nota("d4_relativo=$d4_relativo; Σ motor = relativo ing_d4_rel; cobertura = Σ cap6+cap8 / ancla")
_tabla_anclas add, codigo(ROWTrans) sector(S.2) fuente("BIE 724034 − 724035") valor(`ROWTrans') variable(ing_remesas) motor(`ALTIMIR0'[1,4]) factor(TaltimirROWTrans) nota("transferencias netas del exterior (BIE); D.752 S.14 se reporta aparte")
noisily _tabla_anclas print, motor titulo("Factores Altimir: Σ motor antes del ancla, ancla S.14 y cobertura ENIGH, año `anioenigh'") sello("$scn_sello") unidad("MXN `anioenigh'") ref("CUAD-0 §5")

* rentas_cobradas: las rentas que cobra cada persona, antes de depreciación, en pesos del año de la encuesta.
*   Qué hace: lleva las rentas de la encuesta a la resta de §1.1 con TaltimirRentB. ing_t4_cap3 lleva lo mismo después de depreciación.
*   Por qué: la ley grava la renta cobrada y deja deducir, en lugar de los gastos, 35 % más el predial (LISR, artículo 115). El ISR partía de una
*     renta que ya había descontado la depreciación, y el gasto se restaba dos veces. Por eso la deducción, exen_t4_cap3, también va sobre este
*     monto.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú del 30-dic-2026.
*   Dónde se usa: ing_bruto_tax (§10), la base del ISR de personas físicas. No entra a Yk ni a ingbrutotot, que siguen con ing_t4_cap3. *
g double rentas_cobradas = cond(ing_t4_cap3 == ., 0, ing_t4_cap3)
label var rentas_cobradas "Rentas cobradas, antes de depreciación (base del ISR)"
if "`altimir'" == "yes" {
	noisily _log aviso, tipo(Nota) texto("Altimir = `altimir': los factores del cuadro se aplican a las variables del motor") ref("Households §9")
	replace ing_estim_alqu = ing_estim_alqu*TaltimirAlqu
	replace ing_remesas = ing_remesas*TaltimirROWTrans
	if "$rentas_celda" == "b2n" {
		replace rentas_cobradas = rentas_cobradas*TaltimirRentB
		replace ing_t4_cap3 = ing_t4_cap3*TaltimirRent
		replace exen_t4_cap3 = exen_t4_cap3*TaltimirRentB
	}
	* 8.17.2 (CUAD-3 §4.0, decision 3; del Castillo 2023 p. 238, ecs. 3-4): la brecha ancla − Σ ENIGH de D.1 y de B.3n (+ D.422) se reparte ∝ Y^ε
	* dentro de la celda: Y_i' = Y_i + brecha × Y_i^ε / Σ_j w_j Y_j^ε, es decir g_i = 1 + brecha × Y_i^(ε−1) / Σ_j w_j Y_j^ε. Con ε = 1,
	* g_i = ancla / Σ = Taltimir (uniforme: Altimir 1975/1987) y el codigo toma ese camino literal, byte-identico a v8.17.1 (gate de la sesion).
	* B.2n, D.4 y ROWTrans no llevan ε (D.4 va por d4_relativo entre declarantes). Una sola rutina para las dos celdas. *
	local eps = $altimir_elasticidad
	tempvar gSal gSelf
	foreach c in Sal Self {
		if "`c'" == "Sal" {
			local Yc ing_subor
			local brecha = `D1Hog' - `ALTIMIR0'[1,1]
		}
		else {
			local Yc ing_mixto
			local brecha = `MixAncla' - `ALTIMIR0'[1,2]
		}
		if `eps' == 1 | `brecha' <= 0 {
			g double `g`c'' = Taltimir`c'
			if `eps' != 1 noisily _log aviso, tipo(FLAG) texto("altimir_elasticidad = `eps' sin efecto en `Yc': la ENIGH supera a la celda (brecha ≤ 0), factor uniforme") ref("CUAD-3 §4") rojo
		}
		else if "$altimir_tope" == "off" {
			tempvar yeps
			g double `yeps' = `Yc'^`eps' if `Yc' > 0
			tabstat `yeps' [aw=factor], stat(sum) save
			local SumYeps = r(StatTotal)[1,1]
			g double `g`c'' = 1 + `brecha'*`Yc'^(`eps' - 1)/`SumYeps' if `Yc' > 0
			replace `g`c'' = 1 if `g`c'' == .
			drop `yeps'
		}
		else {
			* libro27 (entregable 3; decisión de Ricardo 2026-12-24): tope en el percentil altimir_tope. Y_cap = percentil de Y (factor) entre las
			* personas con Y > 0 de la celda; g_i = 1 + brecha × min(Y_i, Y_cap)^(ε−1) / Σ_j w_j Y_j min(Y_j, Y_cap)^(ε−1). Quien está arriba de
			* Y_cap recibe el factor del percentil, T = g(Y_cap), y Σ w Y g = ancla por construcción (forma cerrada, sin iteraciones). *
			tempvar yeps ymin ysin
			quietly _pctile `Yc' [fw=factor] if `Yc' > 0, p(`=100*$altimir_tope')
			local Ycap`c' = r(r1)
			* Y missing cuenta como > 0 en Stata y min(., Y_cap) = Y_cap: se excluye para que su g quede en 1, como en la rama sin tope *
			g double `ymin' = min(`Yc', `Ycap`c'') if `Yc' > 0 & `Yc' < .
			g double `yeps' = `Yc'*`ymin'^(`eps' - 1) if `Yc' > 0 & `Yc' < .
			tabstat `yeps' [aw=factor], stat(sum) save
			local SumYeps = r(StatTotal)[1,1]
			g double `g`c'' = 1 + `brecha'*`ymin'^(`eps' - 1)/`SumYeps' if `Yc' > 0 & `Yc' < .
			replace `g`c'' = 1 if `g`c'' == .
			local T`c' = 1 + `brecha'*`Ycap`c''^(`eps' - 1)/`SumYeps'
			* lo que daría sin tope, solo para el aviso *
			replace `yeps' = `Yc'^`eps' if `Yc' > 0
			tabstat `yeps' [aw=factor], stat(sum) save
			g double `ysin' = `Yc'*(1 + `brecha'*`Yc'^(`eps' - 1)/r(StatTotal)[1,1]) if `Yc' > 0
			quietly summarize `ysin', meanonly
			local maxsin`c' = r(max)
			replace `ysin' = `Yc'*`g`c'' if `Yc' > 0
			quietly summarize `ysin', meanonly
			local maxcon`c' = r(max)
			quietly summarize `Yc', meanonly
			local maxenigh`c' = r(max)
			quietly count if `Yc' > `Ycap`c'' & `Yc' < .
			local nreg`c' = r(N)
			quietly summarize factor if `Yc' > `Ycap`c'' & `Yc' < ., meanonly
			local npers`c' = r(sum)
			drop `yeps' `ymin' `ysin'
			noisily _log aviso, tipo(Nota) texto("altimir_tope = $altimir_tope en `Yc': T = `=strtrim(string(`T`c'', "%7.3f"))', `=strtrim(string(`npers`c'', "%12.0fc"))' personas (`nreg`c'' registros) topadas; máximo `=strtrim(string(`maxenigh`c''/1e6, "%9.1fc"))' → `=strtrim(string(`maxsin`c''/1e6, "%9.1fc"))' sin tope → `=strtrim(string(`maxcon`c''/1e6, "%9.1fc"))' millones") ref("CUAD-3 §4.0, nota 24-dic-2026")
		}
	}
	replace ing_subor = ing_subor*`gSal'
	* ing_mixto, sus componentes y sus exenciones (ing_x y exen_x) con el mismo g_i de la persona: los componentes siguen sumando el agregado *
	local mixpat : subinstr global cuad_mixbase "ing_" "*_", all
	foreach k of varlist ing_mixto* `mixpat' {
		replace `k' = `k'*`gSelf'
	}
	if "$rentas_celda" == "b3n" replace rentas_cobradas = cond(ing_t4_cap3 == ., 0, ing_t4_cap3)	// con b3n las rentas van en ing_mixto, con su factor
	* Cuadro CUAD-3 §4: ε por celda y el factor g_i en la mediana, p90 y p99 de Y (g es monotono en Y, asi que sus percentiles son los de Y) *
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Código") ancho(7)
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("ε") fmt(%5.2f)
	noisily _log cuadro col, titulo("Ancla") fmt(%11.3fc) escala(1e9)
	noisily _log cuadro col, titulo("Σ ENIGH") fmt(%11.3fc) escala(1e9)
	noisily _log cuadro col, titulo("Brecha") fmt(%10.3fc) escala(1e9)
	noisily _log cuadro col, titulo("g medio") fmt(%7.4f)
	noisily _log cuadro col, titulo("g p50") fmt(%7.4f)
	noisily _log cuadro col, titulo("g p90") fmt(%7.4f)
	noisily _log cuadro col, titulo("g p99") fmt(%7.4f)
	foreach c in Sal Self {
		if "`c'" == "Sal" {
			local Yc ing_subor
			local cod "D.1"
			local cta "Remuneración de los asalariados"
			local ancla = `D1Hog'
			local sumc = `ALTIMIR0'[1,1]
		}
		else {
			local Yc ing_mixto
			local cod "B.3n"
			local cta "`MixRotulo'"
			local ancla = `MixAncla'
			local sumc = `ALTIMIR0'[1,2]
		}
		_pctile `g`c'' [aw=factor] if `Yc' > 0, p(50 90 99)
		* custom: factores de ajuste (razon), no caben en el catalogo de tipos de escalar *
		escalar custom(%7.4f) CUAD3g`c'P50 = r(r1)
		escalar custom(%7.4f) CUAD3g`c'P90 = r(r2)
		escalar custom(%7.4f) CUAD3g`c'P99 = r(r3)
		noisily _log cuadro fila "`cod'" "`cta'" "`eps'" "`ancla'" "`sumc'" "`=`ancla' - `sumc''" "Taltimir`c'" "CUAD3g`c'P50" "CUAD3g`c'P90" "CUAD3g`c'P99"
	}
	local alqmotor = `ALTIMIR0'[1,3] + cond("$rentas_celda" == "b2n", `ALTIMIR0'[1,5], 0)
	if "$rentas_celda" == "b2n" {
		noisily _log cuadro fila "B.2n" "Alquiler imputado, neto" "1" "`AlqNeto'" "`ALTIMIR0'[1,3]" "`=`AlqNeto' - `ALTIMIR0'[1,3]'" "TaltimirAlqu" "TaltimirAlqu" "TaltimirAlqu" "TaltimirAlqu"
		noisily _log cuadro fila "B.2n" "Rentas cobradas, netas" "1" "`RentNeta'" "`ALTIMIR0'[1,5]" "`=`RentNeta' - `ALTIMIR0'[1,5]'" "TaltimirRent" "TaltimirRent" "TaltimirRent" "TaltimirRent"
	}
	else noisily _log cuadro fila "B.2n" "Excedente neto de operación" "1" "`ExNOpHogS14'" "`alqmotor'" "`=`ExNOpHogS14' - `alqmotor''" "TaltimirAlqu" "TaltimirAlqu" "TaltimirAlqu" "TaltimirAlqu"
	noisily _log cuadro fila "D.4" "Renta de la propiedad" "1" "`MacroCap'" "`ALTIMIR0'[1,6]" "`=`MacroCap' - `ALTIMIR0'[1,6]'" "TaltimirCap" "TaltimirCap" "TaltimirCap" "TaltimirCap", nota("D.4 neto − D.442 − D.422 (b3n_d422): Distribucion ∝ ing_d4_rel entre declarantes, sin ε (sello rojo)")
	noisily _log cuadro nota "g_i = 1 + brecha × Y_i^(ε−1) / Σ_j w_j Y_j^ε (del Castillo 2023, p. 238); con ε = 1, g_i = ancla / Σ ENIGH (Altimir uniforme, v8.17.1)"
	noisily _log cuadro nota "altimir_elasticidad = $altimir_elasticidad (firmado `cuad3_eps_firmado', la que publicó del Castillo 2023, p. 238; Hacienda la comprueba, no la fija); B.2n, D.4 y ROWTrans sin ε"
	noisily _log cuadro nota "La fórmula es la de del Castillo; el tope es del CIEP y él no lo usa"
	if "$altimir_tope" != "off" & `eps' != 1 {
		foreach c in Sal Self {
			if "`T`c''" == "" continue
			local cod = cond("`c'" == "Sal", "D.1", "B.3n")
			noisily _log cuadro nota "altimir_tope = $altimir_tope, `cod': Y_cap `=strtrim(string(`Ycap`c''/1e6, "%9.3fc"))' millones; T = g(Y_cap) `=strtrim(string(`T`c'', "%7.3f"))'; topadas `=strtrim(string(`npers`c'', "%12.0fc"))' personas (`nreg`c'' registros); máx. `=strtrim(string(`maxcon`c''/1e6, "%9.1fc"))' millones (sin tope `=strtrim(string(`maxsin`c''/1e6, "%9.1fc"))')"
		}
	}
	noisily _log cuadro print, titulo("Brecha ENIGH–SCN repartida ∝ Y^ε por celda, sector hogares S.14, año `anioenigh'") unidad("MXN `anioenigh', miles de millones") sello("$scn_sello") ref("CUAD-3 §4")
	escalar custom(%5.2f) CUAD3Elasticidad = `eps'
	* Cifras del texto para personas (02_documentacion/1_como-calcula/1_hogares.md; decisión de Ricardo, 28-dic-2026: ninguna cifra publicada se escribe a
	* mano). Nombres MetH*; NTA.do §9 los escribe con scalarjson en master/<anioenigh>/metodo-hogares.json y 05_scripts/publicar/cifras-metodo.py llena
	* el texto. Solo registran lo que este bloque ya calculó: no cambian ninguna variable. TaltimirSal y TaltimirSelf no se registran (el libro los
	* exporta as-is; el texto los lee de nta-grupoedad.json). Constantes: 1 es el reparto parejo (la rama ε = 1 de arriba) y 1.75 es la
	* elasticidad que publicó del Castillo (2023, p. 238): el texto la cita como suya aunque la del modelo, CUAD3Elasticidad, cambie. El nombre
	* MetHProgresividadMasCercana es de cuando era la que más se acercaba a Hacienda entre las probadas; lo lee cifras-metodo.py. 1-ene-2027. *
	escalar mxn MetHEnighSalarios = `ALTIMIR0'[1,1]
	escalar mxn MetHScnSalarios = `D1Hog'
	escalar mxn MetHEnighNegocios = `ALTIMIR0'[1,2]
	* Rentas y vivienda propia: MetHEnighRentas y MetHFactorRentas siguen siendo los del renglón del texto, que junta las dos; el factor es el medio. Las
	* seis de abajo son las de cada una, después de depreciación, para cuando el texto las separe. 1-ene-2027; decisión de Ricardo Cantú, 30-dic-2026. *
	escalar mxn MetHEnighRentas = `alqmotor'
	escalar custom(%7.4f) MetHFactorRentas = `B2nHog'/`alqmotor'
	if "$rentas_celda" == "b2n" {
		escalar mxn MetHEnighAlquiler = `ALTIMIR0'[1,3]
		escalar mxn MetHScnAlquiler = `AlqNeto'
		escalar custom(%7.4f) MetHFactorAlquiler = TaltimirAlqu
		escalar mxn MetHEnighRentasCobradas = `ALTIMIR0'[1,5]
		escalar mxn MetHScnRentasCobradas = `RentNeta'
		escalar custom(%7.4f) MetHFactorRentasCobradas = TaltimirRent
	}
	escalar mxn MetHEnighRemesas = `ALTIMIR0'[1,4]
	escalar custom(%7.4f) MetHFactorRemesas = TaltimirROWTrans
	escalar mxn MetHScnPropiedad = `MacroCap'
	escalar pct MetHPropiedadCoberturaTecho = ceil(scalar(D4CoberturaENIGH))
	escalar custom(%5.2f) MetHProgresividadPareja = 1
	escalar custom(%5.2f) MetHProgresividadMasCercana = 1.75
	escalar custom(%7.4f) MetHDobleVeces = 2^`eps'
	if "$altimir_tope" != "off" & `eps' != 1 {
		escalar custom(%5.1f) MetHTopePercentil = 100*$altimir_tope
		foreach c in Sal Self {
			if "`T`c''" == "" continue
			local meth = cond("`c'" == "Sal", "Salarios", "Negocios")
			escalar mxn MetHTopeDesde`meth' = `Ycap`c''
			escalar custom(%7.4f) MetHTopeFactor`meth' = `T`c''
			escalar personas MetHTopePersonas`meth' = `npers`c''
			escalar mxn MetHMaxSinTope`meth' = `maxsin`c''
			escalar mxn MetHMaxConTope`meth' = `maxcon`c''
		}
	}
	* Distribucion sobre una variable existente la re-escala por macro/Σ relativo (PerfilesSim la usa asi, con relativo = la misma variable);
	* aqui el relativo es otro (ing_d4_rel), asi que ing_capital se borra y se crea de nuevo = ing_d4_rel × D.4 neto / Σ ing_d4_rel *
	local lab_cap : variable label ing_capital
	drop ing_capital
	Distribucion ing_capital, relativo(ing_d4_rel) macro(`MacroCap')
	label var ing_capital "`lab_cap'"
}
else {
	noisily _log aviso, tipo(FLAG) texto("Households: altimir = no, ingresos crudos ENIGH sin anclas S.14; los gates de §9.1 no cierran") rojo
}


*****************************
**# 10. Re-calculo de ISR ***
*****************************
noisily _log seccion "3.2.3" "Suma de ingresos por individuo y recálculo del ISR" ref("CUAD-1 §4")
* Las rentas entran como rentas_cobradas, antes de depreciación (§9); ing_t4_cap3 es después de depreciación. 1-ene-2027; decisión de Ricardo Cantú. *
egen ing_bruto_tax = rsum(ing_subor ing_t4_cap2 rentas_cobradas ing_t4_cap4 ing_t4_cap5 ///
	ing_t4_cap6 ing_t4_cap7 ing_t4_cap8 ing_t4_cap9)
replace ing_bruto_tax = 0 if ing_bruto_tax < 0
label var ing_bruto_tax "Ingreso gravable"

egen exen_tot = rsum(exen_t4_cap1 exen_t4_cap2 exen_t4_cap3 exen_t4_cap4 exen_t4_cap5 ///
	exen_t4_cap6 exen_t4_cap7 exen_t4_cap8 exen_t4_cap9)
label var exen_tot "Exenciones totales"

* v8.15b: sin particion pf/PM, la base del ISR de personas morales (Titulo II del codigo) son los negocios propios (ya escalados a B.3n con
* ing_mixto); ing_capital (D.4 neto) no entra. Antes, cap2PM/cap3PM (particion por shares del SCN, cap3PM negativo) sumaban aqui.
* FLAG (Ricardo, 2026-10-31): NO es correcto; los negocios propios tributan como PF y el ISR PM es de sociedades, con incidencia a personas
* ∝ d4_relativo (regla P de CUAD-0 Tabla 2). Se declara y se corrige en 8.16 (ISR_Mod/TasasEfectivas), no aqui. *
egen ing_bruto_tpm = rsum(ing_t2_cap1 ing_t2_cap8)
label var ing_bruto_tpm "Ingreso gravable PM"

egen exen_tpm = rsum(exen_t2_cap1 exen_t2_cap8)
label var exen_tpm "Exenciones PM"

** Subsidio al empleo EMPRESAS **
Distribucion SE_empresas, relativo(ing_bruto_tpm) macro(`=`GROSSISR'[1,2]')

*******************************
** 10.1 CALCULO DE ISR FINAL **
g ISR = 0
label var ISR "ISR (f{c i'}sicas y asalariados)"

* Deducciones personales y gastos profesionales *
noisily _log linea "3.2.3.1  Deducciones personales y gastos profesionales"

* 8.16b (isrpm_incidencia = propiedad; FLAG 19 cerrado): los negocios propios (ing_bruto_tpm, P068-P081) tributan como personas fisicas con actividad
* empresarial: entran a la base de la tarifa junto con sus exenciones. El ISR de personas morales es de sociedades y se reparte ∝ ing_d4_rel (§11.3). *
tempvar basepf exenpf
g double `basepf' = ing_bruto_tax + cond("$isrpm_incidencia" == "propiedad", ing_bruto_tpm, 0)
g double `exenpf' = exen_tot + cond("$isrpm_incidencia" == "propiedad", exen_tpm, 0)
g double base_isr_pf = `basepf'
label var base_isr_pf "Base de la tarifa del ISR de personas (ing_bruto_tax + negocios propios con isrpm_incidencia = propiedad): ingreso anual declarado para los rangos del ITAN"

* Limitar deducciones *
replace deduc_isr = 5*`smdf'*360 if 5*`smdf'*360 <= 15/100*`basepf' & deduc_isr >= 5*`smdf'*360
replace deduc_isr = 15/100*`basepf' if 5*`smdf'*360 >= 15/100*`basepf' & deduc_isr >= 15/100*`basepf'

g categF = ""
forvalues j=`=rowsof(ISR)'(-1)1 {
	forvalues k=`=rowsof(SE)'(-1)1 {
		replace categF = "J`j'K`k'" ///
			if (`basepf' - `exenpf' - deduc_isr - (cuotasTPF - cuotasIMP - cuotasOTR)) >= ISR[`j',1] ///
			 & (`basepf' - `exenpf' - deduc_isr - (cuotasTPF - cuotasIMP - cuotasOTR)) <= ISR[`j',2] ///
			 & (`basepf' - `exenpf' - deduc_isr - (cuotasTPF - cuotasIMP - cuotasOTR)) >= SE[`k',1] ///
			 & (`basepf' - `exenpf' - deduc_isr - (cuotasTPF - cuotasIMP - cuotasOTR)) <= SE[`k',2]

		replace ISR = ISR[`j',3] + (ISR[`j',4]/100)*(`basepf' - `exenpf' - deduc_isr - ///
			(cuotasTPF - cuotasIMP - cuotasOTR) - ISR[`j',1]) if categF == "J`j'K`k'"
	}
}


******************
**# 11 PROBITS ***
******************
g formal_probit = formal2 != 0
g rural = substr(folioviv,3,1) == "6"
g edad2 = edad^2
g aniosesc2 = aniosesc^2

tostring scian, replace
replace scian = "9" if scian == "."
g scian2 = substr(scian,1,1)

tostring sinco, replace
replace sinco = "9" if sinco == "."
g sinco2 = substr(sinco,1,1)

replace subor = 2 if subor == .

g prop_subor = ing_subor/(ing_mixto+ing_subor+ing_capital)
replace prop_subor = 0 if prop_subor == .

g prop_mixto = ing_mixto/(ing_mixto+ing_subor+ing_capital)
replace prop_mixto = 0 if prop_mixto == .

g prop_capital = ing_capital/(ing_mixto+ing_subor+ing_capital)
replace prop_capital = 0 if prop_capital == .

foreach k of varlist ing_* {
	replace `k' = 0 if `k' == .
}

replace emp_clasif = 0 if emp_clasif == .
replace emp_tam = 0 if emp_tam == .


***************************************
** 10.2 Probit formalidad (salarios) **
noisily _log linea "3.2.3.2  Probit de formalidad: salarios"
xi: probit formal_probit deduc_isr ///
	edad edad2 i.sexo aniosesc aniosesc2 rural i.sinco2 i.scian2 i.emp_clasif i.emp_tam ///
	if ing_t4_cap1 > 0 & edad >= 16 [pw=factor]
estimates save "${SIMROOT}/master/`anioenigh'/formal_salarios", replace
noisily _log modelo, nombre("Probit de formalidad, salarios") archivo("master/`anioenigh'/formal_salarios.ster")
predict double prob_salarios if e(sample)

* Seleccionar individuo formales (general) *
gsort -formal_probit -prob_salarios folioviv foliohog numren
g formal_accumSAL = sum(factor) if prob_salarios != .
egen formal_SAL = sum(factor) if prob_salarios != .
g prop_salarios = formal_accumSAL/formal_SAL


**************************************
** 10.3 Probit formalidad (fisicas) **
noisily _log linea "3.2.3.3  Probit de formalidad: personas físicas"
* 8.16b (isrpm_incidencia = propiedad): los duenos de negocios propios (ing_bruto_tpm > 0) tambien son personas fisicas con obligacion de ISR *
xi: probit formal_probit deduc_isr ///
	edad edad2 i.sexo aniosesc aniosesc2 rural i.sinco2 i.scian2 i.emp_clasif i.emp_tam ///
	if (ing_t4_cap2 + ing_t4_cap3 + ing_t4_cap4 + ing_t4_cap5 ///
	+ ing_t4_cap6 + ing_t4_cap7 + ing_t4_cap8 + ing_t4_cap9 > 0 | ("$isrpm_incidencia" == "propiedad" & ing_bruto_tpm > 0)) & edad >= 16 [pw=factor]
estimates save "${SIMROOT}/master/`anioenigh'/formal_fisicas", replace
noisily _log modelo, nombre("Probit de formalidad, personas físicas") archivo("master/`anioenigh'/formal_fisicas.ster")
predict double prob_formal if e(sample)

* Seleccionar individuo formales (general) *
gsort -formal_probit -prob_formal folioviv foliohog numren
g formal_accum = sum(factor) if prob_formal != .
egen formal_NAC = sum(factor) if prob_formal != .
g prop_formal = formal_accum/formal_NAC


**************************************
** 10.4 Probit formalidad (morales) **
noisily _log linea "3.2.3.4  Probit de formalidad: personas morales"
xi: probit formal_probit deduc_isr ///
	edad edad2 i.sexo aniosesc aniosesc2 rural i.sinco2 i.scian2 i.emp_clasif i.emp_tam ///
	if ing_bruto_tpm > 0 & edad >= 16 [pw=factor]
estimates save "${SIMROOT}/master/`anioenigh'/formal_morales", replace
noisily _log modelo, nombre("Probit de formalidad, personas morales") archivo("master/`anioenigh'/formal_morales.ster")
predict double prob_moral if e(sample)

* Seleccionar individuo formales (general) *
gsort -formal_probit -prob_moral folioviv foliohog numren
g formal_accumMOR = sum(factor) if prob_moral != .
egen formal_MOR = sum(factor) if prob_moral != .
g prop_moral = formal_accumMOR/formal_MOR


***********************
** 11.1 ISR SALARIOS **
gsort -prob_salarios folioviv foliohog numren
* 8.16b (isras_share; FLAG 27): la parte salarial del ISR es ing_subor / (base − cuotasTPF); con acotado se recorta a [0, 1]. Con libre (v8.15.3) la
* mediana era 1.150 (ing_subor lleva el gross-up de §6 y el denominador resta cuotasTPF) con extremos −1,395.8 y +7,252.1. *
tempvar share isras_pre
g double `share' = ing_subor/(`basepf' - cuotasTPF) if prob_salarios != .
replace `share' = 0 if `share' == . & prob_salarios != .
if "$isras_share" == "acotado" replace `share' = min(max(`share', 0), 1) if prob_salarios != .
g double `isras_pre' = ISR*`share' if prob_salarios != .
replace `isras_pre' = 0 if `isras_pre' == .
g ISR_asalariados = `isras_pre'
label var ISR_asalariados "ISR (retenciones por salarios; isras_share = $isras_share; formales por ancla_formales = $ancla_formales)"

* CUT-OFF (informalidad = corte): formal = los de mayor p hasta N. ancla_formales = imss: N = cotizantes IMSS + ISSSTE del año de la ENIGH; lif: hasta que Σ obligacion = LIF *
g ISR_asa_accum = sum(ISR_asalariados*factor) if prob_salarios != .
g double formal_accumSALN = sum(factor) if prob_salarios != .
local ancla_f "$ancla_formales"
if "`ancla_f'" == "imss" {
	* Puestos afiliados al IMSS + trabajadores activos del ISSSTE al 31-dic del año de la encuesta (CUAD-1 §4 bis); sin dato del año, lif con FLAG *
	local NFormalesIMSS = .
	capture confirm file "${SIMROOT}/05_scripts/formales-por-anio.csv"
	if _rc == 0 {
		mata: _hhF = cat("${SIMROOT}/05_scripts/formales-por-anio.csv")
		mata: _hhF = select(_hhF, substr(_hhF, 1, 5) :== "`anioenigh';")
		mata: st_local("NFormalesIMSS", rows(_hhF) != 1 ? "." : strofreal(sum(strtoreal(tokens(subinstr(_hhF[1], ";", " "))[|2 \ 3|])), "%12.0f"))
		mata: mata drop _hhF
	}
	if `NFormalesIMSS' >= . {
		local ancla_f "lif"
		noisily _log aviso, tipo(FLAG) texto("Households: sin formales IMSS + ISSSTE de `anioenigh' en 05_scripts/formales-por-anio.csv; ancla_formales = lif") ref("CUAD-1 §4 bis") rojo
	}
}
if "`ancla_f'" == "imss" g formal_asalariados = formal_accumSALN <= `NFormalesIMSS' & prob_salarios != .
else g formal_asalariados = ISR_asa_accum <= `ISRSalarios' & prob_salarios != .
tabstat ISR_asalariados [aw=factor], stat(sum) save
local oblig_total = r(StatTotal)[1,1]
tabstat ISR_asalariados [aw=factor] if formal_asalariados == 1, stat(sum) save
local oblig_formales = r(StatTotal)[1,1]
tabstat factor if formal_asalariados == 1, stat(sum) save
local n_formales = r(StatTotal)[1,1]
tabstat factor if prob_salarios != ., stat(sum) save
local n_base = r(StatTotal)[1,1]
* 8.16b (informalidad = corte): el corte SE APLICA; hasta v8.15.3 formal_asalariados se calculaba y no tocaba ISR_asalariados *
replace ISR_asalariados = 0 if formal_asalariados == 0

* Informalidad asalariada: por ciento de los asalariados que queda fuera del corte.
*   Qué hace: 100 × (1 − formales / asalariados de 16 años o más con sueldo en la encuesta). Con ancla_formales = imss, los formales son los
*     cotizantes del IMSS y del ISSSTE.
*   Por qué: antes era 1 menos el mayor prop_salarios entre los formales. prop_salarios ordena primero a quien declara seguridad social, y
*     el corte ordena solo por la probabilidad: no son el mismo orden, y el resultado no era la parte de personas fuera del corte.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; encargo aprobado por Ricardo Cantú: el formulario del sitio lee lo que mide el modelo.
*   Dónde se usa: este aviso, el escalar asisFORMALSalarios y la característica InformalidadSalarios de households.dta, que por
*     master/perfiles<año>.dta llega a SIM.do §4.2 (DED[1,4]). No entra a ningún cálculo de este módulo.
local informalidad_salarios = (1 - `n_formales'/`n_base')*100

noisily _log aviso, tipo(SUPUESTO) texto("Formales: los `=strtrim(string(`n_formales', "%12.0fc"))' de mayor p (ancla `ancla_f', base `=strtrim(string(`n_base', "%12.0fc"))'); informalidad asalariada `=strtrim(string(`informalidad_salarios', "%6.2f"))' %")
escalar pct asisFORMALSalarios = `informalidad_salarios'
escalar mxn ISRSalarios = `ISRSalarios'
escalar mxn ISRASObligacion = `oblig_total'
escalar mxn ISRASObligacionFormales = `oblig_formales'
escalar personas ISRASFormales = `n_formales'
escalar mxn ISRASSubreporte = `oblig_formales' - `ISRSalarios'
escalar mxn MetHIsrAsalariadosFaltante = `ISRSalarios' - `oblig_formales'	// texto para personas (1_hogares.md): lo que el motor calcula de menos, en positivo
escalar pct ISRASSubreportePct = (`oblig_formales'/`ISRSalarios' - 1)*100
* 8.17.2 (CUAD-3 §4; FLAG 27 reescrito): con el ε firmado el residuo Σ obligacion(formales) − LIF es la EVASION IDENTIFICABLE si sale ≥ 0 (entra al
* cuadro de cuatro componentes de CUAD-1 §4 bis); si sigue < 0 se declara como subreporte residual con sello rojo. Solo se lee asi con la ENIGH 2024,
* donde se comprobo ε contra Hacienda (libro27): en las demas encuestas el residuo queda sin interpretar y ISRASEvasion no se define. *
local lee_residuo = cond(`anioenigh' != 2024, "residuo sin interpretar, porque ε se comprobó con la ENIGH 2024", ///
	cond(`oblig_formales' >= `ISRSalarios', "evasión identificable (FLAG 27 cerrado, CUAD-3 §4)", "subreporte residual con ε = $altimir_elasticidad, sello rojo (FLAG 27, CUAD-3 §4)"))
if `anioenigh' == 2024 escalar mxn ISRASEvasion = max(`oblig_formales' - `ISRSalarios', 0)
if "`ancla_f'" == "imss" {
	if `anioenigh' != 2024 noisily _log aviso, tipo(Nota) texto("Residuo sin interpretar, ENIGH `anioenigh': `=strtrim(string(scalar(ISRASSubreportePct), "%6.2f"))' % de la LIF (Σ obligación formales `=strtrim(string(`oblig_formales'/1e9, "%12.3fc"))', LIF `=strtrim(string(`ISRSalarios'/1e9, "%12.3fc"))' bn)") ref("CUAD-1 §4 bis")
	else if `oblig_formales' - `ISRSalarios' >= 0 noisily _log aviso, tipo(Nota) texto("FLAG 27 cerrado: Σ obligación formales `=strtrim(string(`oblig_formales'/1e9, "%12.3fc"))' vs LIF `=strtrim(string(`ISRSalarios'/1e9, "%12.3fc"))' bn (+`=strtrim(string(scalar(ISRASSubreportePct), "%6.2f"))' %): evasión identificable, ε = $altimir_elasticidad") ref("CUAD-3 §4")
	else noisily _log aviso, tipo(FLAG) num(27) texto("Σ obligación formales `=strtrim(string(`oblig_formales'/1e9, "%12.3fc"))' vs LIF `=strtrim(string(`ISRSalarios'/1e9, "%12.3fc"))' bn (`=strtrim(string(scalar(ISRASSubreportePct), "%6.2f"))' %): subreporte residual con ε = $altimir_elasticidad") ref("CUAD-3 §4") rojo
}
* 8.17.2 (CUAD-3 §A.4): validacion del ajuste con del Castillo 2023 (cuadro 74: funcionarios y directivos 53 mil → 282 mil MXN mensuales en 2018;
* base gravable de asalariados = 85 % del ingreso por trabajo ajustado) y los estadisticos de la sensibilidad a ε (Gini y top shares de YL). *
g double cuad3_YL = ing_subor + ing_mixtoL
Gini cuad3_YL, hogar(folioviv foliohog) factor(factor)
local gini_cuad3_YL = r(gini_cuad3_YL)
gsort -cuad3_YL folioviv foliohog numren
tempvar cwYL
g double `cwYL' = sum(factor) if cuad3_YL > 0
tabstat cuad3_YL [aw=factor] if cuad3_YL > 0, stat(sum) save
local ylt = r(StatTotal)[1,1]
tabstat factor if cuad3_YL > 0, stat(sum) save
local nyl = r(StatTotal)[1,1]
tabstat cuad3_YL [aw=factor] if cuad3_YL > 0 & `cwYL' <= 0.01*`nyl', stat(sum) save
local top1 = r(StatTotal)[1,1]/`ylt'*100
tabstat cuad3_YL [aw=factor] if cuad3_YL > 0 & `cwYL' <= 0.10*`nyl', stat(sum) save
local top10 = r(StatTotal)[1,1]/`ylt'*100
tabstat ing_subor [aw=factor] if sinco2 == "1" & ing_subor > 0, stat(mean) save
local sinco1 = r(StatTotal)[1,1]/12
tabstat ing_subor exen_sueldos cuotasTPF cuotasIMP cuotasOTR [aw=factor] if prob_salarios != . & ing_subor > 0, stat(sum) save
local bgrav = (r(StatTotal)[1,1] - r(StatTotal)[1,2] - (r(StatTotal)[1,3] - r(StatTotal)[1,4] - r(StatTotal)[1,5]))/r(StatTotal)[1,1]
drop cuad3_YL
escalar pct CUAD3GiniYL = `gini_cuad3_YL'*100
escalar pct CUAD3TopDiezYL = `top10'
escalar pct CUAD3TopUnoYL = `top1'
escalar mxnpc CUAD3SalarioSINCO1 = `sinco1'
escalar pct CUAD3BaseGravable = `bgrav'*100
noisily _log cuadro clear
noisily _log cuadro col, titulo("Indicador") flex
noisily _log cuadro col, titulo("Valor") fmt(%12.3fc)
noisily _log cuadro col, titulo("Unidad") ancho(26)
noisily _log cuadro fila "Elasticidad de subreporte ε (altimir_elasticidad)" "$altimir_elasticidad" "—"
noisily _log cuadro fila "Σ obligación estatutaria de asalariados, toda la base" "`=`oblig_total'/1e9'" "miles de millones"
noisily _log cuadro fila "Formales, ancla `ancla_f'" "`=`n_formales'/1e6'" "millones de personas"
noisily _log cuadro fila "Σ obligación de los formales" "`=`oblig_formales'/1e9'" "miles de millones"
noisily _log cuadro fila "LIF, ISR retenciones por salarios" "`=`ISRSalarios'/1e9'" "miles de millones"
noisily _log cuadro fila "Residuo Σ obligación formales − LIF" "`=(`oblig_formales' - `ISRSalarios')/1e9'" "miles de millones", nota("`lee_residuo'")
noisily _log cuadro fila "Residuo en % de la LIF" "ISRASSubreportePct" "%"
noisily _log cuadro fila "Gini del ingreso laboral YL por hogar" "`gini_cuad3_YL'" "—"
noisily _log cuadro fila "Participación del 10 % superior en YL" "`top10'" "% de YL"
noisily _log cuadro fila "Participación del 1 % superior en YL" "`top1'" "% de YL"
noisily _log cuadro fila "Salario mensual medio, funcionarios y directivos SINCO 1" "`=`sinco1'/1e3'" "miles de MXN", nota("del Castillo 2023 cuadro 74: ENIGH 2018 53.7 mil sin ajuste, 282.1 mil ajustado")
noisily _log cuadro fila "Base gravable de asalariados / salarios ajustados" "`bgrav'" "razón", nota("informativo: del Castillo 2023 p. 239 supone 0.85 (15 % exento y contribuciones)")
noisily _log cuadro print, titulo("Validación del ajuste por subreporte (ε = $altimir_elasticidad), asalariados, año `anioenigh'") ref("CUAD-3 §4; §A.4")


*******************************
** 11.2 ISR PERSONAS FISICAS **
gsort -prob_formal folioviv foliohog numren
* la obligacion estatutaria de PF es el ISR menos la parte salarial ANTES del corte de §11.1 (un asalariado informal no se vuelve PF) *
g ISR_PF = ISR - `isras_pre' if ISR - `isras_pre' > 0 & prob_formal != .
replace ISR_PF = 0 if ISR_PF == .
label var ISR_PF "ISR (personas f{c i'}sicas; obligacion_isrpf_ancla = $obligacion_isrpf_ancla)"

if "$obligacion_isrpf_ancla" == "itan_rangos" {
	* 8.16b (decision 9; CUAD-1 Tabla 1b): la obligacion de PF se ancla por rango de ingreso anual declarado del ITAN 4T (pfae + pfsae, mdp): dentro
	* de cada rango la distribucion es la de la ENIGH; los rangos con recaudacion negativa (devoluciones netas) y «Resto» (sin declaracion anual) se
	* reparten ∝ obligacion sobre toda la base de PF. El rango es el de la base de la tarifa (ing_bruto_tax + negocios), en miles de pesos. *
	g byte rango_itan = 1 if prob_formal != .
	local r = 1
	foreach c of local itan_cortes {
		local ++r
		replace rango_itan = `r' if base_isr_pf > `c'*1000 & prob_formal != .
	}
	label var rango_itan "Rango de ingreso anual declarado del ITAN (1 = 0-250 mil ... 11 = más de 500 millones de MXN)"
	tempvar pfobl
	g double `pfobl' = ISR_PF
	replace ISR_PF = 0
	local pool = `ITANPF_12'
	_tabla_anclas clear
	local r = 0
	foreach rg of local itan_rangos {
		local ++r
		local S = 0
		capture tabstat `pfobl' [aw=factor] if rango_itan == `r', stat(sum) save
		if _rc == 0 local S = r(StatTotal)[1,1]
		if `ITANPF_`r'' >= 0 & `S' > 0 {
			replace ISR_PF = `pfobl'*`ITANPF_`r''/`S' if rango_itan == `r'
			_tabla_anclas add, codigo(`r') sector(S.14) rotulo("Declarado `rg' mil MXN") fuente("ITAN 4T `anioenigh' · itanfp02") valor(`ITANPF_`r'') motor(`S') variable(ISR_PF)
		}
		else {
			local pool = `pool' + `ITANPF_`r''
			_tabla_anclas add, codigo(`r') sector(S.14) rotulo("Declarado `rg' mil MXN") fuente("ITAN 4T `anioenigh' · itanfp02") valor(`ITANPF_`r'') motor(`S') variable("al resto ∝ ENIGH") nota("rango `r': `=cond(`ITANPF_`r'' < 0, "recaudacion negativa (devoluciones netas)", "sin personas de la ENIGH en el rango")'; su monto se reparte con «Resto» ∝ obligacion sobre toda la base de PF")
		}
	}
	tabstat `pfobl' [aw=factor], stat(sum) save
	local pfobl_tot = r(StatTotal)[1,1]
	replace ISR_PF = ISR_PF + `pfobl'*`pool'/`pfobl_tot' if prob_formal != .
	g formal_fisicas = ISR_PF > 0 & prob_formal != .
	tabstat ISR_PF [aw=factor], stat(sum) save
	local isrpf_tot = r(StatTotal)[1,1]
	_tabla_anclas add, codigo(12) sector(S.14) rotulo("Resto sin declaracion anual y rangos negativos") fuente("ITAN 4T `anioenigh' · itanfp02") valor(`pool') motor(`pfobl_tot') variable("∝ ISR_PF (toda la base)") nota("Resto = contribuyentes que no presentaron declaracion anual; se reparte ∝ obligacion estatutaria de toda la base de PF")
	_tabla_anclas add, codigo(Total) sector(S.14) rotulo("ISR de personas fisicas con y sin actividad empresarial") fuente("ITAN 4T `anioenigh' · itanfp02") valor(`ITANPFTot') motor(`pfobl_tot') variable(ISR_PF) sep nota("Σ ISR_PF anclado = ITAN PF; LIF ISR PF = `: di %21.0fc `ISRFisicas'' (TasasEfectivas y PerfilesSim reescalan a la LIF ∝ ISR_PF); obligacion estatutaria total = Σ motor")
	_tabla_anclas gate, texto("Σ ISR_PF anclado por rangos = ITAN PF (pfae + pfsae) 4T `anioenigh'") a(`isrpf_tot') b(`ITANPFTot')
	noisily _tabla_anclas print, motor titulo("ISR de personas físicas por rango de ingreso anual declarado, ITAN 4T `anioenigh'") sello("`itan_sello'") razon("asset raw/ITAN/itan-congelado.zip, catálogo itan-catalogo.json `itan_catalogo'") unidad("MXN `anioenigh'") ref("CUAD-1 §8 ter")
	* Texto para personas (1_hogares.md): lo que Hacienda recauda en el rango más alto, como % del ISR de los rangos del ITAN sin devoluciones netas
	* (los 9 rangos de CUAD-3, Tabla 3b; de 01_modulos/ColaPareto.do §3.1, rama noche/cola-pareto: solo la medición), y el piso de ese rango. Solo mide. *
	local itan_pos = 0
	forvalues r = 1/11 {
		if `ITANPF_`r'' >= 0 & `ITANPF_`r'' < . local itan_pos = `itan_pos' + `ITANPF_`r''
	}
	local itan_piso : word `: word count `itan_cortes'' of `itan_cortes'
	escalar pct MetHItanPctAlto = `ITANPF_11'/`itan_pos'*100
	escalar mxn MetHItanPisoAlto = `itan_piso'*1000
	tabstat factor if formal_fisicas == 1, stat(sum) save
	local n_pf = r(StatTotal)[1,1]
	tabstat factor if prob_formal != ., stat(sum) save
	escalar pct asisFORMALFisicas = (1 - `n_pf'/r(StatTotal)[1,1])*100
	noisily _log aviso, tipo(SUPUESTO) texto("itan_rangos: ITAN fija la recaudación por rango, ENIGH la distribución; `=strtrim(string(scalar(asisFORMALFisicas), "%6.2f"))' % de la base de PF sin ISR")
}
else {
	* CUT-OFF (enigh, v8.15.3): formal = los de mayor p hasta que Σ obligacion = LIF *
	g ISR_PF_accum = sum(ISR_PF*factor) if prob_formal != .
	g formal_fisicas = ISR_PF_accum <= `ISRFisicas' & prob_formal != .
	replace ISR_PF = 0 if formal_fisicas == 0

	tabstat prop_formal if formal_fisicas == 1, stat(max) save
	tempname FORPF
	matrix `FORPF' = r(StatTotal)

	noisily _log aviso, tipo(SUPUESTO) texto("Cut-off de PF en `=strtrim(string(`ISRFisicas'/1e9, "%12.3fc"))' bn; informalidad estimada de personas físicas `=strtrim(string((1-`FORPF'[1,1])*100, "%6.2f"))' %")
	escalar pct asisFORMALFisicas = (1-`FORPF'[1,1])*100
}
escalar mxn ISRFisicas = `ISRFisicas'


*******************************
** 11.3 ISR PERSONAS MORALES **
Distribucion gasto_anualDepreciacion, relativo(ing_capital) macro(`ConCapFij')
Gini gasto_anualDepreciacion, hogar(folioviv foliohog) factor(factor)
local gini_gasto_anualDepreciacion = r(gini_gasto_anualDepreciac)

if "$isrpm_incidencia" == "propiedad" {
	* 8.16b (FLAG 19 cerrado; CUAD-0 Tabla 2 regla P): el ISR de personas morales es de sociedades (D.51 S.11 + S.12); la LIF fija el total y la
	* incidencia a personas sigue la renta de la propiedad (ing_d4_rel, el relativo de D.4 de CUAD-0; sello rojo: la ENIGH cubre < 1 % de D.4). *
	Distribucion ISR_PM, relativo(ing_d4_rel) macro(`ISRMorales')
	replace ISR_PM = 0 if ISR_PM == .
	label var ISR_PM "ISR (personas morales) ∝ renta de la propiedad ing_d4_rel (regla P; isrpm_incidencia = propiedad)"
	g formal_morales = ISR_PM > 0
	escalar pct asisFORMALMorales = 0
	noisily _log aviso, tipo(SUPUESTO) texto("ISR PM = LIF `=strtrim(string(`ISRMorales'/1e9, "%12.3fc"))' bn repartido ∝ ing_d4_rel (regla P, sello rojo); negocios propios tributan como PF") ref("CUAD-1 §4.0")
}
else {
	gsort -prob_moral folioviv foliohog numren
	g ISR_PM = (ing_bruto_tpm+gasto_anualDepreciacion-exen_tpm)*.3 - SE_empresas
	replace ISR_PM = 0 if ISR_PM == .
	label var ISR_PM "ISR (personas morales)"

	* CUT-OFF *
	g ISR_PM_accum = sum(ISR_PM*factor) if prob_moral != .
	g formal_morales = ISR_PM_accum <= `ISRMorales'
	replace ISR_PM = 0 if formal_morales == 0

	tabstat prop_moral if formal_morales == 1, stat(max) save
	tempname FORPM
	matrix `FORPM' = r(StatTotal)

	noisily _log aviso, tipo(SUPUESTO) texto("Cut-off de PM en `=strtrim(string(`ISRMorales'/1e9, "%12.3fc"))' bn; informalidad estimada de personas morales `=strtrim(string((1-`FORPM'[1,1])*100, "%6.2f"))' %")
	escalar pct asisFORMALMorales = (1-`FORPM'[1,1])*100
	noisily _log aviso, tipo(FLAG) num(19) texto("isrpm_incidencia = negocios: la base del ISR PM son los negocios propios P068-P081, que tributan como PF; el ISR PM es de sociedades") ref("CUAD-1 §4.0") rojo
}
escalar mxn ISRMorales = `ISRMorales'


********************
** 11.4 ISR TOTAL **
replace ISR = ISR_asalariados + ISR_PF + ISR_PM

Gini ISR_asalariados, hogar(folioviv foliohog) factor(factor)
local gini_ISR_asalariados = r(gini_ISR_asalariados)

Gini ISR_PF, hogar(folioviv foliohog) factor(factor)
local gini_ISR_PF = r(gini_ISR_PF)

Gini ISR_PM, hogar(folioviv foliohog) factor(factor)
local gini_ISR_PM = r(gini_ISR_PM)

Gini ISR, hogar(folioviv foliohog) factor(factor)
local gini_ISR = r(gini_ISR)

******************
** 11.5 Results **
tabstat ISR_asalariados [aw=factor] if formal_asalariados == 1, stat(sum) f(%25.2fc) save
tempname RESTAXS
matrix `RESTAXS' = r(StatTotal)

tabstat ISR_PF [aw=factor] if formal_fisicas == 1, stat(sum) f(%25.2fc) save
tempname RESTAXF
matrix `RESTAXF' = r(StatTotal)

tabstat ISR_PM [aw=factor] if formal_morales == 1, stat(sum) f(%25.2fc) save
tempname RESTAX
matrix `RESTAX' = r(StatTotal)

* ISR retenciones a asalariados
escalar pctpib ISRASFSCNPIB = (`ISRSalarios'/`PIBSCN'*100)
escalar pctpib ISRASFHHSPIB = (`RESTAXS'[1,1]/`PIBSCN'*100)
escalar pctpib giniISRASF = `gini_ISR_asalariados'
escalar pct DifISRASF = ((`RESTAXS'[1,1]/`ISRSalarios'-1)*100)

* ISR personas físicas
escalar pctpib ISRPFFSCNPIB = (`ISRFisicas'/`PIBSCN'*100)
escalar pctpib ISRPFFHHSPIB = (`RESTAXF'[1,1]/`PIBSCN'*100)
escalar pctpib giniISRPFF = `gini_ISR_PF'
escalar pct DifISRPFF = ((`RESTAXF'[1,1]/`ISRFisicas'-1)*100)

* ISR personas morales
escalar pctpib ISRPMFSCNPIB = (`ISRMorales'/`PIBSCN'*100)
escalar pctpib ISRPMFHHSPIB = (`RESTAX'[1,1]/`PIBSCN'*100)
escalar pctpib giniISRPMF = `gini_ISR_PM'
escalar pct DifISRPMF = ((`RESTAX'[1,1]/`ISRMorales'-1)*100)

* ISR total
escalar pctpib ISRFSCNPIB = ((`ISRSalarios'+`ISRFisicas'+`ISRMorales')/`PIBSCN'*100)
escalar pctpib ISRFHHSPIB = ((`RESTAXS'[1,1]+`RESTAXF'[1,1]+`RESTAX'[1,1])/`PIBSCN'*100)
escalar pctpib giniISRF = `gini_ISR'
escalar pct DifISRF = (((`RESTAXS'[1,1]+`RESTAXF'[1,1]+`RESTAX'[1,1])/(`ISRSalarios'+`ISRFisicas'+`ISRMorales')-1)*100)

* 8.16b: cuadro al estandar §D (motor = Σ de los formales; factor = LIF / Σ motor es lo que TasasEfectivas y PerfilesSim aplican al repartir la LIF) *
_tabla_anclas clear
_tabla_anclas add, codigo(ISRAS) sector(S.13) fuente("LIF `anioenigh' · ISR Asa.") valor(`ISRSalarios') motor(`RESTAXS'[1,1]) variable(ISR_asalariados) gini(`gini_ISR_asalariados') nota("isras_share = $isras_share; informalidad = $informalidad; ancla_formales = `ancla_f' (`: di %14.0fc scalar(ISRASFormales)' formales de mayor p). Residuo Σ obligación(formales) − LIF = `: di %21.0fc scalar(ISRASSubreporte)' (`: di %6.2f scalar(ISRASSubreportePct)' %): `lee_residuo'")
_tabla_anclas add, codigo(ISRPF) sector(S.13) fuente("LIF `anioenigh' · ISR PF") valor(`ISRFisicas') motor(`RESTAXF'[1,1]) variable(ISR_PF) gini(`gini_ISR_PF') nota("obligacion_isrpf_ancla = $obligacion_isrpf_ancla: con itan_rangos Σ motor = ITAN PF 4T (pfae + pfsae) y la LIF reescala al repartir; con enigh, cut-off por probit a la LIF")
_tabla_anclas add, codigo(ISRPM) sector(S.13) fuente("LIF `anioenigh' · ISR PM") valor(`ISRMorales') motor(`RESTAX'[1,1]) variable(ISR_PM) gini(`gini_ISR_PM') nota("isrpm_incidencia = $isrpm_incidencia: con propiedad la LIF se reparte ∝ ing_d4_rel (regla P, sello rojo) y los negocios propios tributan como PF; con negocios, ing_bruto_tpm × 30 % con cut-off")
_tabla_anclas add, codigo(D.51) sector(S.13) rotulo("Impuestos sobre el ingreso: ISR de la LIF") fuente("LIF `anioenigh'") valor(`ISRSalarios'+`ISRFisicas'+`ISRMorales') motor(`RESTAXS'[1,1]+`RESTAXF'[1,1]+`RESTAX'[1,1]) variable(ISR) gini(`gini_ISR') sep nota("la LIF clasifica por quien entera (retenedor); la CSI por quien soporta: D.51 S.14 y D.51 S.11 + S.12 son las anclas de NTA (isr_personas_ancla = $isr_personas_ancla)")
if "$isrpm_incidencia" == "propiedad" _tabla_anclas gate, texto("Σ ISR_PM = LIF ISR PM (Distribucion ∝ ing_d4_rel)") a(`RESTAX'[1,1]) b(`ISRMorales')
if "$obligacion_isrpf_ancla" == "itan_rangos" _tabla_anclas gate, texto("Σ ISR_PF = ITAN PF 4T `anioenigh' (pfae + pfsae)") a(`RESTAXF'[1,1]) b(`ITANPFTot')
noisily _tabla_anclas print, motor titulo("ISR anual del motor vs LIF `anioenigh': asalariados, personas físicas y morales") sello("verde") razon("master/LIF.dta, asset LIFs.xlsx") unidad("MXN `anioenigh'") pib(`PIBSCN') ref("CUAD-1 §4")
if "$TA_GATES_OK" != "1" noisily _log aviso, tipo(GATE) texto("Households: alguna ancla del ISR no cierra a 1e-9 (ver el cuadro)") rojo



* Distribuciones finales *
* v8.15b: los impuestos a productos y a la produccion ya NO viajan embebidos en los factores ni se reparten aqui ∝ capital: se reparten explicitos
* en §12 (ImpNetProductos ∝ gastoanualTOT, ImpNetProduccion ∝ base gravable) y no entran a Yl/Yk. ROW solo con suborrow = on (v8.14.0):
* con off (firmado) D.1 y D.4 de S.14 ya son netos del mundo (CSI_121 f.71 y f.95) y las variables no existen. El bloque de v8.14.0 que
* sumaba impuestos a los ingresos crudos cuando altimir != yes se retira: sin factores, los impuestos son explicitos de todos modos. *
Distribucion gasto_anualGobierno, relativo(factor) macro(`ConGob')
if "$suborrow" == "on" {
	Distribucion ing_capitalROW, relativo(ing_capital) macro(`ROWProp')
	Distribucion ing_suborROW, relativo(ing_subor) macro(`ROWRem')
}

Gini ing_subor, hogar(folioviv foliohog) factor(factor)
local gini_ing_subor = r(gini_ing_subor)

Gini ing_mixto, hogar(folioviv foliohog) factor(factor)
local gini_ing_mixto = r(gini_ing_mixto)

Gini ing_estim_alqu, hogar(folioviv foliohog) factor(factor)
local gini_ing_estim_alqu = r(gini_ing_estim_alqu)

Gini ing_capital, hogar(folioviv foliohog) factor(factor)
local gini_ing_capital = r(gini_ing_capital)

* Totales *
egen double ingbrutotot = rsum(ing_subor ing_mixto ing_capital ing_estim_alqu ing_remesas `cap3b2n')
label var ingbrutotot "Ingreso total bruto"

Gini ingbrutotot, hogar(folioviv foliohog) factor(factor)
local gini_ingbrutotot = r(gini_ingbrutotot)

* Results *
* Results: anclas S.14 (Tabla 1 firmada), filas de sector e identidad del PIB (v8.15b, CUAD-0 firma B.13; CONC-1 §4.3) *
tabstat ing_subor ing_mixto ing_capital ing_estim_alqu gasto_anualDepreciacion ing_remesas `cap3b2n' rentas_cobradas [aw=factor], stat(sum) f(%20.0fc) save
tempname ALTIMIR
matrix `ALTIMIR' = r(StatTotal)
local SumSubor = `ALTIMIR'[1,1]
local SumMixto = `ALTIMIR'[1,2]
local SumCap = `ALTIMIR'[1,3]
local SumAlqu = `ALTIMIR'[1,4]
local SumDep = `ALTIMIR'[1,5]
local SumRem = `ALTIMIR'[1,6]
* SumAlqu es todo el excedente de los hogares, B.2n; SumImp y SumRent son sus dos partes, y SumRentB, las rentas antes de depreciación *
if "`cap3b2n'" != "" {
	local SumImp = `SumAlqu'
	local SumRent = `ALTIMIR'[1,7]
	local SumRentB = `ALTIMIR'[1,8]
	local SumAlqu = `SumImp' + `SumRent'
}
local SumOyE = 0
if "$oye_en_hub" == "on" {
	tabstat ing_Sector_Publico [aw=factor], stat(sum) save
	local SumOyE = r(StatTotal)[1,1]
}
tabstat $cuad_mixbase [aw=factor], stat(sum) save
tempname MIXC
matrix `MIXC' = r(StatTotal)
local SumMixComp = 0
forvalues c = 1/`=colsof(`MIXC')' {
	local SumMixComp = `SumMixComp' + `MIXC'[1,`c']
}
local D442n = cond("$cuotas_d614" == "neto", `D442Hog', 0)
local YLmotor = `SumSubor' + `SumMixto'*2/3
local YAmotor = `SumCap' + `SumMixto'/3 + `SumAlqu'
local Vintage = (`PIBSCN' - `PIBCSI') + (`CapFijCSI' - `ConCapFij')
local S11S12 = `B5nNoFin' + `B5nFin'
local Identidad = `YLmotor' + `YAmotor' + `D442n' + `S11S12' + `B5nGob' + `B5nISFLSH' + `ConCapFij' + `RowPrimNeto' + `Vintage'

* 8.16b: el cuadro del Paso 4 sale al estandar de la firma CUAD-1-2 §D con _tabla_anclas.ado v2 (rotulo INEGI sin parentesis, codigo y sector en
* columnas, notas al pie, separador de miles, gates alineados debajo); _cuadfila/_cuadsector (v8.15b) se retiran. *
_tabla_anclas clear

* Remuneracion de asalariados -> D.1 S.14
escalar pctpib REMFSCNPIB = `D1Hog'/`PIBSCN'*100
escalar pctpib REMFHHSPIB = `SumSubor'/`PIBSCN'*100
escalar pctpib giniREMF = `gini_ing_subor'
escalar pctpib TaltimirSalF = TaltimirSal
_tabla_anclas add, codigo(D.1) sector(S.14) fuente("CSI_115 · f.71 R/P") valor(`D1Hog') motor(`SumSubor') factor(TaltimirSal) gini(`gini_ing_subor') variable(ing_subor) nota("suborrow = $suborrow: D.1 S.14 incluye la remuneración recibida del exterior")

* Ingreso mixto -> B.3n S.14
escalar pctpib MIXFSCNPIB = `MixAncla'/`PIBSCN'*100
escalar pctpib MIXFHHSPIB = `SumMixto'/`PIBSCN'*100
escalar pctpib giniMIXF = `gini_ing_mixto'
escalar pctpib TaltimirSelfF = TaltimirSelf
_tabla_anclas add, codigo(B.3n) sector(S.14) rotulo("`MixRotulo'") fuente("CSI_115 · f.70 (+ f.99) R/P") valor(`MixAncla') motor(`SumMixto') factor(TaltimirSelf) gini(`gini_ing_mixto') variable(ing_mixto) nota("ing_mixto_depurado = $ing_mixto_depurado; rentas_celda = $rentas_celda; ing_mixto_ancla = $ing_mixto_ancla; ε = $altimir_elasticidad (CUAD-3 §4.0)")

* Renta de la propiedad -> D.4 neto S.14 (− D.442 con cuotas_d614 = neto), Distribucion ∝ relativo (d4_relativo)
escalar pctpib SOCFSCNPIB = `D4Hog'/`PIBSCN'*100
escalar pctpib SOCFHHSPIB = `SumCap'/`PIBSCN'*100
escalar pctpib giniSOCF = `gini_ing_capital'
escalar pctpib TaltimirCapF = TaltimirCap
_tabla_anclas add, codigo(D.4) sector(S.14) fuente("CSI_115 · f.95 R/P − U/A") valor(`D4Hog') motor(`SumCap') factor(TaltimirCap) gini(`gini_ing_capital') variable(ing_capital) nota("D.4 neta recibida − pagada, menos D.442 con cuotas_d614 = $cuotas_d614 y menos D.422 con ing_mixto_ancla = $ing_mixto_ancla; d4_relativo = $d4_relativo (sello rojo: la ENIGH cubre `: di %5.2f scalar(D4CoberturaENIGH)' % de la celda)")

* Alquiler imputado y, con b2n, rentas cobradas -> B.2n S.14. Los escalares ALQF* son del total; los dos factores van aparte
escalar pctpib ALQFSCNPIB = `ExNOpHogS14'/`PIBSCN'*100
escalar pctpib ALQFHHSPIB = `SumAlqu'/`PIBSCN'*100
escalar pctpib giniALQF = `gini_ing_estim_alqu'
escalar pctpib TaltimirAlquF = TaltimirAlqu
if "$rentas_celda" == "b2n" {
	escalar pctpib TaltimirRentF = TaltimirRent
	Gini ing_t4_cap3, hogar(folioviv foliohog) factor(factor)
	local gini_ing_t4_cap3 = r(gini_ing_t4_cap3)
	_tabla_anclas add, codigo(B.2n) sector(S.14) rotulo("Alquiler imputado, neto") fuente("CSVM_5, neto") valor(`AlqNeto') motor(`SumImp') factor(TaltimirAlqu) gini(`gini_ing_estim_alqu') variable(ing_estim_alqu) nota("rentas_celda = $rentas_celda: alquiler imputado del INEGI, después de depreciación")
	_tabla_anclas add, codigo(B.2n) sector(S.14) rotulo("Rentas cobradas, netas") fuente("B.2b − CSVM_5, neto") valor(`RentNeta') motor(`SumRent') factor(TaltimirRent) gini(`gini_ing_t4_cap3') variable(ing_t4_cap3) nota("rentas_celda = $rentas_celda: lo que resta de B.2b, después de depreciación; con el renglón anterior suma B.2n")
}
else _tabla_anclas add, codigo(B.2n) sector(S.14) fuente("CSI_115 · f.69 R/P") valor(`ExNOpHogS14') motor(`SumAlqu') factor(TaltimirAlqu) gini(`gini_ing_estim_alqu') variable(ing_estim_alqu) nota("rentas_celda = $rentas_celda: solo el alquiler imputado")

* Organismos y empresas publicas (LIF): fila de sector con oye_en_hub = off (no llega a personas)
escalar pctpib EMPFSCNPIB = `OyE'/`PIBSCN'*100
escalar pctpib EMPFHHSPIB = `SumOyE'/`PIBSCN'*100
escalar pctpib giniEMPF = `gini_ing_Sector_Publico'
escalar pctpib FactorEMPF = cond("$oye_en_hub" == "on", 1, 0)
_tabla_anclas add, codigo(P.11) sector("S.11+S.13") rotulo("Organismos y empresas públicas") fuente("LIF `anioenigh'") valor(`OyE') motor(`SumOyE') factor(`=cond("$oye_en_hub" == "on", 1, 0)') variable("ing_Sector_Publico") nota("oye_en_hub = $oye_en_hub: con off no llega a personas y entra a los Sankeys como «Empresas públicas → Gobierno»")

* Ingreso primario de las personas = B.5n S.14 (− D.442)
escalar pctpib PINFSCNPIB = (`D1Hog'+`MixAncla'+`D4Hog'+`ExNOpHogS14')/`PIBSCN'*100
escalar pctpib PINFHHSPIB = (`YLmotor'+`YAmotor')/`PIBSCN'*100
escalar pctpib giniPINF = `gini_ingbrutotot'
escalar pctpib TPINF = (`YLmotor'+`YAmotor')/(`D1Hog'+`MixAncla'+`D4Hog'+`ExNOpHogS14')
_tabla_anclas add, codigo(B.5n) sector(S.14) rotulo("Saldo de ingresos primarios neto de los hogares menos D.442") fuente("CSI_115 · f.110 U/A") valor(`D1Hog'+`MixAncla'+`D4Hog'+`ExNOpHogS14') motor(`YLmotor'+`YAmotor') factor(scalar(TPINF)) gini(`gini_ingbrutotot') variable("Yl + Yk − CCF") sep nota("YL + YA de las personas = D.1 + B.3n + B.2n + D.4 neto − D.442 (D.422 viaja en B.3n con b3n_d422)")

* Depreciacion: CapFij BIE ∝ ing_capital (CCF de toda la economia; el vintage CSI − BIE va a la fila de vintage)
escalar pctpib DEPFSCNPIB = (`ConCapFij'/`PIBSCN'*100)
escalar pctpib DEPFHHSPIB = (`SumDep'/`PIBSCN'*100)
escalar pctpib giniDEPF = `gini_gasto_anualDepreciacion'
escalar pctpib TaltimirDepF = (`SumDep'/`ConCapFij')^(-1)
_tabla_anclas add, codigo(P.51c) sector(S.1) fuente("BIE 724028 · asset") valor(`ConCapFij') motor(`SumDep') factor(scalar(TaltimirDepF)) gini(`gini_gasto_anualDepreciacion') variable(gasto_anualDepreciacion) nota("consumo de capital fijo de toda la economía (BIE) repartido ∝ ing_capital; el vintage CSI − BIE de la CCF va a la fila de vintage")

* Filas de sector (CSI 2024; sin edad; CONC-1 §4.3): lo que el PIB contiene y no es ingreso de las personas
_tabla_anclas add, codigo(D.442) sector("S.12→S.14") fuente("CSI_115 · f.103 R/P") valor(`D442n') variable("(fila de sector)") nota("circuito D.442 → D.614 entre los fondos de pensión y los hogares; cuotas_d614 = $cuotas_d614")
_tabla_anclas add, codigo(B.5n) sector("S.11+S.12") fuente("CSI_106/109 · f.110 U/A") valor(`S11S12') variable("(fila de sector)") nota("excedente retenido por las sociedades: a personas solo con retenido_a_personas = on (CUAD-2, 8.17)")
_tabla_anclas add, codigo(B.5n) sector(S.13) fuente("CSI_112 · f.110 U/A") valor(`B5nGob') variable("(fila de sector)") nota("gobierno general = D.2 − D.3 recibidos `: di %21.0fc `ImpNetGobR'' + D.4 neto `: di %21.0fc `RentaPropGobNeta''")
_tabla_anclas add, codigo(B.5n) sector(S.15) fuente("CSI_118 · f.110 U/A") valor(`B5nISFLSH') variable("(fila de sector)")
_tabla_anclas add, codigo(D.4−D.1) sector(S.2) rotulo("Renta primaria neta pagada al exterior") fuente("CSI_121 · f.71, f.95") valor(`RowPrimNeto') variable("(fila de sector)") nota("D.4 recibida por el mundo − D.4 pagada − D.1 pagada por el mundo a residentes (PIB − INB)")
_tabla_anclas add, codigo(—) sector(S.1) rotulo("Vintage BIE vs CSI del PIB y la CCF") fuente("BIE − CSI") valor(`Vintage') variable("(fila de sector)") nota("PIB BIE − B.1b CSI más CCF CSI − CCF BIE: diferencia de vintage declarada, no de contenido")
escalar pctpib FPIBSCNPIB = 100
escalar pctpib FPIBHHSPIB = `Identidad'/`PIBSCN'*100
escalar pctpib giniPIBF = `gini_ingbrutotot'
escalar pctpib TPIBF = `Identidad'/`PIBSCN'
_tabla_anclas add, codigo(B.1b) sector(S.1) rotulo("Producto interno bruto") fuente("BIE 724025 · asset") valor(`PIBSCN') motor(`Identidad') factor(scalar(TPIBF)) gini(`gini_ingbrutotot') variable("Σ de las filas") sep nota("identidad de sectores (CUAD-0 firma 13): PIB BIE = YL + YA + D.442 + B.5n S.11 + S.12 + B.5n S.13 + B.5n S.15 + CCF + renta primaria neta al exterior + vintage; output.txt la publica como CUADRATURA")
* Gates (1e-9 relativo): anclas S.14 por construccion, componentes crudos = agregado, YA, identidad de sectores *
_tabla_anclas gate, texto("Σ ing_subor = D.1 S.14") a(`SumSubor') b(`D1Hog')
_tabla_anclas gate, texto("Σ ing_mixto = B.3n S.14 (+ D.422 con b3n_d422)") a(`SumMixto') b(`MixAncla')
_tabla_anclas gate, texto("Σ ing_estim_alqu (+ rentas b2n) = B.2n S.14") a(`SumAlqu') b(`ExNOpHogS14')
if "$rentas_celda" == "b2n" {
	_tabla_anclas gate, texto("Σ ing_estim_alqu = alquiler imputado neto") a(`SumImp') b(`AlqNeto')
	_tabla_anclas gate, texto("Σ ing_t4_cap3 = rentas cobradas netas") a(`SumRent') b(`RentNeta')
	_tabla_anclas gate, texto("Σ rentas_cobradas = B.2b − alquiler imputado") a(`SumRentB') b(`RentCobB')
}
_tabla_anclas gate, texto("Σ ing_capital = D.4 neto S.14 (− D.442)") a(`SumCap') b(`D4Hog')
_tabla_anclas gate, texto("componentes de ing_mixto = agregado") a(`SumMixComp') b(`SumMixto')
_tabla_anclas gate, texto("YA = ing_capital + 1/3 ing_mixto + B.2n = YAHogS14 − D.442 − 2/3 D.422") a(`YAmotor') b(`=`YAHogS14' - `D442n' - `D422ya'')
_tabla_anclas gate, texto("PIB BIE = YL + YA + D.442 + B.5n S.11+S.12 + B.5n S.13 + B.5n S.15 + CCF + ROW + vintage") a(`Identidad') b(`PIBSCN')
noisily _tabla_anclas print, motor titulo("Anclas S.14, Tabla 1 firmada, y filas de sector de la identidad del PIB BIE, ENIGH `anioenigh'") sello("$scn_sello") razon("asset raw/SCN congelado, manifest scn_vintage; % del PIB BIE `=strtrim(string(`PIBSCN'/1e9, "%14.3fc"))' bn") unidad("MXN `anioenigh'") pib(`PIBSCN') ref("CUAD-0 §5")
local gates_ok = ("$TA_GATES_OK" == "1")
* Texto para personas (1_hogares.md): la parte del ingreso de los negocios que es trabajo y la que es capital, medidas en la base, y la tolerancia
* de los gates de arriba (la que _tabla_anclas gate usa por omisión). Solo mide. *
tabstat ing_mixtoL ing_mixtoK ing_mixto [aw=factor], stat(sum) save
tempname METH
matrix `METH' = r(StatTotal)
escalar custom(%9.6f) MetHMixtoTrabajo = `METH'[1,1]/`METH'[1,3]
escalar custom(%9.6f) MetHMixtoCapital = `METH'[1,2]/`METH'[1,3]
escalar custom(%9.0e) MetHTolerancia = 1e-9

* Escalares de la identidad (output.txt: CUADRATURA; gate-numeros los conoce) *
escalar mxn CuadYL = `YLmotor'
escalar mxn CuadYA = `YAmotor'
escalar mxn CuadD442 = `D442n'
escalar mxn CuadS11S12 = `S11S12'
escalar mxn CuadS13 = `B5nGob'
escalar mxn CuadS15 = `B5nISFLSH'
escalar mxn CuadCCF = `ConCapFij'
escalar mxn CuadRow = `RowPrimNeto'
escalar mxn CuadVintage = `Vintage'
escalar mxn CuadPIB = `Identidad'
foreach k in YL YA D442 S11S12 S13 S15 CCF Row Vintage PIB {
	escalar pctpib Cuad`k'PIB = scalar(Cuad`k')/`PIBSCN'*100
}
escalar mxn CuadImpNetGobR = `ImpNetGobR'
escalar mxn CuadRentaPropGob = `RentaPropGobNeta'
escalar mxn CuadRemesasS14 = `RemesasHogS14'
escalar pct CuadRemesasFactor = TaltimirROWTrans*100

* Producto master/<anioenigh>/cuadratura.do (v8.15.1, hotfix fix/cuadratura-web): la identidad de sectores es invariante al
* usuario y al formulario, pero output.do la imprime (CUADRATURA) tambien en el flujo web, que no corre Households.do. Se
* escribe aqui, una vez por corrida batch, como producto de master/ (viaja al VPS con master/<anio>/ completo, Gate 5-remoto de
* publicar-vps.sh) y Web.Stata.do §7.3 lo carga antes de output.do. Los valores van en hexadecimal (%21x): el double exacto,
* asi que el output.txt web es byte-identico al batch (prueba-web-batch.sh, 47 llaves). Incidente: publicar-vps.sh v8.15
* revirtio por «CuadYLPIB not found» r(111) en el «Calcular» de humo. *
tempname fcuad
file open `fcuad' using "${SIMROOT}/master/`anioenigh'/cuadratura.do", write text replace
file write `fcuad' "* cuadratura.do — identidad de sectores del PIB BIE (Households.do §9.1, CUAD-0 firma 13). Producto de master/`anioenigh'/," _n
file write `fcuad' "* invariante al usuario: lo escribe Households.do en cada corrida batch y lo carga Web.Stata.do §7.3 antes de output.do (CUADRATURA)." _n
file write `fcuad' "* Valores en hexadecimal (%21x): el double exacto del motor. No editar a mano; se regenera con SIM.do." _n
file write `fcuad' "* ENIGH `anioenigh'; cuad_params = $cuad_params; generado `c(current_date)'." _n
foreach k in YL YA D442 S11S12 S13 S15 CCF Row Vintage PIB {
	file write `fcuad' "scalar Cuad`k' = " %21x (scalar(Cuad`k')) "   // " %18.3fc (scalar(Cuad`k')) " mxn" _n
	file write `fcuad' "scalar Cuad`k'PIB = " %21x (scalar(Cuad`k'PIB)) "   // " %10.6f (scalar(Cuad`k'PIB)) " % del PIB" _n
}
file write `fcuad' "scalar CuadPIBSCN = " %21x (`PIBSCN') "   // PIB BIE `anioenigh', mxn" _n
file close `fcuad'
noisily _log aviso, tipo(Salida) texto("master/`anioenigh'/cuadratura.do: Cuad*/Cuad*PIB en %21x para Web.Stata.do → output.do CUADRATURA") ref("runbook §6")

* Gates (1e-9 relativo): impresos con el cuadro del Paso 4 (8.16b); el resultado viene en $TA_GATES_OK *
escalar pct CuadGatesOK = `gates_ok'*100
if !`gates_ok' noisily _log aviso, tipo(GATE) texto("Households: alguna ancla S.14 o la identidad de sectores no cierra a 1e-9 (esperado solo con yk_ancla = actual o altimir = no)") rojo
noisily _log linea "Remesas: Σ ing_remesas `=strtrim(string(`SumRem'/1e9, "%12.3fc"))' bn = ROWTrans BIE (factor `=strtrim(string(TaltimirROWTrans, "%8.4f"))'); D.752 S.14 CSI `=strtrim(string(`RemesasHogS14'/1e9, "%12.3fc"))' bn, una sola vez"



*********************************/
**# 12. Variables descriptivas ***
**********************************
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/expenditures.dta", nogen keepus(gas_pc_*)
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/consumption_categ_iva.dta", nogen keepus(IVA)
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/consumption_categ_ieps.dta", nogen keepus(IEPS ieps_producto)
* ieps_producto: lo recaudado del IEPS no petrolero, repartido producto por producto (Expenditure.do §6.2d). Por qué viaja aquí: PerfilesSim.do §6 y
* NTA.do §4 lo leen de households.dta. Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú. IEPS, el de ley, se conserva. *
* 8.16b (ieps_relativo = producto o micro; CUAD-1 §8 bis ficha 4, FLAG 26/34): el relativo del IEPS petrolero es el gasto en gasolinas y diésel de la base
* micro pre-ancla (consumption_categ_ieps_pc.dta, categorias del IEPS); el del no petrolero, ieps_producto o IEPS.
* Se agregan en una variable para que PerfilesSim.do y NTA.do la lean de households.dta; no entra a gastoanualTOT (no es gas_pc_*).
* Sin gas LP (gas_pc_Combustibles). Por qué: el gas LP no paga la cuota de gasolinas y diésel (LIEPS, artículo 2, fracción I, inciso D); paga la de
*   combustibles fósiles (inciso H), que Hacienda cuenta en el no petrolero y que reparte Expenditure.do §6.2d. Cuándo cambió y quién lo aprobó:
*   1-ene-2027; decisión de Ricardo Cantú del 1-ene-2027. Dónde se usa: IEPSP en PerfilesSim.do §6 y nta_IEPSP en NTA.do §4. *
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/consumption_categ_ieps_pc.dta", nogen keepus(gas_pc_Gasolinas) keep(master match)
egen double base_iepsp = rsum(gas_pc_Gasolinas)		// gasolinas y diésel (Expenditure.do §2.13)
label var base_iepsp "Relativo del IEPS petrolero: gasto per capita en gasolinas y diesel (categorias IEPS, pre-ancla)"
drop gas_pc_Gasolinas

tempvar tot_integ
egen `tot_integ' = count(edad), by(folioviv foliohog)

* Deciles brutos SIMULADOR *
* libro27 (entregable 1, decisión de Ricardo 2026-12-24): el decil se ordena con el ingreso bruto más las pensiones contributivas y la
* Pensión del Bienestar ajustadas a cuentas nacionales (PensionNTA.ado, la regla de NTA.do §4.7). Con pensiones_en_yl = off la pensión
* no está en ingbrutotot; Yl, Yk e ingbrutotot no cambian. Simulador.ado usa ingconpension como ingreso del «% del ingreso». *
capture drop ingconpension
PensionNTA, anio(`anioenigh') pensiones(`Pensiones') penbienestar(`PenBienestar')
egen double ingconpension = rsum(ingbrutotot TpubPens TpubPAM)
label var ingconpension "Ingreso bruto más pensiones"
drop TpubPens TpubPAM TpubProg
egen double ing_decil_hog = sum(ingconpension), by(folioviv foliohog)
g double ing_decil_pc = ing_decil_hog/`tot_integ'

xtile decil = ing_decil_pc [pw=factor/`tot_integ'], n(10)   // Ingreso per capita
*xtile decil = ing_decil_hog [pw=factor/`tot_integ'], n(10) // Ingreso por hogar
xtile quintil = ing_decil_pc [pw=factor/`tot_integ'], n(5)
xtile percentil = ing_decil_pc [pw=factor/`tot_integ'], n(100)
quietly summarize decil, meanonly
escalar custom(%4.0f) MetHDeciles = r(max)	// texto para personas (1_hogares.md): en cuántos grupos quedaron ordenados los hogares; solo mide
* Control (libro27): Expenditure.do leyó el decil que DecilPrevio.do dejó en master/<anioenigh>/households.dta; si el ingreso de esta corrida
* cambió (p. ej. altimir_tope) la diferencia es esperada y la siguiente corrida la cierra *
capture confirm file "${SIMROOT}/master/`anioenigh'/households.dta"
if _rc == 0 {
	tempvar decil_exp
	preserve
	quietly {
		use folioviv foliohog numren decil using "${SIMROOT}/master/`anioenigh'/households.dta", clear
		rename decil `decil_exp'
		tempfile decexp
		save `decexp'
	}
	restore
	tempvar orden_dec
	g long `orden_dec' = _n
	quietly merge 1:1 (folioviv foliohog numren) using `decexp', nogen keep(master match) keepusing(`decil_exp') nolabel nonotes noreport
	sort `orden_dec'
	quietly count if `decil_exp' != decil
	noisily _log aviso, tipo(Nota) texto("Deciles: `=strtrim(string(r(N), "%12.0fc"))' personas con un decil distinto del que leyó Expenditure.do (DecilPrevio.do)") ref("libro27, entregable 1")
	drop `decil_exp' `orden_dec'
}

* Label values *
label define decil 1 "I" 2 "II" 3 "III" 4 "IV" 5 "V" 6 "VI" 7 "VII" 8 "VIII" 9 "IX" 10 "X", modify
label values decil decil

label define quintil 1 "I" 2 "II" 3 "III" 4 "IV" 5 "V"
label values quintil quintil

destring sexo, replace
label define sexo 1 "Hombres" 2 "Mujeres"
label values sexo sexo

replace rural = 2 if hablaind == 1
label define rural 1 "Rural" 0 "Urbano" 2 "Indígena"
label values rural rural

g grupoedad = 1 if edad < 5
replace grupoedad = 2 if edad >= 5 & edad < 18
replace grupoedad = 3 if edad >= 18 & edad < 25
replace grupoedad = 4 if edad >= 25 & edad < 65
replace grupoedad = 5 if edad >= 65
label define grupoedad 1 "De 0 a 4" 2 "De 5 a 17" 3 "De 18 a 24" 4 "De 25 a 64" 5 "De 65 y más"
label values grupoedad grupoedad

replace formalmax = 3 if formalmax == 4
label define formalidad 3 "Pemex y otros", modify
label values formalmax formalidad

egen gastoanualTOT = rsum(gas_pc_*)
label var gastoanualTOT "Gasto total (anual)"

* v8.15b (CUAD-0 firma; «impuestos embebidos»): los impuestos netos a los productos (BIE 723656) y a la produccion (D.29 − D.39 BIE: L + K)
* se reparten EXPLICITOS y declarados, fuera de Yl/Yk: ∝ gasto total los de productos (quien los paga al consumir) y ∝ base gravable
* (ing_bruto_tax + ing_bruto_tpm) los de produccion. Ningun Taltimir* los lleva. NTA.do reparte los suyos desde la CSI (ImpProd ∝ Cpriv). *
Distribucion ImpNetProductos, relativo(gastoanualTOT) macro(`ImpNetProductos')
label var ImpNetProductos "Impuestos netos a los productos (BIE 723656) ∝ gasto total: explicitos, fuera de Yl/Yk (v8.15b)"
tempvar basegrav
egen double `basegrav' = rsum(ing_bruto_tax ing_bruto_tpm)
Distribucion ImpNetProduccion, relativo(`basegrav') macro(`=`ImpNetProduccionL'+`ImpNetProduccionK'')
label var ImpNetProduccion "Impuestos netos a la produccion (D.29 − D.39 BIE) ∝ base gravable: explicitos, fuera de Yl/Yk (v8.15b)"

* Compras netas fuera del pais *
Distribucion gasto_anualComprasN, relativo(gastoanualTOT) macro(`ComprasN')

* Sector público *
Distribucion ing_cap_mejoras, relativo(factor) macro(`Mejoras')
Distribucion ing_cap_derechos, relativo(factor) macro(`Derechos')
Distribucion ing_cap_productos, relativo(factor) macro(`Productos')
Distribucion ing_cap_aprovecha, relativo(factor) macro(`Aprovechamientos')
Distribucion ing_cap_otrostrib, relativo(factor) macro(`OtrosTributarios')

* Impuestos al consumo *
* ISAN: se reparte según la compra de vehículos, el rubro Vehi del consumo (Expenditure.do §2.11).
*   Qué cambió: el rubro incluye desde el 1-ene-2027 bicicletas, carretas y animales de tiro, que estaban en Diversos. No pagan ISAN; son el 0.9 % del
*     gasto del rubro en la ENIGH 2024. Tampoco lo pagan los autos usados y las motocicletas, que ya estaban. El método no cambió.
*   Quién lo aprobó: decisión de Ricardo Cantú, 1-ene-2027, al reclasificar los rubros. Dónde se usa: PerfilesSim.do y NTA.do. *
Distribucion ISAN, relativo(gas_pc_Vehi) macro(`ISAN')
Distribucion Importaciones, relativo(gastoanualTOT) macro(`Importaciones')
egen ImpuestosConsumoTOT = rsum(IVA IEPS ISAN Importaciones) 
*tabstat IVATOT IEPSTOT ISAN Importaciones [aw=factor], stat(sum) f(%20.0fc) save



*******************************
*** Sankey: PIB demográfico ***
*******************************
* Yl, Yk y las variables de consumo que leen Sankey.do y NTA.do son POR PERSONA: el ingreso por perceptor (ENIGH) anclado a
* SCN con Altimir, y el consumo del hogar repartido entre sus miembros por perfilpc.ado (perfil edad-sexo, punto fijo;
* Expenditure.do §2), no per capita: un menor de 0-4 recibe ~11 % del gasto en alimentos de un adulto de 30-64. (v8.14) *
* v8.15b (CUAD-0 firma): Yl = D.1 S.14 + 2/3 B.3n; Yk = D.4 neto (− D.442) + 1/3 B.3n + B.2n (alquiler imputado + rentas efectivas con
* rentas_celda = b2n) + depreciacion (CapFij BIE ∝ ing_capital). Yl + Yk + OyE ya NO suma el PIB: la identidad vive en §9.1 con las filas de sector. *
egen double Yl = rsum(ing_subor ing_mixtoL)
label var Yl "Ingreso laboral (anual)"

*noisily Perfiles Yl [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso laboral")
noisily Simulador Yl [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso laboral (anual)") reboot boot($bootstrap)

egen double Yk = rsum(ing_capital ing_mixtoK ing_estim_alqu `cap3b2n' gasto_anualDepreciacion)
label var Yk "Ingresos de capital (anual)"
*noisily Perfiles Yk [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso de capital")
noisily Simulador Yk [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingresos de capital (anual)") reboot boot($bootstrap)

* Gates de Yl y Yk contra las celdas S.14 (1e-9 relativo) *
tabstat Yl Yk gasto_anualDepreciacion [aw=factor], stat(sum) save
local SumYl = r(StatTotal)[1,1]
local SumYkNeto = r(StatTotal)[1,2] - r(StatTotal)[1,3]
_tabla_anclas clear
_tabla_anclas gate, texto("Σ Yl = D.1 S.14 + 2/3 (B.3n + D.422)") a(`SumYl') b(`=`D1Hog' + `MixAncla'*2/3')
_tabla_anclas gate, texto("Σ Yk − CCF = YAHogS14 − D.442 − 2/3 D.422") a(`SumYkNeto') b(`=`YAHogS14' - `D442n' - `D422ya'')
noisily _tabla_anclas print, titulo("3.2.9  Gates de Yl y Yk contra las celdas S.14") unidad("MXN `anioenigh'") ref("CUAD-0 §5")
if "$TA_GATES_OK" != "1" {
	local gates_ok = 0
	escalar pct CuadGatesOK = 0
}
escalar mxn CuadYlNac = `SumYl'
escalar mxn CuadYkNetoNac = `SumYkNeto'

*noisily Perfiles ingbrutotot [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso bruto total")
noisily Simulador ingbrutotot [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso bruto total") reboot boot($bootstrap)
noisily Simulador ingconpension [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso bruto más pensiones") reboot boot($bootstrap)

*noisily Perfiles gastoanualTOT [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Gasto anual total")
noisily Simulador gastoanualTOT [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Gasto total (anual)") reboot boot($bootstrap)

* v8.15b (suborrow): con "off" (firmado) D.1 y D.4 de S.14 ya son netos del mundo y las variables ROW no existen *
local rowL = 0
local rowK = 0
if "$suborrow" == "on" {
	*noisily Perfiles ing_suborROW [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso laboral ROW")
	noisily Simulador ing_suborROW [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ingreso laboral ROW") reboot boot($bootstrap)
	local rowL "ing_suborROW"
	local rowK "ing_capitalROW"
}

g Ciclodevida = Yl + Yk + ing_remesas + `rowL' - gastoanualTOT
label var Ciclodevida "Ciclo de vida"
*noisily Perfiles Ciclodevida [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ciclo de vida")
noisily Simulador Ciclodevida [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Ciclo de vida") reboot boot($bootstrap)

* libro27 (entregable 4a): Ahorro se conserva (lo lee visualizations/Sankey.do) pero ya no se publica: el ahorro que se publica es el neto
* de los hogares de la cuenta NTA (S_hh, B.8n S.14), en 01_modulos/AhorroNeto.do, que también arma la gráfica Usos *
g Ahorro = ingbrutotot + `rowK' + `rowL' ///
	- gastoanualTOT //- gasto_anualComprasN - gasto_anualGobierno
label var Ahorro "Ahorro (anual)"

label var cuotasTPF "Cuotas a la Seguridad Social"
*noisily Perfiles cuotasTPF [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Cuotas a la Seguridad Social")
noisily Simulador cuotasTPF [fw=factor], aniope(`anioenigh') aniovp(`anioenigh') title("Cuotas a la Seguridad Social") reboot boot($bootstrap)

if "$export" == "" {
	local graphtitle "{bf:Entradas (recursos)}"
	local graphfuente "{bf:Fuente}: Elaborado por el CIEP, con la ENIGH `=anioenigh'."
}
else {
	local graphtitle ""
	local graphfuente ""
}

if "$nographs" == "" {
	graph combine Yl_dec Yk_dec, ///
		name(Recursos, replace) ycommon xcommon

	if "$export" != "" {
		graph export `"$export/Recursos.png"', replace name(Recursos)
	}
	else {
		graph export `"${SIMROOT}/users/$id/graphs/Recursos.png"', replace name(Recursos)
	}

}


**********/
*** END ***
***********
capture drop __*
format ing_* exen_* renta rentas_cobradas %10.0fc
compress
* v8.15b: factores y parametros a la base, para NTA.do suelto, Sankey.do y prueba-nta-identidad.do (sin la sesion de SIM.do) *
char _dta[cuad_params] "$cuad_params"
char _dta[TaltimirSal] "`=string(TaltimirSal, "%21.16g")'"
char _dta[TaltimirSelf] "`=string(TaltimirSelf, "%21.16g")'"
* Alquiler imputado y rentas cobradas: un factor para cada uno, en lugar de TaltimirHouse; TaltimirRentB es el de las rentas antes de depreciación, el
* que usa el ISR (§9). 1-ene-2027; decisión de Ricardo Cantú, 30-dic-2026. Ningún módulo los lee: quedan para rastrear la base. *
char _dta[TaltimirAlqu] "`=string(TaltimirAlqu, "%21.16g")'"
if "$rentas_celda" == "b2n" {
	char _dta[TaltimirRent] "`=string(TaltimirRent, "%21.16g")'"
	char _dta[TaltimirRentB] "`=string(TaltimirRentB, "%21.16g")'"
}
char _dta[TaltimirROWTrans] "`=string(TaltimirROWTrans, "%21.16g")'"
char _dta[InformalidadSalarios] "`=string(`informalidad_salarios', "%21.16g")'"	// §11.1; la lee SIM.do §4.2 (30-dic-2026)
* Lo que hace falta para aplicar la ley del IMSS de otro año a sbc y dias_cot, que están en pesos del año de la encuesta: la UMA y el salario
* mínimo diarios, y los dos factores de la cuota social (§6). Los leen PerfilesSim.do §5 y, por master/perfiles<año>.dta, ISR_Mod.do §6.1. 1-ene-2027.
char _dta[IMSSUma] "`=string(`smdf', "%21.16g")'"
char _dta[IMSSSmg] "`=string(`smg', "%21.16g")'"
char _dta[IMSSIsalud] "`=string(`isalud', "%21.16g")'"
char _dta[IMSSIretiro] "`=string(`iretiro', "%21.16g")'"
save "${SIMROOT}/master/`anioenigh'/households.dta", replace



*****************
** Sankeys NTA **
*****************
** Inputs: Archivo "${SIMROOT}/master/`anio'/households.dta".
** Outputs: Archivos .json en carpeta "/var/www/html/SankeyNTA/.
foreach k in decil sexo grupoedad escol rural {
	run "${SIMROOT}/01_modulos/visualizations/Sankey.do" `k' `anioenigh' SankeyNTA
}


timer off 6
timer list 6
noisily _log tiempo, timer(6) texto("Households")
log close households


if "$textbook" == "textbook" {
	noisily scalarlatex, log(households) alt(H)
}

