****
**** SIMULADOR FISCAL CIEP
**** Ricardo Cantú Calderón
**** ricardocantu@ciep.mx
****
clear all
macro drop _all
capture log close _all
set type double					// el resultado no depende de profile.do ni de la preferencia guardada en cada Stata (sin esto, un Stata nuevo arranca en float)
timer on 1


***
**# 0. SET UP
***
global SIMROOT "/Users/ricardo/Library/CloudStorage/Dropbox-CIEP/Ricardo Cantú/CIEP_Simuladores/SimuladorCIEP"				// CARPETA DEL REPOSITORIO
adopath ++ "${SIMROOT}"
adopath ++ "${SIMROOT}/00_comandos"
set scheme ciep

** 0.1 Token del BIE/INEGI (opcional)
* Si existe set_token.do se carga (token personal); si no, AccesoBIE usa el token de cortesía CIEP.
capture confirm file "${SIMROOT}/set_token.do"
if _rc == 0 {
	run "${SIMROOT}/set_token.do"
}

** 0.2 Parámetros
scalar aniovp = 2027								// ANIO VALOR PRESENTE
scalar anioPE = 2027								// ANIO PAQUETE ECONÓMICO
scalar anioenigh = 2024								// ANIO ENIGH

global id = "`c(username)'"
global idbase "$id"									// ESCENARIO BASE
global bootstrap "250"								// RÉPLICAS BOOTSTRAP
global seed "1111"									// SEMILLA del remuestreo
set seed $seed

** 0.3 Directorio de archivos "users"
capture mkdir "${SIMROOT}/users/"
capture mkdir "${SIMROOT}/users/$id"

** 0.4 Opciones (descomentar para activar; palancas de desarrollo: se editan en el clon y NO se commitean, runbook §10.5)
*  hasta "1"–"7" = paro temprano al cerrar la sección (1 Demografía, 2 Economía, 3 Hogares, 4 Ingresos, 5 Egresos, 6 Deuda,
*  7 Ciclo de vida; vacío = corrida completa); nographs = sin gráficas; update = rehace bases y cachés (§0.6); textbook, rawwip,
*  export abajo; entidad (§0.5) y output (§0.7). Los clones de corrida (-datos, worktrees del ritual) llevan SIM.do de master sin tocar.
//global nographs "nographs"						// SUPRIMIR GRAFICAS
//global textbook "textbook"						// SCALAR TO LATEX
//global rawwip "rawwip"							// RAW EN WORK-IN-PROGRESS
//global hasta "3"									// PARO TEMPRANO (1–7)
//global prueba_salud "on"							// PRUEBA salud_reparto: uso contra bolsillo (solo imprime; al cerrar §5 con hasta = "5" o al final)
//global export "/Users/ricardo/Library/CloudStorage/Dropbox-CIEP/UniversoCIEP/3. Recursos/3.1. Paquetes Económicos/Paquete Económico 2027/4. Documento CIEP/images"
global algebra "algebra"							// FORMA CERRADA SOBRE ESCALARES ("" = ruta micro, solo para auditar paridad)

** 0.5 Entidad federativa
//global entidad "Nuevo León"   // edición local; el default versionado es vacío (nacional)
if "$entidad" != "" {
	SIMentidad "$entidad"
	global entidad "`r(nombre)'"
	capture mkdir "${SIMROOT}/users/$id/`r(abrev)'"
	local ifentidad `"if entidad == "$entidad""'
	noisily _log aviso, tipo(Nota) texto("Entidad federativa: `r(nombre)', clave INEGI `r(clave)', abreviatura `r(abrev)'") ref("runbook §9.7")
}

** 0.6 Update datasets
//global update "update"							// UPDATE BASES DE DATOS
if "$update" == "update" {
	! rm -r "${SIMROOT}/raw/temp/"
	foreach f in deducciones consumption_categ_pc consumption_categ_iva_pc consumption_categ_ieps_pc {
		capture erase "${SIMROOT}/master/`=anioenigh'/`f'.dta"
	}
}

** 0.7 Output file (web)
//global output "output"							// ARCHIVO DE SALIDA (WEB)
if "$output" != "" {
	set linesize 255								
	quietly {
		log using `"${SIMROOT}/users/$id/output.txt"', replace text name(output)
		log off output
	}
}

** 0.8 Parámetros firmados (una línea por parámetro: valor firmado // documento · quién lo lee). Qué hace cada uno y qué mueve
**     si cambia: header §4 «Decisiones» de Households.do (CUAD-0 y los de ingreso/ISR de CUAD-1), Expenditure.do (consumo e IEPS)
**     y NTA.do (CUAD-2). El cuadro de §0.9 los imprime y marca FLAG cuando el valor no es el firmado (los números quedan fuera del
**     baseline publicado: manifest baseline). Cuadratura I (v8.15b, 2026-10-31; CUAD-0 §4, firmado en §4.0):
global pensiones_en_yl "off"						// CUAD-0 §4.0 · lee: Households §2.2, §3; NTA §4
global ing_mixto_depurado "transf_negocios"			// CUAD-0 §4.0 · lee: Households §2, §9; NTA §4
global rentas_celda "b2n"							// CUAD-3 §4.0 (CUAD-0 §4.0 decía b3n) · lee: Households §2, §9
global alq_en_capital "off"							// CUAD-0 §4.0 · único valor; lee: Households §9
global d4_relativo "proxy_propiedad"				// CUAD-0 §4.0 · lee: Households §9, §11.3
global ing_mixto_ancla "b3n_d422"					// CUAD-3 §4.0 · lee: Households §9, §9.1; NTA §4
global altimir_elasticidad "1.75"					// decisión de Ricardo, 1-ene-2027 (antes 1.45, CUAD-3 §4.0) · lee: Households §9 (brecha ∝ Y^ε en D.1 y B.3n; 1.75 = la que publicó del Castillo, 2023; Hacienda la comprueba; 1 = Altimir)
global altimir_tope "0.999"							// CUAD-3 §4.0 (nota 24-dic-2026, decisión de Ricardo) · lee: Households §9 (tope del factor en el percentil 99.9; off = sin tope)
global yk_ancla "b2n_b3n_d4"						// CUAD-0 §4.0 · lee: Households §9.1; NTA §4
global cap4 "fuera"									// CUAD-0 §4.0 · lee: Households §9
global suborrow "off"								// CUAD-0 §4.0 · lee: Households §9; Sankey
global cuotas_d614 "neto"							// CUAD-0 §4.0 · lee: Households §9; NTA §4; Sankey
global oye_en_hub "off"								// CUAD-0 §4.0 · lee: Households §9; NTA §7; Sankey
global salud_reparto "uso"							// decisión de Ricardo, 28-dic-2026 (el 25-dic-2026 entró en prueba, con bolsillo) · lee: GastoPC §2.2, §4; NTA §4.5; PerfilesSim §5; vintage-aportaciones.do lee esta línea (uso = según la institución donde se atendió cada quien, SaludUso.ado; bolsillo = según el gasto de bolsillo en salud, sigue como opción)

** 0.8b Cuadratura II (v8.16.0, 2026-11-08; CUAD-1 §4, firmado en CUAD-1-2-firma.md §B):
global consumo_ancla "p3_s14"						// CUAD-1 §4.0 · lee: Expenditure §4; NTA §4; Sankey
global consumo_precios "comprador"					// CUAD-1 §4.0 · lee: Expenditure §0
global cuotas_por_sector "on"						// CUAD-1 §4.0 · lee: Households §6; NTA §4; ISR_Mod
global isrpm_incidencia "propiedad"					// CUAD-1 §4.0 · lee: Households §10-§11; TasasEfectivas §4
global isr_personas_ancla "d51_s14"					// CUAD-1 §4.0 · lee: NTA §4; Households §11
global isras_share "acotado"						// CUAD-1 §4.0 · lee: Households §11
global obligacion_isrpf_ancla "itan_rangos"			// CUAD-1 §4.0 · lee: Households §11.2
global informalidad "corte"							// CUAD-1 §4.0 · lee: Households §11.1
global ancla_formales "imss"						// CUAD-1 §4.0 · lee: Households §11.1
global iepsnp_macro "divsim"						// CUAD-1 §4.0 · lee: Expenditure §1.2, §6
global ieps_relativo "producto"						// decisión de Ricardo, 31-dic-2026 (antes micro, CUAD-1 §4.0) · lee: PerfilesSim §6; NTA §4 (producto = lo recaudado de cada producto entre quienes lo compran, Expenditure §6.2d; micro = un solo total según el IEPS de ley, sigue para comparar)

** 0.8c Sankey de la economía completa (v8.17.0, 2026-11-08; CUAD-2 §4, firmado en CUAD-1-2-firma.md §A 16, 19-23 y §B 17-18):
global hub "inbd"									// CUAD-2 §4 · lee: NTA §7d
global retenido_a_personas "on"						// CUAD-2 §4 · lee: NTA §4, §7d
global deficit_a_personas "per_capita"				// CUAD-2 §4 · lee: NTA §4, §7d
global isflsh_regla "sector"						// CUAD-2 §4 · lee: NTA §7d (solo sector implementado)
global circuito_d442 "neto"							// CUAD-2 §4 · lee: NTA §4, §7d
global vintage_nodo "si"							// CUAD-2 §4 · lee: NTA §7d
global bruto_neto "neto"							// CUAD-2 §4 · lee: NTA §7d (solo neto implementado)
global financiamiento "un_nodo_4"					// CUAD-2 §4 · lee: NTA §7d
global discrepancia_gasto "fuera"					// CUAD-2 §4 · lee: NTA §7d (solo fuera implementado)
global inter_hogar "balance"						// CUAD-2 §4 · lee: NTA §4

** 0.9 Cuadro de parámetros al arranque (solo log; sesión log-legible). Parámetro · Valor · Firmado · Documento · Lo lee; una línea
**     FLAG por parámetro cuyo valor no sea el firmado (correr-sim.sh inserta los globals alternos antes de este bloque).
noisily _log modulo "Simulador Fiscal CIEP  ·  SIM.do `=aniovp'  ·  id $id  ·  ENIGH `=anioenigh'  ·  bootstrap $bootstrap"
noisily _log cuadro clear
noisily _log cuadro col, titulo("Parámetro") ancho(22)
noisily _log cuadro col, titulo("Valor") ancho(15)
noisily _log cuadro col, titulo("Firmado") ancho(15)
noisily _log cuadro col, titulo("Documento") ancho(12)
noisily _log cuadro col, titulo("Lo lee") flex
noisily _log param, nombre(pensiones_en_yl) firmado(off) doc("CUAD-0 §4.0") lee("Households §2.2, §3; NTA §4")
noisily _log param, nombre(ing_mixto_depurado) firmado(transf_negocios) doc("CUAD-0 §4.0") lee("Households §2, §9; NTA §4")
noisily _log param, nombre(rentas_celda) firmado(b2n) doc("CUAD-3 §4.0") lee("Households §2, §9")
noisily _log param, nombre(alq_en_capital) firmado(off) doc("CUAD-0 §4.0") lee("Households §9 (único valor)")
noisily _log param, nombre(d4_relativo) firmado(proxy_propiedad) doc("CUAD-0 §4.0") lee("Households §9, §11.3")
noisily _log param, nombre(ing_mixto_ancla) firmado(b3n_d422) doc("CUAD-3 §4.0") lee("Households §9, §9.1; NTA §4")
noisily _log param, nombre(altimir_elasticidad) firmado(1.75) doc("1-ene-2027") lee("Households §9")
noisily _log param, nombre(altimir_tope) firmado(0.999) doc("CUAD-3 §4.0") lee("Households §9")
noisily _log param, nombre(yk_ancla) firmado(b2n_b3n_d4) doc("CUAD-0 §4.0") lee("Households §9.1; NTA §4")
noisily _log param, nombre(cap4) firmado(fuera) doc("CUAD-0 §4.0") lee("Households §9")
noisily _log param, nombre(suborrow) firmado(off) doc("CUAD-0 §4.0") lee("Households §9; Sankey")
noisily _log param, nombre(cuotas_d614) firmado(neto) doc("CUAD-0 §4.0") lee("Households §9; NTA §4; Sankey")
noisily _log param, nombre(oye_en_hub) firmado(off) doc("CUAD-0 §4.0") lee("Households §9; NTA §7; Sankey")
noisily _log param, nombre(salud_reparto) firmado(uso) doc("28-dic-2026") lee("GastoPC §2.2, §4; NTA §4.5; PerfilesSim §5")
noisily _log param, nombre(consumo_ancla) firmado(p3_s14) doc("CUAD-1 §4.0") lee("Expenditure §4; NTA §4; Sankey")
noisily _log param, nombre(consumo_precios) firmado(comprador) doc("CUAD-1 §4.0") lee("Expenditure §0")
noisily _log param, nombre(cuotas_por_sector) firmado(on) doc("CUAD-1 §4.0") lee("Households §6; NTA §4; ISR_Mod")
noisily _log param, nombre(isrpm_incidencia) firmado(propiedad) doc("CUAD-1 §4.0") lee("Households §10-§11; TasasEfectivas §4")
noisily _log param, nombre(isr_personas_ancla) firmado(d51_s14) doc("CUAD-1 §4.0") lee("NTA §4; Households §11")
noisily _log param, nombre(isras_share) firmado(acotado) doc("CUAD-1 §4.0") lee("Households §11")
noisily _log param, nombre(obligacion_isrpf_ancla) firmado(itan_rangos) doc("CUAD-1 §4.0") lee("Households §11.2")
noisily _log param, nombre(informalidad) firmado(corte) doc("CUAD-1 §4.0") lee("Households §11.1")
noisily _log param, nombre(ancla_formales) firmado(imss) doc("CUAD-1 §4.0") lee("Households §11.1")
noisily _log param, nombre(iepsnp_macro) firmado(divsim) doc("CUAD-1 §4.0") lee("Expenditure §1.2, §6")
noisily _log param, nombre(ieps_relativo) firmado(producto) doc("31-dic-2026") lee("PerfilesSim §6; NTA §4")
noisily _log param, nombre(hub) firmado(inbd) doc("CUAD-2 §4") lee("NTA §7d")
noisily _log param, nombre(retenido_a_personas) firmado(on) doc("CUAD-2 §4") lee("NTA §4, §7d")
noisily _log param, nombre(deficit_a_personas) firmado(per_capita) doc("CUAD-2 §4") lee("NTA §4, §7d")
noisily _log param, nombre(isflsh_regla) firmado(sector) doc("CUAD-2 §4") lee("NTA §7d")
noisily _log param, nombre(circuito_d442) firmado(neto) doc("CUAD-2 §4") lee("NTA §4, §7d")
noisily _log param, nombre(vintage_nodo) firmado(si) doc("CUAD-2 §4") lee("NTA §7d")
noisily _log param, nombre(bruto_neto) firmado(neto) doc("CUAD-2 §4") lee("NTA §7d")
noisily _log param, nombre(financiamiento) firmado(un_nodo_4) doc("CUAD-2 §4") lee("NTA §7d")
noisily _log param, nombre(discrepancia_gasto) firmado(fuera) doc("CUAD-2 §4") lee("NTA §7d")
noisily _log param, nombre(inter_hogar) firmado(balance) doc("CUAD-2 §4") lee("NTA §4")
noisily _log cuadro print, titulo("§0.8 Parámetros firmados: Cuadratura (CUAD-0, CUAD-1, CUAD-3) y Sankey de la economía completa (CUAD-2)") ref("runbook §15")
foreach p of global LOG_PARAM_FLAGS {
	noisily _log aviso, tipo(FLAG) texto("`p': los números quedan fuera del baseline publicado") ref("manifest baseline") rojo
}
if "$hasta" != "" noisily _log aviso, tipo(Nota) texto("hasta = $hasta: la corrida se detiene al cerrar la sección $hasta") ref("SIM.do §0.4")


***
**# 1. DEMOGRAFÍA
***
noisily Poblacion `ifentidad', anioi(`=aniovp') aniofinal(2070) $textbook $nographs
if "$hasta" == "1" exit


**/
**# 2. ECONOMÍA
***
global paqueteEconomico "CGPE 2027"					// POLÍTICA FISCAL

** 2.1 Producto Interno Bruto (inputs opcionales)
global pib2026 = 1.4127								// AGREGAR O QUITAR AÑOS SEGÚN PROYECCIONES
global pib2027 = 1.9983 							// 39,419.4
global pib2028 = 2.0000 							// 41,816.1
global pib2029 = 2.0000 							// 44,358.5
global pib2030 = 2.0000 							// 47,055.5
global pib2031 = 2.0000 							// 49,916.5
global pib2032 = 2.0000 							// 52,951.4

** 2.2 Deflactor (inputs opcionales)
global def2026 = 3.8								// AGREGAR O QUITAR AÑOS SEGÚN PROYECCIONES
global def2027 = 4.0
global def2028 = 4.0
global def2029 = 4.0
global def2030 = 4.0
global def2031 = 4.0
global def2032 = 4.0

** 2.3 Inflación (inputs opcionales)
global inf2026 = 3.8								// AGREGAR O QUITAR AÑOS SEGÚN PROYECCIONES
global inf2027 = 3.2
global inf2028 = 3.0
global inf2029 = 3.0
global inf2030 = 3.0
global inf2031 = 3.0
global inf2032 = 3.0

** 2.4 PIB + Deflactores
noisily PIBDeflactor `ifentidad', aniovp(`=aniovp') aniomax(2032) $textbook $nographs $update

** 2.5 Sistema de Cuentas Nacionales (sin inputs)
noisily SCN, anio(`=aniovp') $textbook $nographs $update
if "$hasta" == "2" exit



**/
**# 3. HOGARES: ARMONIZACIÓN MACRO-MICRO
***

** 3.1 Encuesta Nacional de Ingresos y Gastos de los Hogares (Usos)
noisily run "${SIMROOT}/01_modulos/DecilPrevio.do" `=anioenigh'		// libro27: el decil (ingreso + pensiones) que lee Expenditure.do
noisily run "${SIMROOT}/01_modulos/Expenditure.do" `=anioPE'

** 3.2 Encuesta Nacional de Ingresos y Gastos de los Hogares (Recursos)
noisily run `"${SIMROOT}/01_modulos/Households.do"' `=anioPE'

** 3.2b Cuenta de Transferencias Nacionales por individuo (NTA-1; año ENIGH, anclas SCN/LIF/PEF de ese año)
noisily run "${SIMROOT}/01_modulos/NTA.do" `=anioenigh'

** 3.2c Ahorro neto de los hogares (S_hh de la cuenta NTA, B.8n S.14)
noisily run "${SIMROOT}/01_modulos/AhorroNeto.do" `=anioenigh'

** 3.3 Perfiles de la política económica actual (Paquete Económico)
noisily run "${SIMROOT}/01_modulos/PerfilesSim.do" `=anioPE'
if "$hasta" == "3" exit



**/
**# 4. SISTEMA FISCAL: INGRESOS
***
set scheme ingresos
noisily LIF if divLIF != 10, anio(`=anioPE') 		///
	by(divCIEP) $update $nographs					///
	title("Ingresos presupuestarios") 				/// Cambiar título de la gráfica
	desde(2016) 									/// Año de inicio para el PROMEDIO
	min(0.75)		 								/// Mínimo 0% del PIB (no negativos)
	rows(2)											//  Número de filas en la leyenda

** 4.1 Parámetros: Ingresos **
escalar pctpib ISRASPIB  =   3.855 					// ISR (asalariados)
escalar pctpib ISRPFPIB  =   0.244 					// ISR (personas f{c i'}sicas)
escalar pctpib CUOTASPIB =   1.782 					// Cuotas (IMSS)

escalar pctpib ISRPMPIB  =   4.244 					// ISR (personas morales)
escalar pctpib OTROSKPIB =   1.650 					// Productos, derechos, aprovech.
escalar pctpib FMPPIB    =   0.535 					// Fondo Mexicano del Petróleo

escalar pctpib PEMEXPIB  =   1.963 					// Organismos y empresas (Pemex)
escalar pctpib CFEPIB    =   1.293 					// Organismos y empresas (CFE)
escalar pctpib IMSSPIB   =   0.256 					// Organismos y empresas (IMSS)
escalar pctpib ISSSTEPIB =   0.186 					// Organismos y empresas (ISSSTE)

escalar pctpib IVAPIB    =   4.485 					// IVA
escalar pctpib ISANPIB   =   0.044 					// ISAN
escalar pctpib IEPSNPPIB =   0.735 					// IEPS (resumido)
escalar pctpib IEPSPPIB  =   1.366 					// IEPS (petrolero)
escalar pctpib IMPORTPIB =   0.590 					// Importaciones



** 4.2 Submódulo ISR (web) **
* Tarifa del ISR (matriz ISR) y tabla del subsidio para el empleo (matriz SE), por omisión.
*   Qué hace: las define 01_modulos/ISR_Tarifa.do, el único lugar donde se escriben; ahí están sus valores, su fuente y su fecha.
*   Por qué: estaban escritas aquí y otra vez en Web.Stata.do §3.1.2, y las dos copias podían separarse.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; método aprobado por Ricardo Cantú el 28-dic-2026.
*   Dónde se usa: §4.4b (cocientes de la regla de tres), output.do (llaves ISRTASA, ISRCUFI e ISRSUBS) y Web.Stata.do §3.1.2.
run "${SIMROOT}/01_modulos/ISR_Tarifa.do"

* Informalidad que mide el modelo: la de asalariados (DED[1,4], aquí) y la evasión e informalidad del IVA (IVAT[13,1], §4.5).
*   Qué hace: las lee de los productos de §3 y las redondea: a dos decimales la de asalariados y a uno la del IVA (runbook §9.6). Son los
*     valores por omisión del formulario del sitio, que los devuelve tal como los muestra.
*   Qué significan los valores: infsal, por ciento de los asalariados que no cotiza en el IMSS ni en el ISSSTE (Households.do §11.1;
*     característica InformalidadSalarios de master/perfiles<año>.dta). infiva, por ciento del IVA que da la ley que no se recauda
*     (Expenditure.do §5.3; característica InformalidadIVA de consumption_categ_iva.dta).
*   Por qué: estaban escritas a mano, 21.06 y 23.1, y caducaban con cada cambio de la encuesta o del método.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; encargo aprobado por Ricardo Cantú.
*   Dónde se usa: ISR_Mod.do, IVA_Mod.do y output.do (llaves ISRDEDU e IVA). Sin esos valores, SIM.do se detiene: hay que correr §3.
* POR CONFIRMAR, sigue a mano porque el modelo no mide lo que pide el formulario:
*   76.84, personas físicas: el modelo solo sabe qué parte de la base de personas físicas no paga ISR (asisFORMALFisicas), y ahí cuenta
*     también a quien no debe nada.
tempname fcar
frame create `fcar'
frame `fcar' {
	use folioviv in 1 using "${SIMROOT}/master/perfiles`=anioPE'.dta", clear
	local infsal = strtrim(string(real("`: char _dta[InformalidadSalarios]'"), "%9.2f"))
	local tasasimss : char _dta[IMSSTasas]		// §4.4
	use folioviv in 1 using "${SIMROOT}/master/`=anioenigh'/consumption_categ_iva.dta", clear
	local infiva = strtrim(string(real("`: char _dta[InformalidadIVA]'"), "%9.1f"))
}
frame drop `fcar'
if real("`infsal'") >= . | real("`infiva'") >= . {
	di as err "SIM.do §4.2: falta la informalidad que mide el modelo (asalariados: `infsal'; IVA: `infiva')."
	di as err "  La escriben Households.do y Expenditure.do: corre §3 completo."
	exit 459
}

		* Artículo 151, último párrafo (LISR) *
*            Ex. UMA	Ex. 	% ing. gravable		% Informalidad PF	% Informalidad Salarios
matrix DED = (5,		15,			76.84, 			`infsal')


** 4.3 Artículo 9, primer párrafo (LISR) **
* Tasa del ISR de personas morales, en por ciento.
*   Por qué va sola: el impuesto es de sociedades y el modelo no les asigna informalidad. Antes llevaba una, 66.53, escrita a mano.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; lo decidió Ricardo Cantú el 30-dic-2026.
*   Dónde se usa: ISR_Mod.do (ISR de personas morales) y output.do (llave ISRMORA, el valor por omisión del formulario del sitio).
*           Tasa ISR PM.
matrix PM = (30)


** 4.4 Parámetros: IMSS e ISSSTE **
* Cuotas del IMSS (CSS_IMSS): siete renglones por patrón, trabajador y Gobierno Federal. Son los valores por omisión del formulario del sitio.
*   Qué hace: las lee de la característica IMSSTasas de master/perfiles<año>.dta, que escribe PerfilesSim.do §5 con la ley de CSS_IMSS_Ley.do.
*   Qué significan los valores: % del salario base de cotización; en la cuota social, % de la UMA. Los renglones que dependen del salario de
*     cada quien llevan su tasa media; los demás, la de la ley.
*   Por qué: estaban escritas aquí y otra vez en Households.do, y eran las medias de 2021.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; orden de Ricardo Cantú del 28-dic-2026, aplicar la ley como está escrita.
*   Dónde se usa: ISR_Mod.do, que mide contra ellas el cambio que pide la persona (no reparte con ellas: reparte con la ley), y output.do
*     (llave CSSIMSS). Sin esos valores, SIM.do se detiene: hay que correr §3.
*   Renglones: 1 enfermedad y maternidad, asegurados; 2 enfermedad y maternidad, pensionados; 3 invalidez y vida; 4 riesgos de trabajo;
*     5 guarderías y prestaciones sociales; 6 retiro, cesantía en edad avanzada y vejez; 7 cuota social.
matrix CSS_IMSS = J(7, 3, .)
forvalues i = 1/7 {
	forvalues j = 1/3 {
		matrix CSS_IMSS[`i',`j'] = real(word("`tasasimss'", 3*(`i' - 1) + `j'))
	}
}
if matmissing(CSS_IMSS) {
	di as err "SIM.do §4.4: faltan las tasas del IMSS en master/perfiles`=anioPE'.dta (`tasasimss')."
	di as err "  Las escribe PerfilesSim.do: corre §3 completo."
	exit 459
}
* Informe Financiero Actuarial ISSSTE 2021 *
* Columna GOBIERNO FEDERAL de las dos matrices: la cuota social no es un porcentaje de la base de cotización.
*   Qué significan los valores: en CSS_IMSS, el renglón «Cuota social» es un porcentaje de la UMA diaria, para quien la recibe.
*     En CSS_ISSSTE, toda la columna es un porcentaje del salario mínimo del Distrito Federal del 1 de julio de 1997
*     (26.45 pesos), actualizado con el INPC: 13.9, la cuota social del seguro de salud (renglón «Cuota social»), y 5.5, la de retiro,
*     cesantía y vejez. Las dos se pagan por trabajador y por día cotizado.
*   Por qué: el renglón de salud traía 391.0, que es la misma cuota social de salud en pesos por mes de 2021 (13.9 % × 26.45 × INPC de
*     diciembre de 2020 / INPC de junio de 1997 × 365/12): estaba dos veces, en dos unidades. Ahora vale 0.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: ISR_Mod.do (cuotasF) y output.do (llaves CSSIMSS y CSSISSSTE, los valores por omisión del formulario del sitio).
matrix CSS_ISSSTE = ///
///	PATRONES	TRABAJADORES	GOBIERNO FEDERAL
	(7.375,		2.750,			0.000	\		/// Seguro de salud, trabajadores
	0.720,		0.625,			0.000	\		/// Seguro de salud, pensionados
	0.750,		0.000,			0.000	\		/// Riesgo de trabajo
	0.625,		0.625,			0.000	\		/// Invalidez y vida
	0.500,		0.500,			0.000	\		/// Servicios sociales y culturales
	6.125,		2+3.175,		5.500	\		/// Retiro, cesantia en edad avanzada y vejez
	0.000,		5.000,			0.000	\		/// Vivienda
	0.000,		0.000,			13.9)			//  Cuota social

** 4.4b Cocientes del submódulo ISR (regla de tres) **
* Qué hace: corre ISR_Mod.do con los parámetros por omisión de §4.2 a §4.4 y escribe master/isr-cocientes.do. No cambia ninguna cifra
*   de esta corrida: no toca los escalares de §4.1, ni las matrices, ni users/$id.
* Qué significan los valores: para ISR de salarios, de personas físicas y de personas morales, y cuotas del IMSS,
*   cociente = cifra de Hacienda de §4.1 / resultado del módulo con los parámetros por omisión. El archivo guarda los tres, el año
*   del Paquete y la fecha, con precisión completa. Desde el 30-dic-2026 guarda también las matrices de §4.2 a §4.4: son los
*   parámetros vigentes contra los que ISR_Mod.do mide el cambio que pide la persona en el sitio.
* Por qué: cuando alguien cambia el ISR en el sitio, ISR_Mod.do calcula con la tarifa y multiplica por ese cociente; así, sin
*   cambios, el sitio da la cifra de Hacienda. Antes los cuatro cocientes estaban escritos a mano en ISR_Mod.do y caducaron.
* Cuándo cambió y quién lo aprobó: 29-dic-2026; método aprobado por Ricardo Cantú el 28-dic-2026 («Va la regla de tres»).
* Dónde se usa: ISR_Mod.do, desde Web.Stata.do §3.1.6 y desde el bloque de abajo. Solo en la corrida nacional: el sitio no calcula
*   por entidad, y una corrida con entidad no debe reescribir el archivo. Con la palanca cambioisrpf encendida tampoco se
*   escribe: entonces §4.2 a §4.4 traen un cambio por probar, no los parámetros por omisión, y el bloque de abajo usa los
*   cocientes de la última corrida sin esa palanca.
if "$entidad" == "" & "`cambioisrpf'" != "1" noisily run "${SIMROOT}/01_modulos/ISR_Mod.do" calibrar

if "`cambioisrpf'" == "1" {
	noisily run "${SIMROOT}/01_modulos/ISR_Mod.do"
	scalar ISRAS = ISR_AS_Mod/100*scalar(pibY)
	escalar pctpib ISRASPIB  = round(ISR_AS_Mod, 0.001)		// NUEVA ESTIMACIÓN ISR ASALARIADOS
	scalar ISRPF = ISR_PF_Mod/100*scalar(pibY)
	escalar pctpib ISRPFPIB  = round(ISR_PF_Mod, 0.001)		// NUEVA ESTIMACIÓN ISR P. FÍSICAS
	scalar ISRPM = ISR_PM_Mod/100*scalar(pibY)
	escalar pctpib ISRPMPIB  = round(ISR_PM_Mod, 0.001)		// NUEVA ESTIMACIÓN ISR P. MORALES
	scalar CUOTAS = CUOTAS_Mod/100*scalar(pibY)
	escalar pctpib CUOTASPIB = round(CUOTAS_Mod, 0.001)		// NUEVA ESTIMACIÓN CUOTAS IMSS
}


** 4.5 Submódulo IVA (web) **
* Qué hace: la tasa general, el tratamiento de cada renglón del formulario y la evasión e informalidad. Son los valores por omisión del sitio.
* Qué hay en cada renglón desde el 31-dic-2026 (Expenditure.do §2.12; decisión de Ricardo Cantú del 31-dic-2026). Los tratamientos no cambian; cambia
*   lo que abarcan:
*   2, alimentos: salen jugos, agua mineral y otras bebidas, cerveza, alcohol y tabaco.
*   4, canasta básica: salen las comidas en restaurante, los refrescos y el agua en compras de menos de 10 litros.
*   6, consumo fuera del hogar: entran desayunos, comidas, cenas y los demás alimentos preparados.
*   10, otros: entran las bebidas distintas de la leche, la cerveza, el alcohol y el tabaco; salen los juegos.
*   Juegos con apuestas y sorteos: exentos y sin renglón; no se pueden cambiar desde el sitio (IVACategorias.ado).
* Dónde se usa: §4.5b (cociente de la regla de tres), IVA_Mod.do y output.do (llave IVA).
matrix IVAT = (16 \     ///  1  Tasa general
	1  \     							///  2  Alimentos, 1: Tasa Cero, 2: Exento, 3: Gravado
	2  \     							///  3  Alquiler, idem
	1  \     							///  4  Canasta basica, idem
	2  \    							///  5  Educacion, idem
	3  \     							///  6  Consumo fuera del hogar, idem
	3  \     							///  7  Mascotas, idem
	1  \     							///  8  Medicinas, idem
	1  \     							///  9  Toallas sanitarias, idem
	3  \     							/// 10  Otros, idem
	2  \     							/// 11  Transporte local, idem
	3  \     							/// 12  Transporte foraneo, idem
	`infiva')   							//  13  Evasion e informalidad IVA, input[0-100]: la mide Expenditure.do §5.3 y se lee en §4.2 (30-dic-2026; runbook §9.6)

** 4.5b Cociente del submódulo IVA (regla de tres) **
* Qué hace: corre IVA_Mod.do con los parámetros por omisión de §4.5 y escribe master/iva-cociente.do. No cambia ninguna cifra de esta corrida: no
*   toca los escalares de §4.1, ni la matriz IVAT, ni users/$id.
* Qué significan los valores: cociente = cifra de la Ley de Ingresos de §4.1 (IVAPIB) / resultado del módulo con los parámetros por omisión. El
*   archivo guarda los tres, el año del Paquete y la fecha, con precisión completa.
* Por qué: cuando alguien cambia el IVA en el sitio, IVA_Mod.do lo calcula con la encuesta y multiplica por ese cociente; así, sin cambios, el
*   sitio da la cifra de Hacienda. Antes la diferencia se declaraba como residuo.
* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú del 28-dic-2026, con el mismo mecanismo que §4.4b.
* Dónde se usa: IVA_Mod.do, desde Web.Stata.do §3.1.7 y desde el bloque cambioiva de §4.6. Solo en la corrida nacional y con la palanca cambioiva
*   apagada, por lo mismo que §4.4b.
if "$entidad" == "" & "`cambioiva'" != "1" noisily run "${SIMROOT}/01_modulos/IVA_Mod.do" calibrar


** 4.6 Parámetros: IEPS **
* Fuente: Ley del IEPS, Artículo 2.
* Ad valorem	Específico
matrix IEPST = (26.5	,	0 		\		/// Cerveza y alcohol 14
		30.0	,	0 		\				/// Alcohol 14+ a 20
		53.0	,	0 		\				/// Alcohol 20+
		160.0	,	0.6166	\				/// Tabaco y cigarros
		30.0	,	0 		\				/// Juegos y sorteos
		3.0	,	0 			\				/// Telecomunicaciones
		25.0	,	0 		\				/// Bebidas energéticas
		0	,	1.5737		\				/// Bebidas saborizadas
		8.0	,	0 			\				/// Alto contenido calórico
		0	,	10.7037		\				/// Gas licuado de petróleo (propano y butano)
		0	,	21.1956		\				/// Combustibles (petróleo)
		0	,	19.8607		\				/// Combustibles (diésel)
		0	,	43.4269		\				/// Combustibles (carbón)
		0	,	21.1956		\				/// Combustibles (combustible para calentar)
		0	,	6.1752		\				/// Gasolina: magna
		0	,	5.2146		\				/// Gasolina: premium
		0	,	6.7865		)				// Gasolina: diésel

if "`cambioiva'" == "1" {
	noisily run "${SIMROOT}/01_modulos/IVA_Mod.do"
	scalar IVA = IVA_Mod/100*scalar(pibY)
	escalar pctpib IVAPIB = round(IVA_Mod, 0.001)			// NUEVA ESTIMACIÓN IVA
}

* Evolución de las tasas efectivas */
*do "${SIMROOT}/01_modulos/visualizations/Graphs_TE.do"

** 4.7 Tasas Efectivas */
noisily TasasEfectivas, anio(`=anioPE') enigh
if "$entidad" != "" noisily run "${SIMROOT}/01_modulos/TasasEfectivasEntidad.do" `=anioPE' "$entidad"	// v8.13a: TE micro/micro de la entidad (TasasEfectivasMicro via SIMentidad) -> users/$id/<ABREV>/tasas-efectivas.json; con el global vacio no corre
if "$hasta" == "4" exit



**/
**# 5. SISTEMA FISCAL: EGRESOS
***
set scheme ciep	
noisily PEF, anio(`=anioPE') by(divSIM) $update 		///
	title(" ") 								/// Cambiar título
	desde(2016) 							/// Año de inicio PROMEDIO
	min(0) 									/// Mínimo 0% del PIB (resumido)
	rows(2)									// Número de filas en la leyenda

** 5.1 Parámetros: Gasto **
escalar pctpib iniciaA     =   0.000    	// Inicial
escalar pctpib basica      =   2.080    	// Educación b{c a'}sica
escalar pctpib medsup      =   0.405    	// Educación media superior
escalar pctpib superi      =   0.450    	// Educación superior
escalar pctpib posgra      =   0.029    	// Posgrado
escalar pctpib eduadu      =   0.015    	// Educación para adultos
escalar pctpib otrose      =   0.243    	// Otros gastos educativos
escalar pctpib invere      =   0.081    	// Inversión en educación
escalar pctpib cultur      =   0.059    	// Cultura, deportes y recreación
escalar pctpib invest      =   0.159    	// Ciencia y tecnología

escalar pctpib ssa         =   0.179    	// SSalud
escalar pctpib imssbien    =   0.715    	// IMSS-Bienestar
escalar pctpib imss        =   1.500    	// IMSS (salud)
escalar pctpib issste      =   0.223    	// ISSSTE (salud)
escalar pctpib pemex       =   0.045    	// Pemex (salud)
escalar pctpib issfam      =   0.037    	// ISSFAM (salud)
escalar pctpib invers      =   0.186    	// Inversión en salud

escalar pctpib pam         =   1.474  		// Pensión Bienestar
escalar pctpib penimss     =   2.882 		// Pensión IMSS
escalar pctpib penisss     =   1.040 		// Pensión ISSSTE
escalar pctpib penpeme     =   0.240 		// Pensión Pemex
escalar pctpib penotro     =   0.508		// Pensión CFE, LFC, ISSFAM, Ferronales

escalar pctpib gascfe      =   1.006   		// Gasto en CFE
escalar pctpib gaspemex    =   0.404   		// Gasto en Pemex
escalar pctpib gassener    =   0.253   		// Gasto en SENER
escalar pctpib gasinverf   =   1.042   		// Gasto en inversión (energía)
escalar pctpib gascosdeue  =   0.515   		// Gasto en costo de la deuda (energía)

escalar pctpib gasinfra    =   1.568   		// Gasto en Otras Inversiones
escalar pctpib gasotros    =   1.714   		// Otros gastos
escalar pctpib gasfeder    =   4.190  		// Participaciones y Otras aportaciones
escalar pctpib gascosto    =   3.687   		// Gasto en Costo de la deuda

scalar ingbasico18 =               1  		// 1: Incluye menores de 18 anios, 0: no
scalar ingbasico65 =               1  		// 1: Incluye mayores de 65 anios, 0: no
escalar pctpib IngBas      =       0  		// Ingreso b{c a'}sico
escalar pctpib gasmadres   =   0.009   		// Apoyo a madres trabajadoras
escalar pctpib gascuidados =   0.047   		// Gasto en cuidados

* Evolución de los gastos per cápita */
*do "${SIMROOT}/01_modulos/visualizations/Graphs_PC.do"	// <-- MUY tardado. MUY pesado.

** 5.1b Precache de lo invariante (v8.12 fase 2a) **
* Lo que el flujo web recalculaba en cada clic sin depender del formulario (colapso de
* master/PEF.dta, base de hogares de GastoPC §2, colapsos de los *RECprom) se calcula aquí
* UNA vez y queda en users/$id/cache/ con sello; GastoPC, cache / FiscalGap lo exigen (igual
* que los *RECprom: sin fallback). Va después de PEF (master/PEF.dta existe) y de §3 (RECprom).
noisily Precache, aniope(`=anioPE') aniovp(`=aniovp')

** 5.2 Gasto per cápita **
noisily GastoPC educacion salud pensiones energia resto transferencias, aniope(`=anioPE') aniovp(`=aniovp') cache
if "$hasta" == "5" & "$prueba_salud" == "on" noisily run "${SIMROOT}/05_scripts/pruebas/prueba-salud-reparto.do"
if "$hasta" == "5" exit



**/
**# 6. SISTEMA FISCAL: DEUDA
***

* SHRFSP: Total, Interno, Externo (como % del PIB)
*                		2026  2027  2028  2029  2030  2031  2032
matrix shrfsp = 		(54.0, 55.0, 55.6, 56.1, 56.4, 56.5, 56.5)
matrix shrfspInterno = 	(42.5, 43.6, 44.4, 45.0, 45.5, 45.7, 45.9)
matrix shrfspExterno = 	(11.4, 11.4, 11.2, 11.1, 10.9, 10.8, 10.6)
* SHRFSP:      Total, PIDIREGAS, IPAB, FONADIN, Deudores, Banca, Adecuaciones, Balance (como % del PIB)
matrix rfsp =  (4.1, 0.10, 0.10, 0.10, 0.00,-0.10, 0.30, 3.6 \ 		/// 2026
				3.9, 0.15, 0.15, 0.00,-0.10,-0.10, 0.40, 3.4 \ 		/// 2027
				3.7, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 3.2 \ 		/// 2028
				3.6, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 3.1 \ 		/// 2029
				3.4, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 2.9 \ 		/// 2030
				3.2, 0.10, 0.10,-0.10, 0.00,-0.10, 0.50, 2.7 \ 		/// 2031
				3.1, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 2.6) 		//  2032
* SHRFSP: Tipo de cambio (MXN/USD)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix tipoDeCambio = 	(17.6, 17.9, 18.1, 18.2, 18.3, 18.6, 18.6)
* Balance primario (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix balprimario = 	(-0.1, -0.5, -0.5, -0.5, -0.7, -0.9, -1.0)
* Costo de la deuda (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix costodeuda = 	(3.7,  4.04,  3.7,  3.6,  3.7,  3.7,  3.7)
* Ingresos (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix ingresos = 		(23.0,  23.2,  22.8,  22.8,  22.8,  22.8,  22.8)
* Gastos (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix egresos = 		(26.6,  26.7,  26.0,  25.9,  25.7,  25.5,  25.4)

forvalues k = 2026(1)2032 {
	local j = `k' - 2026 + 1
	global shrfsp`k' = shrfsp[1,`j']
	global shrfspInterno`k' = shrfspInterno[1,`j']
	global shrfspExterno`k' = shrfspExterno[1,`j']
	global rfsp`k' = rfsp[`j',1]
	global rfspPIDIREGAS`k' = rfsp[`j',2]
	global rfspIPAB`k' = rfsp[`j',3]
	global rfspFONADIN`k' = rfsp[`j',4]
	global rfspDeudores`k' = rfsp[`j',5]
	global rfspBanca`k' = rfsp[`j',6]
	global rfspAdecuaciones`k' = rfsp[`j',7]
	global rfspBalance`k' = rfsp[`j',8]
	global tipoDeCambio`k' = tipoDeCambio[1,`j']
	global balprimario`k' = balprimario[1,`j']
	global costodeuda`k' = costodeuda[1,`j']
	global ingresos`k' = ingresos[1,`j']
	global egresos`k' = egresos[1,`j']
}

* SHRFSP: comando *
set scheme deuda
*scalar tasaEfectiva = 6.67
noisily SHRFSP, anio(`=anioPE') ultanio(2002) $nographs $update $textbook
if "$hasta" == "6" exit



**/
**# 7. CICLO DE VIDA FISCAL
***
set scheme ciep
use `"${SIMROOT}/users/$id/ingresos.dta"', clear
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/users/$id/gastos.dta", nogen
if "`cambioisrpf'" == "1" {
	capture merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/users/$id/isr_mod.dta", ///
		nogen replace update keepus(ISRAS_Sim ISRPF_Sim ISRPM_Sim CUOTAS_Sim)
}
if "`cambioiva'" == "1" {
	capture merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/users/$id/iva_mod.dta", ///
		nogen replace update keepus(IVA_Sim)
}

** 7.1 (+) Impuestos y aportaciones
egen AlTrabajo = rsum(ISRPF_Sim ISRAS_Sim CUOTAS_Sim)
egen AlCapital = rsum(ISRPM_Sim OTROSK_Sim)
egen AlConsumo = rsum(IVA_Sim IEPSNP_Sim IEPSP_Sim ISAN_Sim IMPORT_Sim)

capture drop ImpuestosAportaciones
egen ImpuestosAportaciones = rsum(ISRPM_Sim ISRAS_Sim ISRPF_Sim CUOTAS_Sim IVA_Sim IEPSNP_Sim IEPSP_Sim ISAN_Sim IMPORT_Sim) // FMP_Sim OTROSK_Sim

** 7.2 (-) Gastos
replace Pensiones = Pensiones + Pensión_AM
capture drop ingconpension
egen double ingconpension = rsum(ingbrutotot Pensiones)	// libro27: el ingreso que ordena los deciles (Households.do §12)
label var ingconpension "Ingreso bruto más pensiones"
capture drop Transferencias
egen Transferencias = rsum(Pensiones IngBasico Educacion Salud OtrasInversiones)

** 7.3 (=) Aportaciones netas **
capture drop AportacionesNetas
g AportacionesNetas = ImpuestosAportaciones - Transferencias

if "$textbook" == "" {
	label var AlTrabajo "Impuestos al trabajo"
	label var AlCapital "Impuestos al capital"
	label var AlConsumo "Impuestos al consumo"
	label var ImpuestosAportaciones "Impuestos y contribuciones"

	label var Pensiones "Pensiones contributivas"
	label var IngBasico "Transferencias"
	label var Educacion "Educación"
	label var Salud "Salud"
	label var OtrosGastos "Otros gastos"

	label var Transferencias "Transferencias públicas"
	label var AportacionesNetas "Ciclo de vida de las aportaciones netas"
}
foreach k of varlist /*AlTrabajo AlCapital AlConsumo ///
	ISRPM ISRAS ISRPF CUOTAS IVA IEPSNP IEPSP ISAN IMPORT ///
	Pensiones IngBasico Educacion Salud OtrosGastos Energia ///
	ImpuestosAportaciones Transferencias*/ AportacionesNetas {
	*noisily Perfiles `k' if `k' != 0 [fw=factor], aniovp(`=aniovp') aniope(`=anioPE') $nographs //boot(10)
	noisily Simulador `k' if `k' != 0 [fw=factor], aniovp(`=aniovp') aniope(`=anioPE') $nographs reboot title("") bootstrap(1)	// sin réplicas
}
save `"${SIMROOT}/users/$id/aportaciones.dta"', replace

if "$textbook" == "textbook" {
	noisily scalarlatex, log(perfiles) alt(perf)
}
if "$hasta" == "7" exit



**/
*** 8. (*) Cuentas generacionales
***
*noisily CuentasGeneracionales AportacionesNetas, anio(`=anioPE') discount(8)

** 8.1 Brecha fiscal
set scheme deuda
noisily FiscalGap, anio(`=anioPE') end(`=anioPE+5') aniomin(2016) $nographs desde(2016) discount(8)

** 8.2 Sankey del sistema fiscal
foreach k in decil grupoedad sexo rural escol {
	noisily run "${SIMROOT}/01_modulos/visualizations/SankeySF.do" `k' `=anioPE'
}
if "$entidad" != "" {
	foreach k in quintil grupoedad sexo rural escol {
		noisily run "${SIMROOT}/01_modulos/visualizations/SankeySF.do" `k' `=anioPE' "$entidad"
	}
	noisily run "${SIMROOT}/01_modulos/visualizations/CicloEntidad.do" `=anioPE' "$entidad"
}



***/
**** Touchdown!!!
****
timer off 1
noisily _log modulo "TOUCH-DOWN  ·  SIM.do completo"
noisily _log tiempo, timer(1) texto("SIM.do")
if "$output" == "output" run "${SIMROOT}/01_modulos/output.do"
if "$prueba_salud" == "on" noisily run "${SIMROOT}/05_scripts/pruebas/prueba-salud-reparto.do"
