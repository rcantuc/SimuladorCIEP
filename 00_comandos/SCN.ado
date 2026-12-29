*! version 8.7 CIEP 08nov2026 (v8.17.0, sesion 8.17 / CUAD-2: lector SCNSectores con las celdas CSI por sector institucional del Sankey de la economia completa, escalares y cuadro con gates Σ B.5n/B.6n/B.8n/B.9 por sector = S.1; v8.15.2, PR de datos scn-congelado-2024: UpdateSCN lee SOLO el asset congelado raw/SCN/ (525 series completas tal como las publica INEGI, «2025 p1» etiquetado); anclas en anioenigh, el pastcast de §1.2 parte del ultimo año congelado)
*!*******************************************
*!***                                    ****
*!***    Sistema de Cuentas Nacionales   ****
*!***    BIE/INEGI                       ****
*!***    Autor: Ricardo                  ****
*!***    Version: 8.0                    ****
*!***    Última actualización: 03jul2026 ****
*!***                                    ****
*!*******************************************
* §1 Propósito (procedencia: 00_comandos/SCN.sthlp «Descripción»; 02_documentacion/_para-el-generador/scn-celdas.md encabezado): `SCN` descarga, procesa y proyecta el Sistema
*   de Cuentas Nacionales (SCN) de México integrando dos fuentes oficiales del INEGI: BIE (ingreso, producción bruta, consumo de hogares, gasto de
*   gobierno y PIB por actividad económica) y CSI (cuentas por sectores institucionales: ingreso mixto, cuotas de seguridad social, subsidios y
*   excedentes de operación). Permite descomponer el PIB por sus tres métodos y obtener la distribución funcional del ingreso entre trabajo, capital y
*   depreciación; es insumo de TasasEfectivas, GastoPC, Households y NTA. Lo que el motor lee es master/SCN.dta, construido por UpdateSCN a partir de
*   las 525 series del BIE y los tabulados CSI congelados en raw/SCN/ (asset scn-congelado-2024.zip; anclas en anioenigh, marco del Paquete desde el
*   último año congelado).
* §2 Entradas (procedencia: CUAD-0 §2 filas «CSI» y «BIE, series SCN»; manifest.json scn_vintage; 02_documentacion/_para-el-generador/scn-celdas.md):
*   | Base | Fuente / institución | Vintage usado | Variables clave | Llave única | Sello |
*   | BIE, 525 series del SCN (raw/SCN/bie/<serie>.csv → master/SCN.dta) | INEGI, vía AccesoBIE; asset scn-congelado-2024.zip | el que registra el manifest por serie (scn_vintage.bie.<serie>: sha256, fecha de consulta, etiqueta INEGI, vía); último congelado «2025 p1» | PIB, RemSalSS, ExNOp*, ROW*, CapFij, ConHog y las de scn-celdas.md tabla A | anio | amarillo (vintage BIE vs CSI declarado) |
*   | CSI_103/106/109/112/115/118/121 = S.1, S.11, S.12, S.13, S.14, S.15, S.2 (raw/SCN/CSI_1xx.xlsx) | INEGI, base 2018, serie 2003–2024, «2024 revisada»; mismo asset | el manifest manda su sha256 (scn_vintage.csi) | filas de scn-celdas.md tabla B (cuadro + fila + columna) | cuadro + fila + columna (AR U/A, AS R/P) | amarillo |
* §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md fila 4):
*   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
*   | Cuentas nacionales por sector | Cuentas económicas integradas por sector institucional, con hogares separados de ISFLSH si es posible; al menos 5 años consecutivos; vintage identificable | INEGI, cuentas por sector institucional (CSI; canal BIE, congelado en raw/, política §4 bis de CUAD-0): S.11, S.12, S.13, S.14, S.15, S.2; partidas D.1, B.2n, B.3n, D.21/D.31, D.29/D.39, D.4, D.5, D.61, D.62, D.63, D.7, D.8, P.3, P.32, P.51c, B.5n, B.6n, B.8n, B.9 |
program define SCN, return
quietly {
	timer on 33

	** 0.2 Revisa si existe el scalar aniovp **
	capture confirm scalar aniovp
	if _rc == 0 {
		local aniovp = scalar(aniovp)
	}
	else {
		local aniovp : di %td_CY-N-D  date("$S_DATE", "DMY")
		local aniovp = substr(`"`=trim("`aniovp'")'"',1,4)
	}

	capture use in 1 using "${SIMROOT}/master/SCN.dta", clear
	syntax [, ANIO(int `aniovp') ANIOMAX(int 2050) NOGraphs UPDATE TEXTBOOK]

	noisily _log modulo "SCN  ·  Sistema de Cuentas Nacionales, año `anio'" ref("CUAD-0 §4 bis; runbook §9")



	***
	*** 1. Databases and variable definitions
	***
	capture confirm file "${SIMROOT}/master/SCN.dta"
	if _rc != 0 | "`update'" == "update" {
		noisily _log aviso, tipo(UPDATE) texto("SCN.dta se reconstruye desde el asset congelado; puede tardar varios minutos") ref("runbook §9")
		noisily UpdateSCN `update'
	}

	** 1.1. PIBDeflactor
	PIBDeflactor, anio(`anio') nographs nooutput
	local anio_exo = r(anio_exo)
	//local geo = r(geo)

	* tempfile en lugar de un intermedio en disco (v8.0.7): antes se guardaba
	* basepib.dta en un subdirectorio de temporales del sitio, que en
	* deployments limpios del VPS no existía y SCN tronaba con r(603). El
	* tempfile vive donde Stata decide y se limpia solo (mismo principio que
	* ensure_asset: cero estado de directorios externo).
	tempfile basepib
	save `"`basepib'"', replace



	**************************
	** 1.1b. Sector hogares S.14 (NTA-1, 2026-10-27; aditivo) **
	* Un master/SCN.dta construido antes de NTA-1 no trae B.8b/B.8n ni P.3/P.4 del sector hogares (ni, desde
	* NTA-1b, D.61/D.614, D.8, D.62, D.759 de S.14 y D.21/D.31 de la economía total). Se leen UNA vez de los
	* tabulados ya descargados (raw/temp/SCN/CSI_115.xlsx y CSI_103.xlsx, los mismos de §17/§22 de UpdateSCN)
	* y se guardan en master/SCN.dta; no se vuelve a correr UpdateSCN ni se toca el BIE. Si falta cualquiera
	* de las series de la lista se releen todas (update replace: una base enriquecida por NTA-1 se completa).
	* Si el tabulado no está, las series faltan y los escalares de abajo no se definen (FLAG, no se inventa).
	* v8.15b (E4, CUAD-0 §4 bis): sello de las anclas SCN. Una vez por sesion se verifica el asset congelado raw/SCN/ (sha256 contra
	* manifest.json scn_vintage): verde si todo esta y coincide; amarillo si no hay asset (el motor leyo raw/temp/, descarga en caliente). *
	if "$SCN_CONGELADO_SELLO" == "" noisily SCNCongelado
	use in 1 using "${SIMROOT}/master/SCN.dta", clear
	local faltaS14 = 0
	SCNSectores vars
	foreach v in AhorroHogN AhorroHogB ConHogS14 ConEfecHogS14 CuotasHogS14 ImpNetosProdS1 AjustePensHog PrestSocHog OtrasTransfHog YAHogS14 D1HogS14 D442Hog D422Hog B5nNoFin B5nGob B5nS1 RowPrimNeto ImpIngHog OtrasTransfHogR D51HogS14 D51NoFin D51Fin ConISFLSH CuotasGobR CuotasFinR CuotasNoFinR CuotasISFLSHR B2nNoFin B2nFin `scn_sectores_vars' {
		capture confirm variable `v'
		if _rc != 0 local faltaS14 = 1
	}
	if `faltaS14' {
		capture noisily SCNHogaresS14
		if _rc == 0 {
			use "${SIMROOT}/master/SCN.dta", clear
			merge 1:1 anio using "${SIMROOT}/raw/temp/HogaresS14.dta", nogen keep(master match) update replace
			order AhorroHogB AhorroHogN ConHogS14 ConEfecHogS14 ContribSocHog ContribComplHog CuotasHogS14 ImpProductosS1 SubProductosS1 ImpNetosProdS1 AjustePensHog PrestSocHog OtrasTransfHog ExNOpHogS14 MixNHogS14 RentaPropHogR RentaPropHogU YAHogS14 D1HogS14 D442Hog D422Hog RemesasHogS14 ImpIngHog OtrasTransfHogR OtrasTransfHogU B5nNoFin B5nFin B5nGob B5nISFLSH ImpProdGobR SubGobR RentaPropGobR RentaPropGobU RemRowU RentaPropRowU RentaPropRowR PIBCSI CapFijCSI B5nS1 RowPrimNeto D51HogS14 D51NoFin D51Fin ConISFLSH CuotasGobR CuotasFinR CuotasNoFinR CuotasISFLSHR B2nNoFin B2nFin `scn_sectores_vars', before(IngDisp)
			save "${SIMROOT}/master/SCN.dta", replace
		}
		else {
			noisily _log aviso, tipo(FLAG) texto("SCN sin series S.14 de hogares (CSI_115/CSI_103): AhorroHog, TransfEspecie y las anclas NTA-1b no se definen") ref("CUAD-0 §4 bis") rojo
		}
	}

	**************************
	** 1.1. Merge databases **
	use "${SIMROOT}/master/SCN.dta", clear
	merge 1:1 (anio) using `"`basepib'"', nogen keep(matched)
	scalar aniomax = `aniomax'
	tsset anio



	******************************
	** 1.2. Forecast & Pastcast **
	order indiceY-lambda, last

	* v8.15.2: la proyeccion parte de la ultima observacion del asset congelado (hoy «2025 p1», preliminar, etiquetada en manifest scn_vintage);
	* las anclas (S.14, PIB del año ENIGH) leen anioenigh. Documentado en 02_documentacion/_para-el-generador/scn-celdas.md. *
	* guarda el {c u'}ltimo año para el que hay un valor de PIB *
	forvalues k = `=_N'(-1)1 {
		if RemSalSS[`k'] != . & "`latest'" == "" {
			local latest = anio[`k']
		}
		if RemSalSS[`k'] == . & "`latest'" != "" {
			local first = anio[`k'-1]
		}
		
	}

	/* Calcula los valores futuros de las variables a partir de la {c u'}ltima 
	observaci{c o'}n y los valores anteriores de 2002 a 1993 (utiliza la tasa de 
	crecimiento del PIB en t{c e'}rminos nominales */
	foreach k of varlist RemSalSS-IngDisp {
		replace `k' = L.`k'*pibYR/L.pibYR*indiceY/L.indiceY if `k' == .
		forvalues j = 2002(-1)1993 {
			replace `k' = F.`k'*L.pibYR/pibYR*L.indiceY/indiceY if anio == `j'
		}
	}
	

	*******************************/
	** 1.3. Construir cuentas (C) **

	** R.1. Observacion **
	forvalues k = 1(1)`=_N' {
		if anio[`k'] == `anio' {
			local obs = `k'
			continue, break
		}
	}


	**
	** A. Generaci{c o'}n de la producci{c o'}n
	**
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "A. Cuenta de producción, bruta"
	noisily _log cuadro fila "(+) Producción bruta" "ProdT[`obs']" "ProdT[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(-) Consumo intermedio" "ConsInt[`obs']" "ConsInt[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Valor agregado" "(ProdT[`obs']-ConsInt[`obs'])" "(ProdT[`obs']-ConsInt[`obs'])/PIB[`obs']*100", sep negrita
	noisily _log cuadro fila "(+) Impuestos a los productos" "(ImpNet[`obs'])" "(ImpNet[`obs'])/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Producto Interno Bruto" "(PIB[`obs'])" "(PIB[`obs'])/PIB[`obs']*100", sep negrita

	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")

	* Returns *
	escalar mxn ProdBruta = ProdT[`obs']
	escalar pctpib ProdBrutaPIB = ProdT[`obs']/PIB[`obs']*100

	escalar mxn ConsInter = ConsInt[`obs']
	escalar pctpib ConsInterPIB = ConsInt[`obs']/PIB[`obs']*100

	escalar mxn ValoAgreg = (ProdT[`obs']-ConsInt[`obs'])
	escalar pctpib ValoAgregPIB = (ProdT[`obs']-ConsInt[`obs'])/PIB[`obs']*100

	escalar mxn ImpuProdu = ImpNet[`obs']
	escalar pctpib ImpuProduPIB = ImpNet[`obs']/PIB[`obs']*100


	**
	** B. Generaci{c o'}n de ingresos
	**

	* Ajustes Remuneraciones a asalariados y Seguridad Social *
	replace RemSal = RemSal - SSImputada

	** B.1. Ingreso mixto **
	g double MixN = IngMixto - DepMix
	format MixN %20.0fc
	label var MixN "Ingreso mixto neto"
	
	g double MixL = MixN*2/3 				//	<-- NTA metodolog{c i'}a
	format MixL %20.0fc
	label var MixL "Ingreso mixto (laboral)"

	g double MixK = MixN*1/3 + DepMix 		//	<-- NTA metodolog{c i'}­a
	format MixK %20.0fc
	label var MixK "Ingreso mixto (capital)"

	g double MixKN = MixK - DepMix
	format MixKN %20.0fc
	label var MixKN "Ingreso mixto neto (capital)"

	/* NOTA: ROW es la suma de los tres componentes del resto del mundo */
	g double ROW = (ROWRemR - ROWRemP) + (ROWTransR - ROWTransP) + (ROWPropR - ROWPropP)
	format ROW %20.0fc
	label var ROW "Resto del mundo (total)"

	** B.3. Ingreso de capital neto **
	/* NOTA: Los componentes desagregados del excedente de operación del BIE 
	   (ExNOpNoFin, ExNOpFin, ExNOpISFLSH, ExNOpHog, ExNOpGob) provienen de tablas 
	   diferentes que no son consistentes con el ExBOp agregado. La suma de las 
	   partes es ~820 mil millones mayor que (ExBOp - CapFij).
	   
	   Para garantizar consistencia con el PIB oficial y que la sección B.1 cuadre 
	   (Yl + CapIncImp = PIN + CapFij = PIB), se calcula ExNOpSoc como RESIDUO 
	   en lugar de sumar los componentes desagregados:
	   
	   ExNOpSoc = (ExBOp - CapFij) - MixN - ExNOpHog - ExNOpGob
	   
	   Esto absorbe la discrepancia estadística del INEGI en el excedente de sociedades. */
	g double ExNOpSoc = (ExBOp - CapFij) - MixN - ExNOpHog - ExNOpGob
	format ExNOpSoc %20.0fc
	label var ExNOpSoc "Sociedades e ISFLSH (ajustado)"

	** B.4 Ingreso de capital **
	g double Capital = ExNOpSoc + MixKN + ExNOpHog + ExNOpGob
	format Capital %20.0fc
	label var Capital "Ingreso de capital"

	** B.5. Impuestos Netos **
	g double ImpNetProduccion = ImpProduccion + SubProduccion
	format ImpNetProduccion %20.0fc
	label var ImpNetProduccion "Impuestos netos a la producci{c o'}n e importaciones"

	g double ImpNetProduccionL = ImpNetProduccion*(RemSalSS + MixL)/(RemSalSS + MixL + Capital)
	format ImpNetProduccionL %20.0fc
	label var ImpNetProduccionL "Impuestos netos a la producci{c o'}n e importaciones (laboral)"

	/* NOTA: La discrepancia estadística del INEGI (~1.3 mil millones) entre 
	   PIB oficial y la suma RemSalSS + ExBOp + ImpNetProduccion + ImpNet
	   se absorbe en ImpNetProduccionK para garantizar que:
	   Yl + CapIncImp + CapFij = PIB (exactamente 100%) */
	g double DiscEstPIB = PIB - (RemSalSS + MixL + Capital + ImpNetProduccion + ImpNet + CapFij)
	format DiscEstPIB %20.0fc
	label var DiscEstPIB "Discrepancia estadística PIB"
	
	g double ImpNetProduccionK = ImpNetProduccion - ImpNetProduccionL + DiscEstPIB
	format ImpNetProduccionK %20.0fc
	label var ImpNetProduccionK "Impuestos netos a la producci{c o'}n e importaciones (capital, ajustado)"

	g double ImpNetProductos = ImpProductos - SubProd
	format ImpNetProductos %20.0fc
	label var ImpNetProductos "Impuestos netos sobre los productos"

	g double ImpuestosNetos = Imp - Sub
	format ImpNet %20.0fc
	label var ImpNet "Impuestos sobre los productos, producci{c o'}n e importaciones"	

	** B.6. Ingreso laboral bruto **
	g double Yl = RemSalSS + MixL + ImpNetProduccionL
	format Yl %20.0fc
	label var Yl "Ingreso laboral"

	** B.7. Ingresos de capital con impuestos *
	g double CapIncImp = Capital + ImpNetProduccionK + ImpNet
	format CapIncImp %20.0fc
	label var CapIncImp "Ingreso de capital (netos con impuestos)"

	** B.8. Producto Interno Neto **
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "B.1 Cuenta de distribución del ingreso"
	noisily _log cuadro fila "(+) Remuneración de asalariados" "RemSal[`obs']" "RemSal[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Contribuciones sociales" "SSEmpleadores[`obs']+SSImputada[`obs']" "(SSEmpleadores[`obs']+SSImputada[`obs'])/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Ingreso mixto, laboral" "MixL[`obs']" "MixL[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Impuestos a la producción, laboral" "ImpNetProduccionL[`obs']" "ImpNetProduccionL[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Ingresos laborales" "Yl[`obs']" "Yl[`obs']/PIB[`obs']*100", sep negrita

	noisily _log cuadro fila "(+) Ingresos de capital, neto más impuestos" "CapIncImp[`obs']" "CapIncImp[`obs'] /PIB[`obs']*100"

	/* NOTA: Se muestra Yl + CapIncImp como PIN para garantizar consistencia aritmética.
	   La diferencia con el PIN oficial del BIE (~1.3 mil millones) es discrepancia estadística. */
	noisily _log cuadro fila "(=) Producto Interno Neto" "Yl[`obs']+CapIncImp[`obs']" "(Yl[`obs']+CapIncImp[`obs'])/PIB[`obs']*100", sep negrita
	noisily _log cuadro fila "(+) Consumo de capital fijo" "CapFij[`obs']" "CapFij[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Producto Interno Bruto" "Yl[`obs']+CapIncImp[`obs']+CapFij[`obs']" "(Yl[`obs']+CapIncImp[`obs']+CapFij[`obs'])/PIB[`obs']*100", sep negrita

	** R.4. Returns ***
	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")
	escalar mxn RemSal = RemSal[`obs']
	escalar pctpib RemSalPIB = RemSal[`obs']/PIB[`obs']*100

	escalar mxn SSocial = (SSEmpleadores[`obs'] + SSImputada[`obs'])
	escalar pctpib SSocialPIB = (SSEmpleadores[`obs'] + SSImputada[`obs'])/PIB[`obs']*100

	escalar mxn MixL = MixL[`obs']
	escalar pctpib MixLPIB = MixL[`obs']/PIB[`obs']*100

	escalar mxn ImpNetProduccionL = ImpNetProduccionL[`obs']
	escalar pctpib ImpNetProduccionLPIB = ImpNetProduccionL[`obs']/PIB[`obs']*100

	escalar mxn Yl = Yl[`obs']
	escalar pctpib YlPIB = Yl[`obs']/PIB[`obs']*100

	escalar mxn CapIncImp = CapIncImp[`obs']
	escalar pctpib CapIncImpPIB = CapIncImp[`obs']/PIB[`obs']*100

	escalar mxn PIN = PIN[`obs']
	escalar pctpib PINPIB = PIN[`obs']/PIB[`obs']*100

	escalar mxn CapFij = CapFij[`obs']
	escalar pctpib CapFijPIB = CapFij[`obs']/PIB[`obs']*100

	escalar mxn DepMix = DepMix[`obs']
	escalar pctpib DepMixPIB = DepMix[`obs']/PIB[`obs']*100

	escalar mxn PIB = PIB[`obs']
	escalar pctpib PIPIB = PIB[`obs']/PIB[`obs']*100
	
	g geoPIB = (((PIB/deflator)/(L5.PIB/L5.deflator))^(1/5)-1)*100
	scalar crecpibpGEO = geoPIB[`obs']
	scalar crecpibfGEO = geoPIB[`=`obs'+5']

	escalar mxn SSEmpleadores = SSEmpleadores[`obs']
	escalar pctpib SSEmpleadoresPIB = SSEmpleadores[`obs']/PIB[`obs']*100
	
	escalar mxn SSImputada = SSImputada[`obs']
	escalar pctpib SSImputadaPIB = SSImputada[`obs']/PIB[`obs']*100


	* Cuenta de capital *
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "B.2 Cuenta de los ingresos de capital"
	noisily _log cuadro fila "(+) Sociedades e ISFLSH" "ExNOpSoc[`obs']" "ExNOpSoc[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Ingreso mixto, capital" "MixKN[`obs']" "MixKN[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Alquiler imputado" "ExNOpHog[`obs']" "ExNOpHog[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Gobierno" "ExNOpGob[`obs']" "ExNOpGob[`obs']"
	noisily _log cuadro fila "(=) Ingresos de capital, neto" "Capital[`obs']" "Capital[`obs']/PIB[`obs']*100", sep negrita
	noisily _log cuadro fila "(+) Impuestos a los productos" "ImpNet[`obs']" "ImpNet[`obs'] /PIB[`obs']*100", sep
	noisily _log cuadro fila "(+) Impuestos a la producción, capital" "ImpNetProduccionK[`obs']" "ImpNetProduccionK[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Ingresos de capital, neto más impuestos" "CapIncImp[`obs']" "CapIncImp[`obs']/PIB[`obs']*100", sep negrita

	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")
	* Returns *
	escalar mxn ExNOpSoc = ExNOpSoc[`obs']
	escalar pctpib ExNOpSocPIB = ExNOpSoc[`obs']/PIB[`obs']*100

	escalar mxn MixK = MixK[`obs']
	escalar pctpib MixKPIB = MixK[`obs']/PIB[`obs']*100
	
	escalar mxn MixKN = MixKN[`obs']
	escalar pctpib MixKNPIB = MixKN[`obs']/PIB[`obs']*100

	escalar mxn ExNOpHog = ExNOpHog[`obs']
	escalar pctpib ExNOpHogPIB = ExNOpHog[`obs']/PIB[`obs']*100

	escalar mxn ExNOpGob = ExNOpGob[`obs']
	escalar pctpib ExNOpGobPIB = ExNOpGob[`obs']/PIB[`obs']*100

	escalar mxn Capital = Capital[`obs']
	escalar pctpib CapitalPIB = Capital[`obs']/PIB[`obs']*100

	escalar mxn ImpNet = ImpNet[`obs']
	escalar pctpib ImpNetPIB = ImpNet[`obs']/PIB[`obs']*100

	escalar mxn ImpNetProduccionK = ImpNetProduccionK[`obs']
	escalar pctpib ImpNetProduccionKPIB = ImpNetProduccionK[`obs']/PIB[`obs']*100

	escalar mxn ImpNetProductos = ImpNetProductos[`obs']
	escalar pctpib ImpNetProductosPIB = ImpNetProductos[`obs']/PIB[`obs']*100

	** C.6. Resto del Mundo (ROW) **
	g double ROWRem = ROWRemR - ROWRemP
	format ROWRem %20.0fc
	label var ROWRem "Remuneración de asalariados"

	g double ROWTrans = ROWTransR - ROWTransP
	format ROWTrans %20.0fc
	label var ROWTrans "Transferencias corrientes"

	g double ROWProp = ROWPropR - ROWPropP
	format ROWProp %20.0fc
	label var ROWProp "Ingresos a la propiedad"

	** C.9. Ahorro Nacional **
	/* NOTA: AhorroN se calcula como residuo para garantizar consistencia aritmética
	   con el Ingreso nacional disponible = PIN + ROW. 
	   Con el SCN 2024 congelado coincide al peso con IngDisp del BIE (serie 724037, CONC-1 §6.7);
	   en vintages anteriores la discrepancia (~190 mil millones) se absorbía aquí. */
	g double IngDispCalc = PIN + ROWRem + ROWProp + ROWTrans + CapFij
	format IngDispCalc %20.0fc
	label var IngDispCalc "Ingreso nacional disponible bruto (calculado)"
	
	g double AhorroN = IngDispCalc - ConHog - ConGob - ComprasN
	format AhorroN %20.0fc
	label var AhorroN "Ahorro bruto (ajustado)"




	*************************
	*** 2. Resultados (R) ***
	*************************
	* 8.17 (CUAD-2 §6.4): celdas por sector del Sankey de la economia completa como escalares (escalar mxn <variable>) y cuadro propio, una vez por
	* anio y sesion ($SCN_TABLA_SECTORES); solo cambia el log. Los nombres son los del lector SCNSectores (ver ahi codigo, sector y fila). *
	capture confirm variable B8nS1
	if _rc == 0 {
		SCNSectores vars
		foreach v of local scn_sectores_vars {
			escalar mxn `v' = `v'[`obs']
		}
		escalar mxn D29D39GobR = ImpProdGobR[`obs'] + SubGobR[`obs'] - ImpNetosProdS1[`obs']
		escalar mxn VintageNNI = (IngDispCalc[`obs'] - CapFij[`obs']) - ROWTrans[`obs'] - B5nS1[`obs']
		if !regexm("$SCN_TABLA_SECTORES", "(^| )`anio'( |$)") {
			global SCN_TABLA_SECTORES "$SCN_TABLA_SECTORES `anio'"
			_tabla_anclas clear
			SCNSectores tabla `obs'
			_tabla_anclas add, codigo(B.6n) sector(S.1) rotulo("Ingreso nacional disponible neto") fuente("BIE 724037 − 724028") valor(IngDispCalc[`obs'] - CapFij[`obs']) variable(IngDisp) sep nota("hub del Sankey v4 (hub = inbd); vs B.6n S.1 CSI: vintage `: di %21.0fc (IngDispCalc[`obs'] - CapFij[`obs'] - B6nS1[`obs'])' = NNI `: di %21.0fc scalar(VintageNNI)' + transferencias del mundo `: di %21.0fc (B6nS1[`obs'] - B5nS1[`obs'] - ROWTrans[`obs'])'")
			_tabla_anclas gate, texto("Σ B.5n por sector = B.5n S.1 (CSI f.110)") a(B5nNoFin[`obs'] + B5nFin[`obs'] + B5nGob[`obs'] + B5nISFLSH[`obs'] + D1HogS14[`obs'] + MixNHogS14[`obs'] + ExNOpHogS14[`obs'] + RentaPropHogR[`obs'] - RentaPropHogU[`obs']) b(B5nS1[`obs']) tol(1e-6)
			_tabla_anclas gate, texto("Σ B.6n por sector = B.6n S.1 (CSI f.153)") a(B6nNoFin[`obs'] + B6nFin[`obs'] + B6nGob[`obs'] + B6nHog[`obs'] + B6nISFLSH[`obs']) b(B6nS1[`obs']) tol(1e-6)
			_tabla_anclas gate, texto("Σ B.8n por sector = B.8n S.1 (CSI f.171)") a(B8nNoFin[`obs'] + B8nFin[`obs'] + B8nGob[`obs'] + AhorroHogN[`obs'] + B8nISFLSH[`obs']) b(B8nS1[`obs']) tol(1e-6)
			_tabla_anclas gate, texto("Σ B.9 < 0 (S.11, S.13) = Σ B.9 > 0 (S.12, S.14, S.15) + Mundo (CSI f.265)") a(-B9NoFin[`obs'] - B9Gob[`obs']) b(B9Fin[`obs'] + B9Hog[`obs'] + B9ISFLSH[`obs'] + B9Row[`obs']) tol(1e-6)
			_tabla_anclas gate, texto("Usos: Σ B.6n = Σ P.3 + Σ B.8n (CSI)") a(B6nS1[`obs']) b(P3S1[`obs'] + B8nS1[`obs']) tol(1e-6)
			noisily _tabla_anclas print, titulo("Celdas CSI por sector del Sankey de la economía completa, año `anio'") sello("$SCN_CONGELADO_SELLO") razon("asset raw/SCN congelado, manifest scn_vintage; la CSI redondea a miles: gates a 1e-6") unidad("MXN `anio'") pib(PIB[`obs']) ref("CUAD-2 §6.4")
		}
	}

	** R.3. Graph **
	if "`nographs'" != "nographs" & "$nographs" == "" {
		*drop if RemSalSS == .
		
		tempvar Laboral Capital Depreciacion
		g `Laboral' = (Yl)/deflator/1000000000000
		label var `Laboral' "Ingresos laborales"
		g `Capital' = (CapIncImp + Yl)/deflator/1000000000000
		label var `Capital' "Ingresos de capital"
		g `Depreciacion' = (CapFij + CapIncImp + Yl)/deflator/1000000000000
		label var `Depreciacion' "Depreciaci{c o'}n"
		format `Depreciacion' %7.0fc

		if "$textbook" == "" {
			local graphtitle = "{bf:Distribuci{c o'}n} del ingreso"
			local graphfuente = "{bf:Fuente}: Elaborado por el CIEP, con información de INEGI/BIE."
		}
		else {
			local graphtitle = ""
			local graphfuente = ""
		}

		tabstat `Depreciacion', stat(max) save
		tempname DEPMAX
		matrix `DEPMAX' = r(StatTotal)

		twoway (bar `Depreciacion' anio if anio <= `aniomax', ///
				pstyle(p1) lwidth(none) barwidth(.75) ///
				mlabpos(12) mlabcolor(black) mlabsize(large)) ///
			(bar `Capital' anio if anio <= `aniomax', pstyle(p2) lwidth(none) barwidth(.75)) ///
			(bar `Laboral' anio if anio <= `aniomax', pstyle(p3) lwidth(none) barwidth(.75)) ///
			(bar `Depreciacion' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p1) lwidth(none) barwidth(.75) ///
				mlabpos(12) mlabcolor(black) mlabsize(large) fintensity(inten50)) ///
			(bar `Capital' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p2) lwidth(none) barwidth(.75) fintensity(inten50)) ///
			(bar `Laboral' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p3) lwidth(none) barwidth(.75) fintensity(inten50)) ///
			///(bar `Depreciacion' anio if anio > `aniomax' & anio > `anio_exo', ///
				///pstyle(p1) lwidth(none) barwidth(.75) fintensity(40)) ///
			///(bar `Capital' anio if anio > `aniomax' & anio > `anio_exo', ///
				///pstyle(p2) lwidth(none) barwidth(.75) fintensity(40)) ///
			///(bar `Laboral' anio if anio > `aniomax' & anio > `anio_exo', ///
				///pstyle(p3) lwidth(none) barwidth(.75) fintensity(40)) ///
			, title("`graphtitle'") ///
			caption("`graphfuente'") ///
			legend(cols(3) order(1 2 3) region(margin(zero))) ///
			xtitle("") ///
			text(0 `=`latest'+2.5' "{bf:$paqueteEconomico}", color("111 111 111") place(1) justification(left) bcolor(white) box size(medlarge)) ///
			text(0 `=anio[1]' "{bf:billones MXN `anio'}", color("111 111 111") place(1) justification(left) bcolor(white) box size(medlarge)) ///
			///text(`=`Depreciacion'[1]*.05' `=anio[_N]-7.5' "{bf:Proyecci{c o'}n CIEP}", place(ne) color(white)) ///
			xlabel(`=round(anio[1],5)'(5)`latest' `anio') ///
			ylabel(, format(%5.0fc)) ///
			ytitle("") ///
			yscale(range(0)) xscale(range(1993)) ///
			note("{bf:{c U'}ltimo dato reportado}: `latest'.") ///
			name(gdp_generacion, replace)

		capture mkdir "${SIMROOT}/users/"
		capture mkdir "${SIMROOT}/users/$id/"
		capture mkdir "${SIMROOT}/users/$id/graphs/"
		
		if "$export" != "" {
			graph export "$export/gdp_generacion.png", replace name(gdp_generacion)
		}
		else {
			graph export "${SIMROOT}/users/$id/graphs/gdp_generacion.png", replace name(gdp_generacion)
		}
	}

	** R.5 Display (de la producci{c o'}n al ingreso) ***
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "C. Distribución secundaria del ingreso"
	noisily _log cuadro fila "(+) Producto Interno Bruto" "PIB[`obs']" "PIB[`obs']/PIB[`obs']*100", negrita
	noisily _log cuadro fila "(-) Consumo de capital fijo" "CapFij[`obs']" "CapFij[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Producto Interno Neto" "PIN[`obs']" "PIN[`obs']/PIB[`obs']*100", sep negrita
	noisily _log cuadro fila "(+) Remuneración a asalariados, resto del mundo" "ROWRem[`obs']" "ROWRem[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Ingresos a la propiedad, resto del mundo" "ROWProp[`obs']" "ROWProp[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Transferencias corrientes, resto del mundo" "ROWTrans[`obs']" "ROWTrans[`obs']/PIB[`obs']*100"
	/* NOTA: Se muestra PIN + ROW como Ingreso nacional disponible para garantizar consistencia aritmética.
	   Con el SCN 2024 congelado la diferencia con IngDisp del BIE es 0 (serie 724037, CONC-1 §6.7);
	   en vintages anteriores era ~190 mil millones, discrepancia en datos del INEGI. */
	noisily _log cuadro fila "(=) Ingreso nacional disponible" "PIN[`obs']+ROWRem[`obs']+ROWProp[`obs']+ROWTrans[`obs']" "(PIN[`obs']+ROWRem[`obs']+ROWProp[`obs']+ROWTrans[`obs'])/PIB[`obs']*100", sep negrita
	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")

	* Returns *
	escalar mxn ROWRem = ROWRem[`obs']
	escalar pctpib ROWRemPIB = ROWRem[`obs']/PIB[`obs']*100

	escalar mxn ROWProp = ROWProp[`obs']
	escalar pctpib ROWPropPIB = ROWProp[`obs']/PIB[`obs']*100

	escalar mxn ROWTrans = ROWTrans[`obs']
	escalar pctpib ROWTransPIB = ROWTrans[`obs']/PIB[`obs']*100
	
	escalar mxn ROW = ROW[`obs']
	escalar pctpib ROWPIB = ROW[`obs']/PIB[`obs']*100

	escalar mxn IngDisp = (IngDispCalc[`obs']-CapFij[`obs'])
	escalar pctpib IngDispPIB = (IngDispCalc[`obs']-CapFij[`obs'])/PIB[`obs']*100

	* R.6 Consumo *
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "D. Utilización del ingreso disponible"
	noisily _log cuadro fila "(+) Consumo de hogares e ISFLSH" "ConHog[`obs']" "ConHog[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Consumo de gobierno" "ConGob[`obs']" "ConGob[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Compras netas" "ComprasN[`obs']" "ComprasN[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Ahorro bruto" "AhorroN[`obs']" "AhorroN[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(-) Consumo de capital fijo" "CapFij[`obs']" "CapFij[`obs']/PIB[`obs']*100", sep
	noisily _log cuadro fila "(=) Ingreso nacional disponible" "IngDispCalc[`obs']-CapFij[`obs']" "(IngDispCalc[`obs']-CapFij[`obs'])/PIB[`obs']*100", sep negrita

	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")
	* Returns *
	escalar mxn ConHog = ConHog[`obs']
	escalar pctpib ConHogPIB = ConHog[`obs']/PIB[`obs']*100

	escalar mxn ConGob = ConGob[`obs']
	escalar pctpib ConGobPIB = ConGob[`obs']/PIB[`obs']*100

	escalar mxn ComprasN = ComprasN[`obs']
	escalar pctpib ComprasNPIB = ComprasN[`obs']/PIB[`obs']*100

	escalar mxn AhorroN = (AhorroN[`obs']-CapFij[`obs'])
	escalar pctpib AhorroNPIB = (AhorroN[`obs']-CapFij[`obs'])/PIB[`obs']*100
	escalar mxnpc AhorroNPC = (AhorroN[`obs']-CapFij[`obs'])/poblacion[`obs']

	** R.2b. Sector hogares S.14 (NTA-1): anclas de NTA.do **
	* AhorroHog = B.8n (cuenta II.4.1, CSI_115 fila 171), AhorroHogB = B.8b (fila 170),
	* TransfEspecie = P.4 - P.3 (filas 176 y 166) = D.63 transferencias sociales en especie.
	* Para años sin observación la serie viene proyectada como las demás (1.2 Forecast).
	capture confirm variable AhorroHogN
	if _rc == 0 {
		escalar mxn AhorroHog = AhorroHogN[`obs']
		escalar pctpib AhorroHogPIB = AhorroHogN[`obs']/PIB[`obs']*100
		escalar mxn AhorroHogB = AhorroHogB[`obs']
		escalar pctpib AhorroHogBPIB = AhorroHogB[`obs']/PIB[`obs']*100
		escalar mxn ConHogS14 = ConHogS14[`obs']
		escalar mxn TransfEspecie = ConEfecHogS14[`obs'] - ConHogS14[`obs']
		escalar pctpib TransfEspeciePIB = (ConEfecHogS14[`obs'] - ConHogS14[`obs'])/PIB[`obs']*100
	}
	* NTA-1b: CuotasHogS14 = D.61 − D.614 (CSI_115 filas 117 y 127, U/A): contribuciones sociales que los hogares
	* pagan a los sistemas (D.611 efectivas de empleadores + D.612 imputadas + D.613 de los hogares − D.615 cargos
	* por servicio); se excluye D.614 (complementarias = D.442 renta sobre derechos de pensión, que no está en Yk).
	capture confirm variable CuotasHogS14
	if _rc == 0 {
		escalar mxn CuotasHogS14 = CuotasHogS14[`obs']
		escalar pctpib CuotasHogS14PIB = CuotasHogS14[`obs']/PIB[`obs']*100
		escalar mxn ContribSocHog = ContribSocHog[`obs']
	}
	* NTA-1b: ImpNetosProd = D.21 − D.31 de la economía total (CSI_103 cuenta I, filas 25 y 26, R/P): el componente
	* que lleva el ingreso nacional de costo de factores a precios de mercado; el BIE (ImpNet, serie 723656) trae
	* el mismo concepto en otro vintage, se conservan los dos.
	capture confirm variable ImpNetosProdS1
	if _rc == 0 {
		escalar mxn ImpNetosProd = ImpNetosProdS1[`obs']
		escalar pctpib ImpNetosProdPIB = ImpNetosProdS1[`obs']/PIB[`obs']*100
	}
	* NTA-1b: AjustePension = D.8 del sector hogares (CSI_115 cuenta II.4.1, fila 169, R/P): lo que el SCN suma al
	* ahorro de los hogares por la variación de sus derechos de pensión; no tiene contraparte micro.
	capture confirm variable AjustePensHog
	if _rc == 0 {
		escalar mxn AjustePension = AjustePensHog[`obs']
		escalar pctpib AjustePensionPIB = AjustePensHog[`obs']/PIB[`obs']*100
	}
	* NTA-1b: transferencias públicas en efectivo que reciben los hogares en S.14: D.62 prestaciones sociales en dinero
	* (CSI_115 fila 131, R/P) + D.759 otras transferencias corrientes diversas (fila 151, R/P) → TauPubS14.
	capture confirm variable PrestSocHog
	if _rc == 0 {
		escalar mxn PrestSocHog = PrestSocHog[`obs']
		escalar mxn OtrasTransfHog = OtrasTransfHog[`obs']
		escalar mxn TauPubS14 = PrestSocHog[`obs'] + OtrasTransfHog[`obs']
		escalar pctpib TauPubS14PIB = (PrestSocHog[`obs'] + OtrasTransfHog[`obs'])/PIB[`obs']*100
	}
	* NTA-1c: YAHogS14 = B.2n + 1/3 B.3n + (D.4 recibida − D.4 pagada) del sector hogares (CSI_115 filas 69, 70 y 95):
	* el ingreso de activos NTA de los hogares; ancla del total de YA en NTA.do (nta_YA = S14).
	capture confirm variable YAHogS14
	if _rc == 0 {
		escalar mxn YAHogS14 = YAHogS14[`obs']
		escalar pctpib YAHogS14PIB = YAHogS14[`obs']/PIB[`obs']*100
		escalar mxn ExNOpHogS14 = ExNOpHogS14[`obs']
		escalar mxn MixNHogS14 = MixNHogS14[`obs']
		escalar mxn RentaPropHogNeta = RentaPropHogR[`obs'] - RentaPropHogU[`obs']
	}
	* v8.15b (CUAD-0 firma; sesion v8.15b E1/E3): celdas de la Tabla 1 firmada (D.1, D.442, D.752 de S.14) y filas de sector de la identidad
	* PIB = YL + YA + D.442 + B.5n S.11 + S.12 + B.5n S.13 + B.5n S.15 + CCF + RowPrimNeto + vintage BIE−CSI (Households.do §9.1, Sankey.do) *
	* 8.16a: tabla vertical de las celdas CSI del sector hogares que SCN deja como escalares para los modulos (_tabla_anclas.ado;
	* catalogo 05_scripts/scn-cuentas.csv). Una vez por anio y sesion ($SCN_TABLA_ANCLAS); solo cambia el log. *
	capture confirm variable B5nS1
	if _rc == 0 & !regexm("$SCN_TABLA_ANCLAS", "(^| )`anio'( |$)") {
		global SCN_TABLA_ANCLAS "$SCN_TABLA_ANCLAS `anio'"
		_tabla_anclas clear
		_tabla_anclas add, codigo(D.1) sector(S.14) fuente("CSI_115 · f.71 R/P") valor(D1HogS14[`obs']) variable(D1HogS14) nota("ancla de ing_subor (Households)")
		_tabla_anclas add, codigo(B.3n) sector(S.14) fuente("CSI_115 · f.70 R/P") valor(MixNHogS14[`obs']) variable(MixNHogS14) nota("ancla de ing_mixto")
		_tabla_anclas add, codigo(B.2n) sector(S.14) fuente("CSI_115 · f.69 R/P") valor(ExNOpHogS14[`obs']) variable(ExNOpHogS14) nota("ancla de ing_estim_alqu")
		_tabla_anclas add, codigo(D.4) sector(S.14) fuente("CSI_115 · f.95 R/P − U/A") valor(RentaPropHogR[`obs'] - RentaPropHogU[`obs']) variable(RentaPropHogNeta) nota("ancla de ing_capital (− D.442)")
		_tabla_anclas add, codigo(D.442) sector(S.14) fuente("CSI_115 · f.103 R/P") valor(D442Hog[`obs']) variable(D442Hog)
		capture confirm variable D422Hog
		if _rc == 0 _tabla_anclas add, codigo(D.422) sector(S.14) fuente("CSI_115 · f.99 R/P") valor(D422Hog[`obs']) variable(D422Hog) nota("retiros de cuasisociedades: suma a la celda de ing_mixto con ing_mixto_ancla = b3n_d422 y sale de la de ing_capital (CUAD-3 §4.0)")
		_tabla_anclas add, codigo(D.61) sector(S.14) fuente("CSI_115 · f.117 − f.127 U/A") valor(CuotasHogS14[`obs']) variable(CuotasHogS14) nota("D.61 − D.614: ancla de las cuotas en NTA (nta_cuotas = S14)")
		_tabla_anclas add, codigo(D.21) sector(S.1) fuente("CSI_103 · f.25 − f.26 R/P") valor(ImpNetosProdS1[`obs']) variable(ImpNetosProd) nota("D.21 − D.31: impuestos netos a los productos (NTA ImpProd)")
		_tabla_anclas add, codigo(D.8) sector(S.14) fuente("CSI_115 · f.169 R/P") valor(AjustePensHog[`obs']) variable(AjustePension)
		_tabla_anclas add, codigo(D.62) sector(S.14) fuente("CSI_115 · f.131 R/P") valor(PrestSocHog[`obs']) variable(PrestSocHog) nota("+ D.759 f.151 = TauPubS14")
		_tabla_anclas add, codigo(D.752) sector(S.14) fuente("CSI_115 · f.150 R/P") valor(RemesasHogS14[`obs']) variable(RemesasHogS14) nota("remesas recibidas (informativo; ing_remesas ancla a ROWTrans BIE)")
		_tabla_anclas add, codigo(P.3) sector(S.14) fuente("CSI_115 · f.166 U/A") valor(ConHogS14[`obs']) variable(ConHogS14) nota("P.3 del sector hogares; el consumo del motor ancla a BIE 724600 (hogares + ISFLSH)")
		_tabla_anclas add, codigo(D.63) sector(S.14) fuente("CSI_115 · f.176 − f.166 U/A") valor(ConEfecHogS14[`obs'] - ConHogS14[`obs']) variable(TransfEspecie)
		_tabla_anclas add, codigo(B.8n) sector(S.14) fuente("CSI_115 · f.171 U/A") valor(AhorroHogN[`obs']) variable(AhorroHog)
		_tabla_anclas add, codigo(B.5n) sector(S.1) fuente("CSI_103 · f.110 U/A") valor(B5nS1[`obs']) variable(B5nS1) nota("ingreso nacional neto; filas de sector de la identidad PIB (Households §9.1)")
		_tabla_anclas add, codigo(B.1b) sector(S.1) fuente("CSI_103 · f.27 U/A") valor(PIBCSI[`obs']) variable(PIBCSI) nota("vs PIB BIE 724025 = `: di %21.0fc PIB[`obs']' (fila vintage)")
		capture confirm variable CuotasISFLSHR
		if _rc == 0 {
			_tabla_anclas add, codigo(D.51) sector(S.14) fuente("CSI_115 · f.115 U/A") valor(D51HogS14[`obs']) variable(D51HogS14) nota("ancla de ISR asalariados + PF en NTA (isr_personas_ancla = d51_s14); D.5 = D.51 + D.59")
			_tabla_anclas add, codigo(D.51) sector("S.11+S.12") fuente("CSI_106/109 · f.115 U/A") valor(D51NoFin[`obs'] + D51Fin[`obs']) variable("D51NoFin + D51Fin") nota("ancla de ISR PM en NTA (isr_personas_ancla = d51_s14)")
			_tabla_anclas add, codigo(P.3) sector(S.15) fuente("CSI_118 · f.166 U/A") valor(ConISFLSH[`obs']) variable(ConISFLSH) nota("fila de sector del consumo: ConHog BIE − P.3 S.14 − P.3 S.15 − compras netas = vintage (consumo_ancla = p3_s14)")
			_tabla_anclas add, codigo(D.61) sector(S.13) fuente("CSI_112 · f.117 R/P") valor(CuotasGobR[`obs']) variable(CuotasGobR) nota("D.61 recibido por sector (cuotas_por_sector = on): S.13 + S.12 + S.11 + S.15 = D.61 pagado por S.14")
			_tabla_anclas add, codigo(D.61) sector(S.12) fuente("CSI_109 · f.117 R/P") valor(CuotasFinR[`obs']) variable(CuotasFinR) nota("incluye D.614 (circuito D.442/D.614, cuotas_d614 = neto lo descuenta)")
			_tabla_anclas add, codigo(D.61) sector(S.11) fuente("CSI_106 · f.117 R/P") valor(CuotasNoFinR[`obs']) variable(CuotasNoFinR)
			_tabla_anclas add, codigo(D.61) sector(S.15) fuente("CSI_118 · f.117 R/P") valor(CuotasISFLSHR[`obs']) variable(CuotasISFLSHR)
		}
		capture confirm variable B2nFin
		if _rc == 0 _tabla_anclas add, codigo(B.2n) sector("S.11+S.12") fuente("CSI_106/109 · f.63 U/A") valor(B2nNoFin[`obs'] + B2nFin[`obs']) variable("B2nNoFin + B2nFin") nota("denominador de ISRPMTE con isrpm_incidencia = propiedad (firma, decisión 7 corregida: B.2n, no B.5n)")
		noisily _tabla_anclas print, titulo("Celdas CSI del sector hogares que SCN expone a los módulos, año `anio'") sello("$SCN_CONGELADO_SELLO") razon("asset raw/SCN congelado, manifest scn_vintage") unidad("MXN `anio'") ref("CUAD-0 §4 bis")
	}
	capture confirm variable B5nS1
	if _rc == 0 {
		escalar mxn D1HogS14 = D1HogS14[`obs']
		escalar mxn D442Hog = D442Hog[`obs']
		capture confirm variable D422Hog
		if _rc == 0 escalar mxn D422Hog = D422Hog[`obs']
		escalar mxn RemesasHogS14 = RemesasHogS14[`obs']
		escalar mxn ImpIngHog = ImpIngHog[`obs']
		escalar mxn OtrasTransfHogR = OtrasTransfHogR[`obs']
		escalar mxn OtrasTransfHogU = OtrasTransfHogU[`obs']
		escalar mxn B5nNoFin = B5nNoFin[`obs']
		escalar mxn B5nFin = B5nFin[`obs']
		escalar mxn B5nGob = B5nGob[`obs']
		escalar mxn B5nISFLSH = B5nISFLSH[`obs']
		escalar mxn ImpNetGobR = ImpProdGobR[`obs'] + SubGobR[`obs']
		escalar mxn RentaPropGobNeta = RentaPropGobR[`obs'] - RentaPropGobU[`obs']
		escalar mxn RentaPropGobR = RentaPropGobR[`obs']
		escalar mxn RentaPropGobU = RentaPropGobU[`obs']
		escalar mxn RemRowU = RemRowU[`obs']
		escalar mxn RowPrimNeto = RowPrimNeto[`obs']
		escalar mxn PIBCSI = PIBCSI[`obs']
		escalar mxn CapFijCSI = CapFijCSI[`obs']
		escalar mxn B5nS1 = B5nS1[`obs']
	}
	* 8.16b: celdas de Cuadratura II (CUAD-1 firma): D.51 por sector pagador, P.3 de las ISFLSH y D.61 por sector receptor *
	capture confirm variable B2nFin
	if _rc == 0 {
		escalar mxn B2nNoFin = B2nNoFin[`obs']
		escalar mxn B2nFin = B2nFin[`obs']
	}
	capture confirm variable CuotasISFLSHR
	if _rc == 0 {
		escalar mxn D51HogS14 = D51HogS14[`obs']
		escalar mxn D51NoFin = D51NoFin[`obs']
		escalar mxn D51Fin = D51Fin[`obs']
		escalar mxn ConISFLSH = ConISFLSH[`obs']
		escalar mxn CuotasGobR = CuotasGobR[`obs']
		escalar mxn CuotasFinR = CuotasFinR[`obs']
		escalar mxn CuotasNoFinR = CuotasNoFinR[`obs']
		escalar mxn CuotasISFLSHR = CuotasISFLSHR[`obs']
	}

	** R.3. Graph **
	if "`nographs'" != "nographs" & "$nographs" == "" {
		tempvar ConHog ConGob ComprasN AhorroN
		g `ComprasN' = (ComprasN)/deflator/1000000000000
		label var `ComprasN' "Compras netas"
		g `ConHog' = (ConHog + ComprasN)/deflator/1000000000000
		label var `ConHog' "Consumo de hogares"
		g `ConGob' = (ConGob + ConHog + ComprasN)/deflator/1000000000000
		label var `ConGob' "Consumo de gobierno"
		g `AhorroN' = (AhorroN + ConGob + ConHog + ComprasN)/deflator/1000000000000
		label var `AhorroN' "Ahorro neto"
		format `AhorroN' %7.0fc

		if "$textbook" == "" {
			local graphtitle = "{bf:Utilizaci{c o'}n} del ingreso disponible"
			local graphfuente = "{bf:Fuente}: Elaborado por el CIEP, con información de INEGI/BIE."
		}
		else {
			local graphtitle = ""
			local graphfuente = ""
		}
		
		twoway (bar `AhorroN' anio if anio <= `aniomax', pstyle(p1) lwidth(none) barwidth(.75)) ///
			(bar `ConGob' anio if anio <= `aniomax', pstyle(p2) lwidth(none) barwidth(.75)) ///
			(bar `ConHog' anio if anio <= `aniomax', pstyle(p3) lwidth(none) barwidth(.75)) ///
			(bar `ComprasN' anio if anio <= `aniomax', pstyle(p4) lwidth(none) barwidth(.75)) ///
			(bar `AhorroN' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p1) lwidth(none) barwidth(.75) fintensity(inten50)) ///
			(bar `ConGob' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p2) lwidth(none) barwidth(.75) fintensity(inten50)) ///
			(bar `ConHog' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p3) lwidth(none) barwidth(.75) fintensity(inten50)) ///
			(bar `ComprasN' anio if anio <= `anio_exo' & anio > `aniomax', ///
				pstyle(p4) lwidth(none) barwidth(.75) fintensity(inten50)) ///
			///(bar `AhorroN' anio if anio > `aniomax' & anio > `anio_exo', pstyle(p1) lwidth(none)) ///
			///(bar `ConGob' anio if anio > `aniomax' & anio > `anio_exo', pstyle(p2) lwidth(none)) ///
			///(bar `ConHog' anio if anio > `aniomax' & anio > `anio_exo', pstyle(p3) lwidth(none)) ///
			///(bar `ComprasN' anio if anio > `aniomax' & anio > `anio_exo', pstyle(p4) lwidth(none)) ///
			, title("`graphtitle'") ///
			caption("`graphfuente'") ///
			legend(cols(4) order(1 2 3 4) region(margin(zero))) ///
			xtitle("") ///
			text(0 `=`latest'+2.5' "{bf:$paqueteEconomico}", color("111 111 111") place(1) justification(left) bcolor(white) box size(medlarge)) ///
			text(0 `=anio[1]' "{bf:billones MXN `anio'}", color("111 111 111") place(1) justification(left) bcolor(white) box size(medlarge)) ///
			///text(`=`AhorroN'[1]*0' `=anio[_N]-7.5' "{bf:Proyecci{c o'}n CIEP}", place(ne) color(white)) ///
			xlabel(`=round(anio[1],5)'(5)`latest' `anio') ///
			ylabel(, format(%5.0fc)) ///
			ytitle("") ///
			yscale(range(0)) xscale(range(1993)) ///
			note("{bf:{c U'}ltimo dato reportado}: `latest'.") ///
			name(gdp_utilizacion, replace)

		graph export "${SIMROOT}/users/$id/graphs/gdp_utilizacion.png", replace name(gdp_utilizacion)
	}



	* Cuenta de consumo *
	* --- TABLA DE CONSUMO Y PORCENTAJE SOBRE EL PIB ---
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "E. Consumo de hogares e ISFLSH por finalidad"
	* ------------------- CATEGORÍA: ALIMENTOS Y BEBIDAS -------------------
	* Composite: Alimentos y bebidas
	noisily _log cuadro fila "(+) Alimentos y bebidas" "AlimBebT[`obs']" "AlimBebT[`obs']/PIB[`obs']*100"
	* Alimentos
	noisily _log cuadro fila "  Alimentos" "Alim[`obs']" "Alim[`obs']/PIB[`obs']*100"
	* Bebidas no alcohólicas
	noisily _log cuadro fila "  Bebidas no alcohólicas" "BebN[`obs']" "BebN[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: BEBIDAS ALCOHÓLICAS Y TABACO -------------------
	* Composite: Bebidas alcohólicas y tabaco
	noisily _log cuadro fila "(+) Bebidas alcohólicas y tabaco" "BebTabT[`obs']" "BebTabT[`obs']/PIB[`obs']*100"
	* Bebidas alcohólicas
	noisily _log cuadro fila "  Bebidas alcohólicas" "BebA[`obs']" "BebA[`obs']/PIB[`obs']*100"
	* Tabaco
	noisily _log cuadro fila "  Tabaco" "Taba[`obs']" "Taba[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: PRENDAS DE VESTIR Y CALZADO -------------------
	* Composite: Prendas de vestir y calzado
	noisily _log cuadro fila "(+) Prendas de vestir y calzado" "VestCalT[`obs']" "VestCalT[`obs']/PIB[`obs']*100"
	* Prendas de vestir
	noisily _log cuadro fila "  Prendas de vestir" "Vest[`obs']" "Vest[`obs']/PIB[`obs']*100"
	* Calzado
	noisily _log cuadro fila "  Calzado" "Calz[`obs']" "Calz[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: ALQUILER EFECTIVO Y CONSERVACIÓN DE LA VIVIENDA -------------------
	* Se deja una sola variable: AlojT = Alojamiento + Nc
	noisily _log cuadro fila "(+) Alquiler efectivo y conservación" "AlojT[`obs']" "AlojT[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: AGUA Y ELECTRICIDAD -------------------
	* Alquier efectivo
	noisily _log cuadro fila "  Alquiler efectivo" "Alqu[`obs']+CRep[`obs']" "(Alqu[`obs']+CRep[`obs'])/PIB[`obs']*100"
	* Agua
	noisily _log cuadro fila "  Agua" "Agua[`obs']" "Agua[`obs']/PIB[`obs']*100"
	* Electricidad, gas y otros combustibles
	noisily _log cuadro fila "  Electricidad, gas, otros combustibles" "Elec[`obs']" "Elec[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: ARTÍCULOS PARA EL HOGAR -------------------
	noisily _log cuadro fila "(+) Artículos para el hogar" "HogaT[`obs']" "HogaT[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: SALUD -------------------
	* Se utiliza el valor calculado de Xc como Salud (SaluT)
	noisily _log cuadro fila "(+) Salud" "SaluT[`obs']" "SaluT[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: TRANSPORTE -------------------
	* Adquisición de vehículos
	* Composite: Transporte (suma de Vehi, FTra y STra)
	noisily _log cuadro fila "(+) Transporte" "TraT[`obs']" "TraT[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "  Adquisición de vehículos" "Vehi[`obs']" "Vehi[`obs']/PIB[`obs']*100"
	* Funcionamiento de transporte
	noisily _log cuadro fila "  Funcionamiento de transporte" "FTra[`obs']" "FTra[`obs']/PIB[`obs']*100"
	* Servicios de transporte
	noisily _log cuadro fila "  Servicios de transporte" "STra[`obs']" "STra[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: COMUNICACIONES -------------------
	noisily _log cuadro fila "(+) Comunicaciones" "ComuT[`obs']" "ComuT[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: RECREACIÓN Y CULTURA -------------------
	noisily _log cuadro fila "(+) Recreación y cultura" "RecrT[`obs']" "RecrT[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: EDUCACIÓN -------------------
	noisily _log cuadro fila "(+) Educación" "EducT[`obs']" "EducT[`obs']/PIB[`obs']*100"
	* ------------------- CATEGORÍA: RESTAURANTES Y BIENES DIVERSOS -------------------
	* Restaurantes y hoteles
	noisily _log cuadro fila "(+) Restaurantes y hoteles" "RestT[`obs']" "RestT[`obs']/PIB[`obs']*100"
	* Bienes y servicios diversos
	noisily _log cuadro fila "(+) Bienes y servicios diversos" "DiveT[`obs']" "DiveT[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Consumo de los hogares" "ConHog[`obs']" "ConHog[`obs']/PIB[`obs']*100", sep
	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")


	* Returns *
	* Variables ya calculadas (usando los indicadores originales)
	escalar mxn Alim = Alim[`obs']
	escalar pctpib AlimPIB = Alim[`obs']/PIB[`obs']*100

	escalar mxn BebN = BebN[`obs']
	escalar pctpib BebNPIB = BebN[`obs']/PIB[`obs']*100

	escalar mxn BebA = BebA[`obs']
	escalar pctpib BebAPIB = BebA[`obs']/PIB[`obs']*100

	escalar mxn Taba = Taba[`obs']
	escalar pctpib TabaPIB = Taba[`obs']/PIB[`obs']*100

	escalar mxn Vest = Vest[`obs']
	escalar pctpib VestPIB = Vest[`obs']/PIB[`obs']*100

	escalar mxn Calz = Calz[`obs']
	escalar pctpib CalzPIB = Calz[`obs']/PIB[`obs']*100

	* Renombrado: Alquiler (se guarda en Alqu)
	escalar mxn Alqu = (Alqu[`obs']+CRep[`obs'])
	escalar pctpib AlquPIB = (Alqu[`obs']+CRep[`obs'])/PIB[`obs']*100

	escalar mxn Agua = Agua[`obs']
	escalar pctpib AguaPIB = Agua[`obs']/PIB[`obs']*100

	escalar mxn Elec = Elec[`obs']
	escalar pctpib ElecPIB = Elec[`obs']/PIB[`obs']*100

	* Renombrado: Artículos para el hogar -> HogaT
	escalar mxn HogaT = HogaT[`obs']
	escalar pctpib HogaTPIB = HogaT[`obs']/PIB[`obs']*100

	* Salud (se asocia a SaluT)
	escalar mxn SaluT = SaluT[`obs']
	escalar pctpib SaluTPIB = SaluT[`obs']/PIB[`obs']*100

	escalar mxn Vehi = Vehi[`obs']
	escalar pctpib VehiPIB = Vehi[`obs']/PIB[`obs']*100

	escalar mxn FTra = FTra[`obs']
	escalar pctpib FTraPIB = FTra[`obs']/PIB[`obs']*100

	escalar mxn STra = STra[`obs']
	escalar pctpib STraPIB = STra[`obs']/PIB[`obs']*100

	* Comunicaciones renombrado -> ComuT
	escalar mxn ComuT = ComuT[`obs']
	escalar pctpib ComuTPIB = ComuT[`obs']/PIB[`obs']*100

	escalar mxn RecrT = RecrT[`obs']
	escalar pctpib RecrTPIB = RecrT[`obs']/PIB[`obs']*100

	escalar mxn EducT = EducT[`obs']
	escalar pctpib EducTPIB = EducT[`obs']/PIB[`obs']*100

	escalar mxn RestT = RestT[`obs']
	escalar pctpib RestTPIB = RestT[`obs']/PIB[`obs']*100

	escalar mxn DiveT = DiveT[`obs']
	escalar pctpib DiveTPIB = DiveT[`obs']/PIB[`obs']*100

	* --- SCALARS COMPUESTOS ---
	escalar mxn AlimBebT = (Alim[`obs'] + BebN[`obs'])
	escalar pctpib AlimBebTPIB = (Alim[`obs'] + BebN[`obs'])/PIB[`obs']*100

	escalar pctpib Recre7132PIB = Recre7132[`obs']/PIB[`obs']*100
	
	escalar mxn BebTabT = (BebA[`obs'] + Taba[`obs'])
	escalar pctpib BebTabTPIB = (BebA[`obs'] + Taba[`obs'])/PIB[`obs']*100

	escalar mxn VestCalT = (Vest[`obs'] + Calz[`obs'])
	escalar pctpib VestCalTPIB = (Vest[`obs'] + Calz[`obs'])/PIB[`obs']*100

	escalar mxn TraT = (Vehi[`obs'] + FTra[`obs'] + STra[`obs'])
	escalar pctpib TraTPIB = (Vehi[`obs'] + FTra[`obs'] + STra[`obs'])/PIB[`obs']*100
	
	escalar mxn Prof541T = Prof541_T[`obs']
	escalar mxn Salud6211 = Salud6211[`obs']
	escalar mxn Salud6212 = Salud6212[`obs']
	escalar mxn Salud6213 = Salud6213[`obs']
	escalar mxn Salud6216 = Salud6216[`obs']

	escalar mxn ConsPriv54 = ConsPriv_54[`obs']
	escalar mxn ConsPriv62 = ConsPriv_62[`obs']
	escalar pctpib ConsPriv21PIB = ConsPriv_21[`obs']/PIB[`obs']*100
	escalar pctpib Min211TPIB = Min211_T[`obs']/PIB[`obs']*100

	escalar mxn Inmob5311 = Inmob5311[`obs']
	escalar mxn Inmob5312 = Inmob5312[`obs']
	escalar mxn ExBOpHog = ExBOpHog[`obs']
	
	escalar mxn AlojT = AlojT[`obs']
	escalar pctpib AlojTPIB = AlojT[`obs']/PIB[`obs']*100

	* Display table header
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "F. Consumo de gobierno por actividad"

	* Display de sectores con texto abreviado
	noisily _log cuadro fila "(+) 11 Agricultura, cría, aprovechamiento forestal, pesca y caza" "GovAgr[`obs']" "GovAgr[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 21 Minería" "GovMin[`obs']" "GovMin[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) Electricidad, gas, otros combustibles" "GovEner[`obs']" "GovEner[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 23 Construcción" "GovConstr[`obs']" "GovConstr[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 31-33 Manufacturas" "GovManuf[`obs']" "GovManuf[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 43 Comercio mayor" "GovMayor[`obs']" "GovMayor[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 46 Comercio menor" "GovMenor[`obs']" "GovMenor[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 48-49 Transportes, correos y almacenamiento" "GovTrans[`obs']" "GovTrans[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 51 Información en medios masivos" "GovInfo[`obs']" "GovInfo[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 52 Servicios financieros y de seguros" "GovFin[`obs']" "GovFin[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 53 Servicios inmobiliarios y de alquiler" "GovInmob[`obs']" "GovInmob[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 54 Servicios profesionales, científicos y técnicos" "GovProf[`obs']" "GovProf[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 55 Corporativos" "GovCorp[`obs']" "GovCorp[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 56 Apoyo y residuos" "GovApoyo[`obs']" "GovApoyo[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 61 Educativos" "GovEdu[`obs']" "GovEdu[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 62 Salud y asistencia" "GovSalud[`obs']" "GovSalud[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 71 Servicios de esparcimiento, culturales y deportivos" "GovRecrea[`obs']" "GovRecrea[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 72 Alojamiento temporal y preparación de alimentos" "GovAloj[`obs']" "GovAloj[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 81 Otros servicios" "GovOtros[`obs']" "GovOtros[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) 93 Actividades legislativas, gubernamentales y de justicia" "GovLegis[`obs']" "GovLegis[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(+) P.721 Compras directas en el exterior" "GovCompExt[`obs']" "GovCompExt[`obs']/PIB[`obs']*100"

	noisily _log cuadro fila "(=) Consumo de gobierno" "ConGob[`obs']" "ConGob[`obs']/PIB[`obs']*100", sep negrita

	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")
	* Returns (scalar calculations)
	escalar mxn AgriGob = GovAgr[`obs']
	escalar pctpib AgriGobPIB = GovAgr[`obs']/PIB[`obs']*100

	escalar mxn MineGob = GovMin[`obs']
	escalar pctpib MineGobPIB = GovMin[`obs']/PIB[`obs']*100

	escalar mxn ElecGob = GovEner[`obs']
	escalar pctpib ElecGobPIB = GovEner[`obs']/PIB[`obs']*100

	escalar mxn ConsGob = GovConstr[`obs']
	escalar pctpib ConsGobPIB = GovConstr[`obs']/PIB[`obs']*100

	escalar mxn ManuGob = GovManuf[`obs']
	escalar pctpib ManuGobPIB = GovManuf[`obs']/PIB[`obs']*100

	escalar mxn ComMGob = GovMayor[`obs']
	escalar pctpib ComMGobPIB = GovMayor[`obs']/PIB[`obs']*100

	escalar mxn CommGob = GovMenor[`obs']
	escalar pctpib CommGobPIB = GovMenor[`obs']/PIB[`obs']*100

	escalar mxn TranGob = GovTrans[`obs']
	escalar pctpib TranGobPIB = GovTrans[`obs']/PIB[`obs']*100

	escalar mxn MediGob = GovInfo[`obs']
	escalar pctpib MediGobPIB = GovInfo[`obs']/PIB[`obs']*100

	escalar mxn SerFGob = GovFin[`obs']
	escalar pctpib SerFGobPIB = GovFin[`obs']/PIB[`obs']*100

	escalar mxn SerIGob = GovInmob[`obs']
	escalar pctpib SerIGobPIB = GovInmob[`obs']/PIB[`obs']*100

	escalar mxn SerPGob = GovProf[`obs']
	escalar pctpib SerPGobPIB = GovProf[`obs']/PIB[`obs']*100

	escalar mxn DireGob = GovCorp[`obs']
	escalar pctpib DireGobPIB = GovCorp[`obs']/PIB[`obs']*100

	escalar mxn SerNGob = GovApoyo[`obs']
	escalar pctpib SerNGobPIB = GovApoyo[`obs']/PIB[`obs']*100

	escalar mxn SerEGob = GovEdu[`obs']
	escalar pctpib SerEGobPIB = GovEdu[`obs']/PIB[`obs']*100

	escalar mxn SaluGob = GovSalud[`obs']
	escalar pctpib SaluGobPIB = GovSalud[`obs']/PIB[`obs']*100

	escalar mxn CultGob = GovRecrea[`obs']
	escalar pctpib CultGobPIB = GovRecrea[`obs']/PIB[`obs']*100

	escalar mxn AlojGob = GovAloj[`obs']
	escalar pctpib AlojGobPIB = GovAloj[`obs']/PIB[`obs']*100

	escalar mxn OtroGob = GovOtros[`obs']
	escalar pctpib OtroGobPIB = GovOtros[`obs']/PIB[`obs']*100

	escalar mxn GobiGob = GovLegis[`obs']
	escalar pctpib GobiGobPIB = GovLegis[`obs']/PIB[`obs']*100

	escalar mxn CompGob = GovCompExt[`obs']
	escalar pctpib CompGobPIB = GovCompExt[`obs']/PIB[`obs']*100

	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Cuenta") flex
	noisily _log cuadro col, titulo("MXN") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	local cuadro_titulo "G. Cuenta de actividad económica: valor agregado bruto por sector"
	noisily _log cuadro fila "(+) Agricultura, cría, aprovechamiento forestal, pesca y caza" "Agr_T[`obs']" "Agr_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Minería" "Min_T[`obs']" "Min_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Generación, transmisión y distribución de energía eléctrica" "Ener_T[`obs']" "Ener_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Construcción" "Const_T[`obs']" "Const_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Industrias manufactureras" "Manu_T[`obs']" "Manu_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Comercio al por mayor" "ComMayor_T[`obs']" "ComMayor_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Comercio al por menor" "ComMenor_T[`obs']" "ComMenor_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Transportes, correos y almacenamiento" "Trans_T[`obs']" "Trans_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Información en medios masivos" "Medios_T[`obs']" "Medios_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios financieros y de seguros" "FinSeg_T[`obs']" "FinSeg_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios inmobiliarios y de alquiler" "Inmob_T[`obs']" "Inmob_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios profesionales, científicos y técnicos" "Prof_T[`obs']" "Prof_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Dirección de corporativos y empresas" "Corp_T[`obs']" "Corp_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios de apoyo a los negocios y manejo de residuos" "Apoyo_T[`obs']" "Apoyo_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios educativos" "Edu_T[`obs']" "Edu_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios de salud y de asistencia social" "Salud_T[`obs']" "Salud_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios de esparcimiento, culturales y deportivos" "Recre_T[`obs']" "Recre_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Servicios de alojamiento temporal y de preparación de alimentos" "AloPrep_T[`obs']" "AloPrep_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Otros servicios excepto gobierno" "Otros_T[`obs']" "Otros_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(+) Actividades legislativas, gubernamentales y de justicia" "Legis_T[`obs']" "Legis_T[`obs']/PIB[`obs']*100"
	noisily _log cuadro fila "(=) Valor Agregado Bruto" "ValAg_T[`obs']" "ValAg_T[`obs']/PIB[`obs']*100", sep negrita
	noisily _log cuadro fila "(+) Impuestos a los productos" "ImpProd_T[`obs']" "ImpProd_T[`obs'] /PIB[`obs']*100"
	noisily _log cuadro fila "(=) Producto Interno Bruto" "PIB_T[`obs']" "PIB_T[`obs']/PIB[`obs']*100", sep negrita
	noisily _log cuadro print, titulo("`cuadro_titulo', año `anio'") unidad("MXN `anio', miles de millones")

	* Returns (scalar calculations)
	escalar mxn AgrT = Agr_T[`obs']
	escalar pctpib AgrTPIB = Agr_T[`obs']/PIB[`obs']*100
	
	escalar mxn MinT = Min_T[`obs']
	escalar pctpib MinTPIB = Min_T[`obs']/PIB[`obs']*100
	
	escalar mxn EnerT = Ener_T[`obs']
	escalar pctpib EnerTPIB = Ener_T[`obs']/PIB[`obs']*100
	
	escalar mxn ConstT = Const_T[`obs']
	escalar pctpib ConstTPIB = Const_T[`obs']/PIB[`obs']*100
	
	escalar mxn ManuT = Manu_T[`obs']
	escalar pctpib ManuTPIB = Manu_T[`obs']/PIB[`obs']*100
	
	escalar mxn ComMayorT = ComMayor_T[`obs']
	escalar pctpib ComMayorTPIB = ComMayor_T[`obs']/PIB[`obs']*100
	
	escalar mxn ComMenorT = ComMenor_T[`obs']
	escalar pctpib ComMenorTPIB = ComMenor_T[`obs']/PIB[`obs']*100
	
	escalar mxn TransT = Trans_T[`obs']
	escalar pctpib TransTPIB = Trans_T[`obs']/PIB[`obs']*100
	
	escalar mxn MediosT = Medios_T[`obs']
	escalar pctpib MediosTPIB = Medios_T[`obs']/PIB[`obs']*100
	
	escalar mxn FinSegT = FinSeg_T[`obs']
	escalar pctpib FinSegTPIB = FinSeg_T[`obs']/PIB[`obs']*100
	
	escalar mxn InmobT = Inmob_T[`obs']
	escalar pctpib InmobTPIB = Inmob_T[`obs']/PIB[`obs']*100
	
	escalar mxn ProfT = Prof_T[`obs']
	escalar pctpib ProfTPIB = Prof_T[`obs']/PIB[`obs']*100
	
	escalar mxn CorpT = Corp_T[`obs']
	escalar pctpib CorpTPIB = Corp_T[`obs']/PIB[`obs']*100
	
	escalar mxn ApoyoT = Apoyo_T[`obs']
	escalar pctpib ApoyoTPIB = Apoyo_T[`obs']/PIB[`obs']*100
	
	escalar mxn EduT = Edu_T[`obs']
	escalar pctpib EduTPIB = Edu_T[`obs']/PIB[`obs']*100
	
	escalar mxn SaludT = Salud_T[`obs']
	escalar pctpib SaludTPIB = Salud_T[`obs']/PIB[`obs']*100
	
	escalar mxn RecreT = Recre_T[`obs']
	escalar pctpib RecreTPIB = Recre_T[`obs']/PIB[`obs']*100
	
	escalar mxn AloPrepT = AloPrep_T[`obs']
	escalar pctpib AloPrepTPIB = AloPrep_T[`obs']/PIB[`obs']*100
	
	escalar mxn OtrosT = Otros_T[`obs']
	escalar pctpib OtrosTPIB = Otros_T[`obs']/PIB[`obs']*100
	
	escalar mxn LegisT = Legis_T[`obs']
	escalar pctpib LegisTPIB = Legis_T[`obs']/PIB[`obs']*100

	if "`textbook'" == "textbook" {
		capture which scalarlatex
		if _rc {
			noisily _log aviso, tipo(Nota) texto("la opción textbook (scalarlatex) es solo-repo; no viaja al endpoint público")
		}
		else {
			noisily scalarlatex, log(scn) alt(scn)
		}
	}

	timer off 33
	noisily _log tiempo, timer(33) texto("SCN")
}
end


program define UpdateSCN
	* v8.15b (E4): si existe el asset congelado raw/SCN/ (refrescar-scn.sh --congelar), sus csv y xlsx se copian a raw/temp/ y
	* AccesoBIE no toca la red para esas series (las no congeladas se descargan y se declaran). *
	noisily SCNCongelado, copiar
	global SCN_CALIENTE ""
	* v8.15.2 (decision de Ricardo, 2026-11-01): UpdateSCN lee SOLO el asset. Sin sello verde (asset ausente o incompleto) aborta con
	* receta; solo `global rawwip` permite bajar en caliente, y cada serie bajada queda declarada (FLAG al final, sello amarillo). *
	if "$SCN_CONGELADO_SELLO" != "verde" & "$rawwip" == "" {
		noisily _log aviso, tipo(IMPORTANTE) texto("UpdateSCN: el asset congelado raw/SCN/ no está completo (sello $SCN_CONGELADO_SELLO); lee SOLO el asset") ref("CUAD-0 §4 bis; runbook §9") rojo
		noisily _log aviso, tipo(IMPORTANTE) texto("$SCN_CONGELADO_RES") rojo
		exit 198
	}
	global SCN_SOLO_ASSET "1"

	args update

	capture mkdir "${SIMROOT}/raw/temp/"
	capture mkdir "${SIMROOT}/raw/temp/SCN/"

	***
	**# 1.1. Importar Cuenta de generación del ingreso
	***
	AccesoBIE 724014 724015 724016 724017 724018 724019 724020 724021 724022 724023 724024 724025, nombres(RemSalSS RemSal SSEmpleadores Imp ImpProductos ImpTipoIVA ImpImport OtrImp ImpProduccion Sub ExBOp PIB)

	** 1.2 Label variables **
	label var RemSalSS "Remuneraciones a asalariados + CSS"
	label var RemSal "Remuneraciones a asalariados"
	label var SSEmpleadores "CSS empleadores"
	label var Imp "Impuestos a la producción"
	label var ImpProductos "Impuestos a los productos"
	label var ImpTipoIVA "Impuestos tipo IVA"
	label var ImpImport "Impuestos sobre importaciones"
	label var OtrImp "Otros impuestos"
	label var ImpProduccion "Impuestos a la producción"
	label var Sub "Subsidios (total)"
	label var ExBOp "Excedente bruto de operación"
	label var PIB "Producto Interno Bruto"

	** 1.3 Dar formato a variables **
	foreach k of varlist RemSalSS - PIB {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 1.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/GenIng.dta", replace


	***
	**# 2.1. Importar Producción bruta
	***
	AccesoBIE 723651 723652 723653 723654 723655 723656 723657 723658 723659 723660 723661 723662 723663 723664 723665 723666 723667 723668 723669 723670 723671 723672, nombres(RecT ProdT ProdMer ProdUF ProdNM ImpNet ImpProd SubProd ImpT ImpBien ImpServ UsosT ConsInt GcfT GcfI GcfC Fbcf VarExis ExpT ExpBien ExpServ DiscEst)

	** 2.2 Label variables **
	label var RecT      "Recursos totales"
	label var ProdT     "Producción total"
	label var ProdMer   "Producción de mercado"
	label var ProdUF    "Producción de uso final propio"
	label var ProdNM    "Producción no de mercado"
	label var ImpNet    "Impuestos netos"
	label var ImpProd   "Impuestos a los productos"
	label var SubProd   "Subsidios a los productos"
	label var ImpT      "Importaciones totales"
	label var ImpBien   "Importaciones de bienes"
	label var ImpServ   "Importaciones de servicios"
	label var UsosT     "Usos totales"
	label var ConsInt   "Consumo intermedio"
	label var GcfT      "Gasto de consumo final"
	label var GcfI      "Gasto de consumo final individual"
	label var GcfC      "Gasto de consumo final colectivo"
	label var Fbcf      "Formación bruta de capital fijo"
	label var VarExis   "Variación de existencias"
	label var ExpT      "Exportaciones totales"
	label var ExpBien   "Exportaciones de bienes"
	label var ExpServ   "Exportaciones de servicios"
	label var DiscEst   "Discrepancia estadística"

	** 2.3 Dar formato a variables **
	foreach k of varlist RecT - DiscEst {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 2.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/ProdBru.dta", replace


	***
	**# 3.1. Cuenta del ingreso nacional disponible
	***
	AccesoBIE 724026 724027 724028 724029 724030 724031 724032 724033 724034 724035 724036 724037, nombres(UsosT PIBVA CapFij PIN ROWRemR ROWRemP ROWPropR ROWPropP ROWTransR ROWTransP RecT IngNacD)

	** 3.2 Label variables **
	label var UsosT       "Usos totales"
	label var PIBVA       "Producto Interno Bruto a precios de mercado"
	label var CapFij      "Consumo de capital fijo"
	label var PIN         "Producto interno neto"
	label var ROWRemR     "Remuneraciones recibidas del resto del mundo"
	label var ROWRemP     "Remuneraciones pagadas al resto del mundo"
	label var ROWPropR    "Ingresos a la propiedad recibidos del resto del mundo"
	label var ROWPropP    "Ingresos a la propiedad pagados al resto del mundo"
	label var ROWTransR   "Transferencias recibidas del resto del mundo"
	label var ROWTransP   "Transferencias pagadas al resto del mundo"
	label var RecT        "Recursos totales"
	label var IngNacD     "Ingreso nacional disponible"

	** 3.3 Dar formato a variables **
	foreach k of varlist UsosT - IngNacD {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 3.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/IngNacDis.dta", replace


	***
	**# 4.1. Consumo de hogares e ISFLSH
	***
	AccesoBIE 724600 724601 724602 724603 724604 724605 724606 724607 724608 724609 724610 724611 724612 724613 724614 724615 724616 724617 724618 724619 724620 724621 724622 724623 724624 724625 724626 724627 724628 724629 724630 724631 724632 724633 724634 724635 724636 724637 724638 724639 724640 724641 724642 724643 724644 724645 724646 724647 724648 724649 724650 724651 724652 724653 724654 724655 724656, ///
		nombres(ConHog AlimBebT Alim BebN BebTabT BebA Taba VestCalT Vest Calz AlojT Alqu CRep Agua Elec HogaT Mueb Text Arte Vajil Herr ConH SaluT Smed Sext Hosp TraT Vehi FTra STra ComuT Post TelEq TelS RecrT Audi Durab ArtEq Culs Publ Turis EducT PrePri Secu PostNT Terc NoAtr RestT Comi Hote DiveT Cuid EfeP Prot Segu ServF OtrS)

	** 4.2 Label variables **
	label var ConHog "Consumo de hogares e ISFLSH"
	label var AlimBebT "Alimentos y bebidas"
	label var Alim "Alimentos"
	label var BebN "Bebidas no alcohólicas"
	label var BebTabT "Bebidas alcohólicas y tabaco"
	label var BebA "Bebidas alcohólicas"
	label var Taba "Tabaco"
	label var VestCalT "Prendas de vestir y calzado"
	label var Vest "Prendas de vestir"
	label var Calz "Calzado"
	label var AlojT "Alquiler efectivo y conservación de la vivienda"
	label var Alqu "Alquiler efectivo"
	label var CRep "Conservación y reparación de la vivienda"
	label var Agua "Agua"
	label var Elec "Electricidad, gas y otros combustibles"
	label var HogaT "Artículos para el hogar"
	label var Mueb "Muebles"
	label var Text "Textiles"
	label var Arte "Artefactos eléctricos"
	label var Vajil "Vajillas y utensilios"
	label var Herr "Herramientas"
	label var ConH "Consumo de salud"
	label var SaluT "Salud"
	label var Smed "Servicios médicos"
	label var Sext "Servicios dentales"
	label var Hosp "Hospitales"
	label var TraT "Transporte"
	label var Vehi "Adquisición de vehículos"
	label var FTra "Funcionamiento de transporte"
	label var STra "Servicios de transporte"
	label var ComuT "Comunicaciones"
	label var Post "Correos"
	label var TelEq "Teléfonos y equipo de comunicación"
	label var TelS "Servicios telefónicos"
	label var RecrT "Recreación y cultura"
	label var Audi "Aparatos de audio y video"
	label var Durab "Durables"
	label var ArtEq "Artículos de esparcimiento"
	label var Culs "Cultura"
	label var Publ "Publicaciones"
	label var Turis "Turismo"
	label var EducT "Educación"
	label var PrePri "Preescolar y primaria"
	label var Secu "Secundaria"
	label var PostNT "Postsecundaria no terciaria"
	label var Terc "Terciaria"
	label var NoAtr "No atribuible"
	label var RestT "Restaurantes y hoteles"
	label var Comi "Comidas"
	label var Hote "Hoteles"
	label var DiveT "Bienes y servicios diversos"
	label var Cuid "Cuidado personal"
	label var EfeP "Efectos personales"
	label var Prot "Productos de protección"
	label var Segu "Seguros"
	label var ServF "Servicios financieros"
	label var OtrS "Otros servicios"
	
	** 4.3 Dar formato a variables **
	foreach k of varlist ConHog - OtrS {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 4.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/ConHog.dta", replace


	***
	**# 5.1. Gasto de consumo privado
	***
	AccesoBIE 724771 724772 724773 724774 724775 724776 724777, nombres(GastPrivT BienDur BienSemi BienNoDur Serv SubMerc ComprasN)

	** 5.2 Label variables **
	label var GastPrivT "Gastos de consumo privado - Total"
	label var BienDur    "Bienes duraderos"
	label var BienSemi   "Bienes semi duraderos"
	label var BienNoDur  "Bienes no duraderos"
	label var Serv       "Servicios"
	label var SubMerc    "Subtotal gastos mercado interior"
	label var ComprasN   "Compras netas de residentes y no residentes"

	** 5.3 Dar formato a variables **
	foreach k of varlist GastPrivT - ComprasN {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 5.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/GastPriv.dta", replace


	***
	**# 6.1. Gasto de consumo del gobierno
	***
	AccesoBIE 724959 724960 724961 724962 724963 724964 724965 724966 724967 724968 724969 724970 724971 724972 724973 724974 724975 724976 724977 724978 724979 724980, ///
		nombres(ConGob GovAgr GovMin GovEner GovConstr GovManuf GovMayor GovMenor GovTrans GovInfo GovFin GovInmob GovProf GovCorp GovApoyo GovEdu GovSalud GovRecrea GovAloj GovOtros GovLegis GovCompExt)

    **  6.2 Label variables **
	label var ConGob   "Gastos de consumo de gobierno general - Total"
	label var GovAgr     "11 Agricultura, cría y explotación de animales, aprovechamiento forestal, pesca y caza"
	label var GovMin     "21 Minería"
	label var GovEner    "22 Generación, transmisión, distribución y comercialización de energía eléctrica, suministro de agua y de gas natural"
	label var GovConstr  "23 Construcción"
	label var GovManuf   "31-33 Industrias manufactureras"
	label var GovMayor   "43 Comercio al por mayor"
	label var GovMenor   "46 Comercio al por menor"
	label var GovTrans   "48-49 Transportes, correos y almacenamiento"
	label var GovInfo    "51 Información en medios masivos"
	label var GovFin     "52 Servicios financieros y de seguros"
	label var GovInmob   "53 Servicios inmobiliarios y de alquiler de bienes muebles e intangibles"
	label var GovProf    "54 Servicios profesionales, científicos y técnicos"
	label var GovCorp    "55 Corporativos"
	label var GovApoyo   "56 Servicios de apoyo a los negocios y manejo de residuos, y servicios de remediación"
	label var GovEdu     "61 Servicios educativos"
	label var GovSalud   "62 Servicios de salud y de asistencia social"
	label var GovRecrea  "71 Servicios de esparcimiento culturales y deportivos, y otros servicios recreativos"
	label var GovAloj    "72 Servicios de alojamiento temporal y de preparación de alimentos y bebidas"
	label var GovOtros   "81 Otros servicios excepto actividades gubernamentales"
	label var GovLegis   "93 Actividades legislativas, gubernamentales, de impartición de justicia y de organismos internacionales y extraterritoriales"
	label var GovCompExt "P.721 Compras directas en el exterior por residentes"

	**  6.3 Dar formato a variables **
	foreach k of varlist ConGob - GovCompExt {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	**  6.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/GovCons.dta", replace


	***
	**# 7.1.1 PIB por actividad económica (Parte 1)
	***
	AccesoBIE 779804 779805 779806 779807 779808 779809 779810 779811 779812 779813 779814 779815 779816 779817 779818 779819 779820 779821 779822 779823 779824 779825 779826 779827 779828 779829 779830 779831 779832 779833 779834 779835 779836 779837 779838 779839 779840 779841 779842 779843 779844 779845 779846 779847 779848 779849 779850 779851 779852 779853 779854 779855 779856 779857 779858 779859 779860 779861 779862 779863 779864 779865 779866 779867 779868 779869 779870 779871 779872 779873, ///
		nombres(PIB_T ImpProd_T ValAg_T Agr_T Agr111_T Agr1111 Agr1112 Agr1113 Agr1114 Agr1119 Agr112_T Agr1121 Agr1122 Agr1123 Agr1124 Agr1125 Agr1129 Agr113_T Agr1131 Agr1132 Agr1133 Agr114_T Agr1141 Agr1142 Agr115_T Agr1151 Agr1152 Agr1153 Min_T Min211_T Min2111 Min212_T Min2121 Min2122 Min2123 Min213_T Min2131 Ener_T Ener221_T Ener2211 Ener2212 Ener2213 Const_T Const236_T Const2361 Const2362 Const237_T Const2371 Const2372 Const2373 Const2379 Const238_T Const2381 Const2382 Const2383 Const2389 Manu_T Manu311_T Manu3111 Manu3112 Manu3113 Manu3114 Manu3115 Manu3116 Manu3117 Manu3118 Manu3119 Manu312_T Manu3121 Manu3122)

    ** 7.1.2 Label variables **
	label var PIB_T     "Producto Interno Bruto"
	label var ImpProd_T "Impuestos sobre los productos, netos"
	label var ValAg_T   "Valor agregado bruto"

    /* Sector 11: Agricultura, cría y explotación, aprovechamiento forestal, pesca y caza */
	label var Agr_T     "Total sector 11"

    /* Subsector 111: Agricultura */
	label var Agr111_T  "Total subsector 111: Agricultura"
	label var Agr1111   "1111 Cultivo de semillas oleaginosas, leguminosas y cereales"
	label var Agr1112   "1112 Cultivo de hortalizas"
	label var Agr1113   "1113 Cultivo de frutales y nueces"
	label var Agr1114   "1114 Cultivo en invernaderos y floricultura"
	label var Agr1119   "1119 Otros cultivos"

    /* Subsector 112: Cría y explotación de animales */
	label var Agr112_T  "Total subsector 112: Cría y explotación de animales"
	label var Agr1121   "1121 Explotación de bovinos"
	label var Agr1122   "1122 Explotación de porcinos"
	label var Agr1123   "1123 Explotación avícola"
	label var Agr1124   "1124 Explotación de ovinos y caprinos"
	label var Agr1125   "1125 Acuicultura"
	label var Agr1129   "1129 Explotación de otros animales"

    /* Subsector 113: Aprovechamiento forestal */
	label var Agr113_T  "Total subsector 113: Aprovechamiento forestal"
	label var Agr1131   "1131 Silvicultura"
	label var Agr1132   "1132 Viveros y recolección de productos forestales"
	label var Agr1133   "1133 Tala de árboles"

    /* Subsector 114: Pesca, caza y captura */
	label var Agr114_T  "Total subsector 114: Pesca, caza y captura"
	label var Agr1141   "1141 Pesca"
	label var Agr1142   "1142 Caza y captura"

    /* Subsector 115: Servicios relacionados con actividades agropecuarias y forestales */
	label var Agr115_T  "Total subsector 115: Servicios agropecuarios y forestales"
	label var Agr1151   "1151 Servicios relacionados con la agricultura"
	label var Agr1152   "1152 Servicios relacionados con la cría y explotación de animales"
	label var Agr1153   "1153 Servicios relacionados con el aprovechamiento forestal"

    /* Sector 21: Minería */
	label var Min_T      "Total sector 21"
	label var Min211_T   "Total sector 211: Extracción de petróleo y gas"
	label var Min2111    "2111 Extracción de petróleo y gas"
	label var Min212_T   "Total subsector 212: Minería de minerales metálicos y no metálicos, excepto petróleo y gas"
	label var Min2121    "2121 Minería de carbón mineral"
	label var Min2122    "2122 Minería de minerales metálicos"
	label var Min2123    "2123 Minería de minerales no metálicos"
	label var Min213_T   "Total sector 213: Servicios relacionados con la minería"
	label var Min2131    "2131 Servicios relacionados con la minería"

    /* Sector 22: Energía, agua y gas */
	label var Ener_T     "Total sector 22"
	label var Ener221_T  "Total sector 221: Generación, transmisión, distribución y comercialización de energía, agua y gas"
	label var Ener2211   "2211 Generación, transmisión, distribución y comercialización de energía eléctrica"
	label var Ener2212   "2212 Suministro de gas natural por ductos"
	label var Ener2213   "2213 Captación, tratamiento y suministro de agua"

    /* Sector 23: Construcción */
	label var Const_T    "Total sector 23"
    /* Subsector 236: Edificación */
	label var Const236_T "Total subsector 236: Edificación"
	label var Const2361  "2361 Edificación residencial"
	label var Const2362  "2362 Edificación no residencial"
    /* Subsector 237: Obras de ingeniería civil */
	label var Const237_T "Total subsector 237: Construcción de obras de ingeniería civil"
	label var Const2371  "2371 Obras para suministro de agua, petróleo, gas, energía y telecomunicaciones"
	label var Const2372  "2372 División de terrenos y obras de urbanización"
	label var Const2373  "2373 Construcción de vías de comunicación"
	label var Const2379  "2379 Otras construcciones de ingeniería civil"
    /* Subsector 238: Trabajos especializados para la construcción */
	label var Const238_T "Total subsector 238: Trabajos especializados para la construcción"
	label var Const2381  "2381 Cimentaciones, montaje de estructuras prefabricadas y trabajos en exteriores"
	label var Const2382  "2382 Instalaciones y equipamiento en construcciones"
	label var Const2383  "2383 Trabajos de acabados en edificaciones"
	label var Const2389  "2389 Otros trabajos especializados para la construcción"

	/* Sector 31-33: Industrias manufacturer*/
	label var Manu_T     "Total sector 31-33: Industrias manufactureras"
    /* Subsector 311: Industria alimentaria */
	label var Manu311_T  "Total subsector 311: Industria alimentaria"
	label var Manu3111   "3111 Elaboración de alimentos para animales"
	label var Manu3112   "3112 Molienda de granos y semillas, y obtención de aceites y grasas"
	label var Manu3113   "3113 Elaboración de azúcares, chocolates, dulces y similares"
	label var Manu3114   "3114 Conservación de frutas, verduras, guisos y otros alimentos preparados"
	label var Manu3115   "3115 Elaboración de productos lácteos"
	label var Manu3116   "3116 Matanza, empacado y procesamiento de carne"
	label var Manu3117   "3117 Preparación y envasado de pescados y mariscos"
	label var Manu3118   "3118 Elaboración de productos de panadería y tortillas"
	label var Manu3119   "3119 Otras industrias alimentarias"

    /* Subsector 312: Industria de las bebidas y del tabaco */
	label var Manu312_T  "Total subsector 312: Industria de bebidas y tabaco"
	label var Manu3121   "3121 Industria de las bebidas"
	label var Manu3122   "3122 Industria del tabaco"

	**  7.1.3 Dar formato a variables **
	foreach k of varlist PIB_T - Manu3122 {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	**  7.1.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/PIBAE1.dta", replace


	***
	**# 7.2.1 PIB por actividad económica (Parte 2)
	***
	AccesoBIE 779874 779875 779876 779877 779878 779879 779880 779881 779882 779883 779884 779885 779886 779887 779888 779889 779890 779891 779892 779893 779894 779895 779896 779897 779898 779899 779900 779901 779902 779903 779904 779905 779906 779907 779908 779909 779910 779911 779912 779913 779914 779915 779916 779917 779918 779919 779920 779921 779922 779923 779924 779925 779926 779927 779928 779929 779930 779931 779932 779933 779934 779935 779936 779937 779938 779939 779940 779941 779942 779943, ///
		nombres(Manu313_T Manu3131 Manu3132 Manu3133 Manu314_T Manu3141 Manu3149 Manu315_T Manu3151 Manu3152 Manu3159 Manu316_T Manu3161 Manu3162 Manu3169 Manu321_T Manu3211 Manu3212 Manu3219 Manu322_T Manu3221 Manu3222 Manu323_T Manu3231 Manu324_T Manu3241 Manu325_T Manu3251 Manu3252 Manu3253 Manu3254 Manu3255 Manu3256 Manu3259 Manu326_T Manu3261 Manu3262 Manu327_T Manu3271 Manu3272 Manu3273 Manu3274 Manu3279 Manu331_T Manu3311 Manu3312 Manu3313 Manu3314 Manu3315 Manu332_T Manu3321 Manu3322 Manu3323 Manu3324 Manu3325 Manu3326 Manu3327 Manu3328 Manu3329 Manu333_T Manu3331 Manu3332 Manu3333 Manu3334 Manu3335 Manu3336 Manu3339 Manu334_T Manu3341 Manu3342)

	** 7.2.2 Label variables **

    /* Subsector 313: Insumos textiles y acabado */
	label var Manu313_T  "Total subsector 313: Insumos textiles y acabado"
	label var Manu3131   "3131 Preparación e hilado de fibras y fabricación de hilos"
	label var Manu3132   "3132 Fabricación de telas"
	label var Manu3133   "3133 Acabado de productos textiles y fabricación de telas recubiertas"

    /* Subsector 314: Productos textiles (excepto prendas) */
	label var Manu314_T  "Total subsector 314: Productos textiles (excepto prendas)"
	label var Manu3141   "3141 Confección de alfombras, blancos y similares"
	label var Manu3149   "3149 Otros productos textiles, excepto prendas"

    /* Subsector 315: Prendas de vestir */
	label var Manu315_T  "Total subsector 315: Prendas de vestir"
	label var Manu3151   "3151 Prendas de vestir de tejido de punto"
	label var Manu3152   "3152 Confección de prendas de vestir"
	label var Manu3159   "3159 Accesorios de vestir y otras prendas no clasificadas"

    /* Subsector 316: Cuero y productos relacionados */
	label var Manu316_T  "Total subsector 316: Curtido, acabado y productos de cuero"
	label var Manu3161   "3161 Curtido y acabado de cuero y piel"
	label var Manu3162   "3162 Fabricación de calzado"
	label var Manu3169   "3169 Otros productos de cuero y materiales sucedáneos"

    /* Subsector 321: Industria de la madera */
	label var Manu321_T  "Total subsector 321: Industria de la madera"
	label var Manu3211   "3211 Aserrado y conservación de la madera"
	label var Manu3212   "3212 Laminados y aglutinados de madera"
	label var Manu3219   "3219 Otros productos de madera"

    /* Subsector 322: Industria del papel */
	label var Manu322_T  "Total subsector 322: Industria del papel"
	label var Manu3221   "3221 Fabricación de pulpa, papel y cartón"
	label var Manu3222   "3222 Productos de cartón y papel"

    /* Subsector 323: Impresión e industrias conexas */
	label var Manu323_T  "Total subsector 323: Impresión e industrias conexas"
	label var Manu3231   "3231 Impresión e industrias conexas"

    /* Subsector 324: Productos derivados del petróleo y del carbón */
	label var Manu324_T  "Total subsector 324: Productos derivados del petróleo y del carbón"
	label var Manu3241   "3241 Productos derivados del petróleo y del carbón"

    /* Subsector 325: Industria química */
	label var Manu325_T  "Total subsector 325: Industria química"
	label var Manu3251   "3251 Productos químicos básicos"
	label var Manu3252   "3252 Resinas, hules y fibras químicas"
	label var Manu3253   "3253 Fertilizantes, pesticidas y agroquímicos"
	label var Manu3254   "3254 Productos farmacéuticos"
	label var Manu3255   "3255 Pinturas, recubrimientos y adhesivos"
	label var Manu3256   "3256 Jabones, limpiadores y tocador"
	label var Manu3259   "3259 Otros productos químicos"

    /* Subsector 326: Plástico y hule */
	label var Manu326_T  "Total subsector 326: Industria del plástico y del hule"
	label var Manu3261   "3261 Productos de plástico"
	label var Manu3262   "3262 Productos de hule"

    /* Subsector 327: Productos a base de minerales no metálicos */
	label var Manu327_T  "Total subsector 327: Productos a base de minerales no metálicos"
	label var Manu3271   "3271 Productos de arcilla y minerales refractarios"
	label var Manu3272   "3272 Productos de vidrio"
	label var Manu3273   "3273 Cemento y productos de concreto"
	label var Manu3274   "3274 Cal, yeso y productos de yeso"
	label var Manu3279   "3279 Otros productos a base de minerales no metálicos"

    /* Subsector 331: Industrias metálicas básicas */
	label var Manu331_T  "Total subsector 331: Industrias metálicas básicas"
	label var Manu3311   "3311 Industria básica del hierro y del acero"
	label var Manu3312   "3312 Productos de hierro y acero"
	label var Manu3313   "3313 Industria básica del aluminio"
	label var Manu3314   "3314 Metales no ferrosos, excepto aluminio"
	label var Manu3315   "3315 Moldeo por fundición de piezas metálicas"

    /* Subsector 332: Productos metálicos */
	label var Manu332_T  "Total subsector 332: Productos metálicos"
	label var Manu3321   "3321 Productos metálicos forjados y troquelados"
	label var Manu3322   "3322 Herramientas de mano y utensilios metálicos"
	label var Manu3323   "3323 Estructuras metálicas y productos de herrería"
	label var Manu3324   "3324 Calderas, tanques y envases metálicos"
	label var Manu3325   "3325 Herrajes y cerraduras"
	label var Manu3326   "3326 Productos de alambre y resortes"
	label var Manu3327   "3327 Maquinado de piezas y fabricación de tornillos"
	label var Manu3328   "3328 Recubrimientos y terminados metálicos"
	label var Manu3329   "3329 Otros productos metálicos"

    /* Subsector 333: Maquinaria y equipo */
	label var Manu333_T  "Total subsector 333: Maquinaria y equipo"
	label var Manu3331   "3331 Maquinaria agropecuaria, para construcción y extractiva"
	label var Manu3332   "3332 Maquinaria para industrias manufactureras, except. metalmecánica"
	label var Manu3333   "3333 Maquinaria para comercio y servicios"
	label var Manu3334   "3334 Equipo de aire acondicionado, calefacción y refrigeración"
	label var Manu3335   "3335 Maquinaria para la industria metalmecánica"
	label var Manu3336   "3336 Motores, turbinas y transmisiones"
	label var Manu3339   "3339 Otra maquinaria y equipo para la industria en general"

    /* Subsector 334: Equipo electrónico (computación, comunicación, medición, etc.) */
	label var Manu334_T  "Total subsector 334: Equipo electrónico"
	label var Manu3341   "3341 Computadoras y equipo periférico"
	label var Manu3342   "3342 Equipo de comunicación"

	**  7.2.3 Dar formato a variables **
	foreach k of varlist Manu313_T - Manu3342 {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	**  7.2.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/PIBAE2.dta", replace


	***
	**# 7.3.1 PIB por actividad económica (Parte 3)
	***
	AccesoBIE 779944 779945 779946 779947 779948 779949 779950 779951 779952 779953 779954 779955 779956 779957 779958 779959 779960 779961 779962 779963 779964 779965 779966 779967 779968 779969 779970 779971 779972 779973 779974 779975 779976 779977 779978 779979 779980 779981 779982 779983 779984 779985 779986 779987 779988 779989 779990 779991 779992 779993 779994 779995 779996 779997, ///
		nombres(Manu3343 Manu3344 Manu3345 Manu3346 Manu335_T Manu3351 Manu3352 Manu3353 Manu3359 Manu336_T Manu3361 Manu3362 Manu3363 Manu3364 Manu3365 Manu3366 Manu3369 Manu337_T Manu3371 Manu3372 Manu3379 Manu339_T Manu3391 Manu3399 ComMayor_T ComMayor430_T ComMayor4300 ComMenor_T ComMenor460_T ComMenor4600 Trans_T TransAereo_T TransAereoReg TransAereoNoReg TransFerro_T TransFerro TransAgua_T TransMaritimo TransAguasInt AutoCarga_T AutoCargaGen AutoCargaEsp TransTerrestre_T TransTer_Urb TransTer_Foraneo TaxiLimus TransEscolar AutobusChofer TransTerOtro TransDuctos_T TransDuct_Petro TransDuct_Gas TransDuct_Otros TransTur_T)

	** 7.3.2 Label variables **

	/* Subsector 334: Equipo electrónico (computación, comunicación, medición, etc.) */
	label var Manu3343   "3343 Equipo de audio y video"
	label var Manu3344   "3344 Componentes electrónicos"
	label var Manu3345   "3345 Instrumentos de medición, control, navegación y equipo médico"
	label var Manu3346   "3346 Medios magnéticos y ópticos"

    /* Subsector 335: Accesorios y aparatos eléctricos */
	label var Manu335_T  "Total subsector 335: Accesorios, aparatos eléctricos y equipo de generación de energía"
	label var Manu3351   "3351 Accesorios de iluminación"
	label var Manu3352   "3352 Aparatos eléctricos de uso doméstico"
	label var Manu3353   "3353 Equipo de generación y distribución de energía eléctrica"
	label var Manu3359   "3359 Otros equipos y accesorios eléctricos"

    /* Subsector 336: Equipo de transporte */
	label var Manu336_T  "Total subsector 336: Equipo de transporte"
	label var Manu3361   "3361 Fabricación de automóviles y camiones"
	label var Manu3362   "3362 Carrocerías y remolques"
	label var Manu3363   "3363 Partes para vehículos automotores"
	label var Manu3364   "3364 Equipo aeroespacial"
	label var Manu3365   "3365 Equipo ferroviario"
	label var Manu3366   "3366 Embarcaciones"
	label var Manu3369   "3369 Otro equipo de transporte"

    /* Subsector 337: Muebles, colchones y persianas */
	label var Manu337_T  "Total subsector 337: Muebles, colchones y persianas"
	label var Manu3371   "3371 Muebles, excepto de oficina y estantería"
	label var Manu3372   "3372 Muebles de oficina y estantería"
	label var Manu3379   "3379 Colchones, persianas y cortineros"

    /* Subsector 339: Otras industrias manufactureras */
	label var Manu339_T  "Total subsector 339: Otras industrias manufactureras"
	label var Manu3391   "3391 Equipo no electrónico y material desechable para uso médico, dental y de laboratorio, y artículos oftálmicos"
	label var Manu3399   "3399 Otras industrias manufactureras"

    /* Sector 43: Comercio al por mayor */
	label var ComMayor_T      "Total sector 43: Comercio al por mayor"
	label var ComMayor430_T   "Total subsector 430: Comercio al por mayor"
	label var ComMayor4300    "4300 Comercio al por mayor"

    /* Sector 46: Comercio al por menor */
	label var ComMenor_T      "Total sector 46: Comercio al por menor"
	label var ComMenor460_T   "Total subsector 460: Comercio al por menor"
	label var ComMenor4600    "4600 Comercio al por menor"

    /* Sector 48-49: Transportes, correos y almacenamiento */
	label var Trans_T         "Total sector 48-49: Transportes, correos y almacenamiento"

    /* 481 Transporte aéreo */
	label var TransAereo_T    "Total subsector 481: Transporte aéreo"
	label var TransAereoReg   "4811 Transporte aéreo regular"
	label var TransAereoNoReg "4812 Transporte aéreo no regular"

    /* 482 Transporte por ferrocarril */
	label var TransFerro_T    "Total subsector 482: Transporte por ferrocarril"
	label var TransFerro      "4821 Transporte por ferrocarril"

    /* 483 Transporte por agua */
	label var TransAgua_T     "Total subsector 483: Transporte por agua"
	label var TransMaritimo   "4831 Transporte marítimo"
	label var TransAguasInt   "4832 Transporte por aguas interiores"

    /* 484 Autotransporte de carga */
	label var AutoCarga_T     "Total subsector 484: Autotransporte de carga"
	label var AutoCargaGen    "4841 Autotransporte de carga general"
	label var AutoCargaEsp    "4842 Autotransporte de carga especializado"

    /* 485 Transporte terrestre de pasajeros, excepto por ferrocarril */
	label var TransTerrestre_T "Total subsector 485: Transporte terrestre de pasajeros"
	label var TransTer_Urb     "4851 Transporte colectivo urbano y suburbano de ruta fija"
	label var TransTer_Foraneo "4852 Transporte colectivo foráneo de ruta fija"
	label var TaxiLimus       "4853 Servicio de taxis y limusinas"
	label var TransEscolar     "4854 Transporte escolar y de personal"
	label var AutobusChofer    "4855 Alquiler de autobuses con chofer"
	label var TransTerOtro     "4859 Otro transporte terrestre de pasajeros"

    /* 486 Transporte por ductos */
	label var TransDuctos_T   "Total subsector 486: Transporte por ductos"
	label var TransDuct_Petro "4861 Transporte de petróleo crudo por ductos"
	label var TransDuct_Gas   "4862 Transporte de gas natural por ductos"
	label var TransDuct_Otros "4869 Transporte por ductos de otros productos"

    /* 487 Transporte turístico */
	label var TransTur_T      "Total subsector 487: Transporte turístico"

	** 7.3.3 Dar formato a variables **
	foreach k of varlist Manu3343 - TransTur_T {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 7.3.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/PIBAE3.dta", replace


	***
	**# 7.4.1 PIB por actividad económica (Parte 4)
	***
	AccesoBIE 779998 779999 780000 780001 780002 780003 780004 780005 780006 780007 780008 780009 780010 780011 780012 780013 780014 780015 780016 780017 780018 780019 780020 780021 780022 780023 780024 780025 780026 780027 780028 780029 780030 780031 780032 780033 780034 780035 780036 780037 780038 780039 780040 780041 780042 780043 780044 780045 780046 780047 780048 780049 780050 780051 780052 780053 780054 780055 780056 780057 780058 780059 780060 780061 780062 780063 780064 780065 780066 780067 780068 780069 780070 780071 780072 780073 780074 780075 780076 780077 780078 780079 780080 780081 780082, ///
		nombres(TransTurTierra TransTurAgua TransTurOtro ServTrans_T ServTransAereo ServTransFerro ServTransAgua ServTransCarretera ServTransInter ServTransOtros ServPost_T ServPost ServMensaj_T ServMensajFor ServMensajLoc ServAlmac_T ServAlmac Medios_T Medios511_T Medios5111 Medios5112 Medios512_T Medios5121 Medios5122 Medios515_T Medios5151 Medios5152 Medios517_T Medios5173 Medios5174 Medios5179 Medios518_T Medios5182 Medios519_T Medios5191 FinSeg_T Fin521_T Fin5211 Fin522_T Fin5221 Fin5222 Fin5223 Fin5224 Fin5225 Fin523_T Fin5231 Fin5232 Fin5239 Fin524_T Fin5241 Fin5242 Fin525_T Fin5251 Fin5252 Inmob_T Inmob531_T Inmob5311 Inmob5312 Inmob5313 Inmob532_T Inmob5321 Inmob5322 Inmob5323 Inmob5324 Inmob533_T Inmob5331 Prof_T Prof541_T Prof5411 Prof5412 Prof5413 Prof5414 Prof5415 Prof5416 Prof5417 Prof5418 Prof5419 Corp_T Corp551_T Corp5511 Apoyo_T Apoyo561_T Apoyo5611 Apoyo5612 Apoyo5613)

	** 7.4.2 Label variables **

	/* 487 Transporte turístico */	
	label var TransTurTierra  "4871 Transporte turístico por tierra"
	label var TransTurAgua    "4872 Transporte turístico por agua"
	label var TransTurOtro    "4879 Otro transporte turístico"

    /* 488 Servicios relacionados con el transporte */
	label var ServTrans_T     "Total subsector 488: Servicios relacionados con el transporte"
	label var ServTransAereo  "4881 Servicios relacionados con el transporte aéreo"
	label var ServTransFerro  "4882 Servicios relacionados con el transporte por ferrocarril"
	label var ServTransAgua   "4883 Servicios relacionados con el transporte por agua"
	label var ServTransCarre  "4884 Servicios relacionados con el transporte por carretera"
	label var ServTransInter  "4885 Servicios de intermediación para el transporte de carga"
	label var ServTransOtros  "4889 Otros servicios relacionados con el transporte"

    /* 491 Servicios postales */
	label var ServPost_T      "Total subsector 491: Servicios postales"
	label var ServPost        "4911 Servicios postales"

    /* 492 Servicios de mensajería y paquetería */
	label var ServMensaj_T    "Total subsector 492: Servicios de mensajería y paquetería"
	label var ServMensajFor   "4921 Servicios de mensajería y paquetería foránea"
	label var ServMensajLoc   "4922 Servicios de mensajería y paquetería local"

    /* 493 Servicios de almacenamiento */
	label var ServAlmac_T     "Total subsector 493: Servicios de almacenamiento"
	label var ServAlmac       "4931 Servicios de almacenamiento"

    /* Sector 51: Información en medios masivos */
	label var Medios_T      "Total sector 51"
    /* Subsector 511 */
	label var Medios511_T   "Total subsector 511: Edición de periódicos, revistas, libros, software, etc."
	label var Medios5111    "5111 Edición de periódicos, revistas, libros y similares"
	label var Medios5112    "5112 Edición de software y reproducción integrada"
    /* Subsector 512 */
	label var Medios512_T   "Total subsector 512: Industria fílmica y del video, e industria del sonido"
	label var Medios5121    "5121 Industria fílmica y del video"
	label var Medios5122    "5122 Industria del sonido"
    /* Subsector 515 */
	label var Medios515_T   "Total subsector 515: Radio y televisión"
	label var Medios5151    "5151 Transmisión de programas de radio y televisión"
	label var Medios5152    "5152 Producción de programación para cable/satélite"
    /* Subsector 517 */
	label var Medios517_T   "Total subsector 517: Telecomunicaciones"
	label var Medios5173    "5173 Operadores alámbricos e inalámbricos"
	label var Medios5174    "5174 Operadores vía satélite"
	label var Medios5179    "5179 Otros servicios de telecomunicaciones"
    /* Subsector 518 */
	label var Medios518_T   "Total subsector 518: Procesamiento electrónico de información, hospedaje, etc."
	label var Medios5182    "5182 Procesamiento electrónico, hospedaje, y otros"
    /* Subsector 519 */
	label var Medios519_T   "Total subsector 519: Otros servicios de información"
	label var Medios5191    "5191 Otros servicios de información"

    /* Sector 52: Servicios financieros y de seguros */
	label var FinSeg_T      "Total sector 52"
    /* Subsector 521 */
	label var Fin521_T      "Total subsector 521: Banca central"
	label var Fin5211       "5211 Banca central"
    /* Subsector 522 */
	label var Fin522_T      "Total subsector 522: Instituciones de intermediación no bursátil"
	label var Fin5221       "5221 Banca múltiple"
	label var Fin5222       "5222 Instituciones de fomento económico"
	label var Fin5223       "5223 Uniones de crédito e instituciones de ahorro"
	label var Fin5224       "5224 Otras instituciones de intermediación no bursátil"
	label var Fin5225       "5225 Servicios relacionados con la intermediación"
    /* Subsector 523 */
	label var Fin523_T      "Total subsector 523: Actividades bursátiles y cambiarias"
	label var Fin5231       "5231 Casas de bolsa, cambio y centros cambiarios"
	label var Fin5232       "5232 Bolsa de valores"
	label var Fin5239       "5239 Asesoría en inversiones y otros"
    /* Subsector 524 */
	label var Fin524_T      "Total subsector 524: Compañías de seguros, fianzas y administración de fondos"
	label var Fin5241       "5241 Instituciones de seguros y fianzas"
	label var Fin5242       "5242 Servicios relacionados con seguros y fianzas"
    /* Subsector 525 */
	label var Fin525_T      "Total subsector 525: Sociedades de inversión"
	label var Fin5251       "5251 Sociedades de inversión especializadas en fondos para el retiro"
	label var Fin5252       "5252 Fondos de inversión"

    /* Sector 53: Servicios inmobiliarios y de alquiler de bienes muebles e intangibles */
	label var Inmob_T       "Total sector 53"
    /* Subsector 531 */
	label var Inmob531_T    "Total subsector 531: Servicios inmobiliarios"
	label var Inmob5311     "5311 Alquiler sin intermediación de bienes raíces"
	label var Inmob5312     "5312 Inmob5312 y corredores"
	label var Inmob5313     "5313 Servicios relacionados inmobiliarios"
    /* Subsector 532 */
	label var Inmob532_T    "Total subsector 532: Alquiler de bienes muebles"
	label var Inmob5321     "5321 Alquiler de automóviles y otros transportes terrestres"
	label var Inmob5322     "5322 Alquiler de artículos para el hogar y personales"
	label var Inmob5323     "5323 Centros generales de alquiler"
	label var Inmob5324     "5324 Alquiler de maquinaria y equipo"
    /* Subsector 533 */
	label var Inmob533_T    "Total subsector 533: Servicios de alquiler de marcas, patentes y franquicias"
	label var Inmob5331     "5331 Servicios de alquiler de marcas, patentes y franquicias"

    /* Sector 54: Servicios profesionales, científicos y técnicos */
	label var Prof_T        "Total sector 54"
    /* Subsector 541 */
	label var Prof541_T     "Total subsector 541: Servicios profesionales, científicos y técnicos"
	label var Prof5411      "5411 Servicios legales"
	label var Prof5412      "5412 Servicios de contabilidad y auditoría"
	label var Prof5413      "5413 Servicios de arquitectura, ingeniería y afines"
	label var Prof5414      "5414 Diseño especializado"
	label var Prof5415      "5415 Servicios de diseño de sistemas de cómputo"
	label var Prof5416      "5416 Consultoría administrativa, científica y técnica"
	label var Prof5417      "5417 Investigación científica y desarrollo"
	label var Prof5418      "5418 Servicios de publicidad y afines"
	label var Prof5419      "5419 Otros servicios profesionales, científicos y técnicos"

    /* Sector 55: Corporativos */
	label var Corp_T        "Total sector 55"
    /* Subsector 551 */
	label var Corp551_T     "Total subsector 551: Corporativos"
	label var Corp5511      "5511 Corporativos"

    /* Sector 56: Servicios de apoyo a los negocios y manejo de residuos, y servicios de remediación */
	label var Apoyo_T       "Total sector 56"
    /* Subsector 561 */
	label var Apoyo561_T    "Total subsector 561: Servicios de apoyo a los negocios"
	label var Apoyo5611     "5611 Administración de negocios"
	label var Apoyo5612     "5612 Servicios combinados de apoyo en instalaciones"
	label var Apoyo5613     "5613 Servicios de empleo"

	** 7.4.3 Dar formato a variables **
	foreach k of varlist TransTurTierra - Apoyo5613 {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 7.4.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/PIBAE4.dta", replace


	***
	**# 7.5.1 PIB por actividad económica (Parte 5)
	***
	AccesoBIE 780083 780084 780085 780086 780087 780088 780089 780090 780091 780092 780093 780094 780095 780096 780097 780098 780099 780100 780101 780102 780103 780104 780105 780106 780107 780108 780109 780110 780111 780112 780113 780114 780115 780116 780117 780118 780119 780120 780121 780122 780123 780124 780125 780126 780127 780128 780129 780130 780131 780132 780133 780134 780135 780136 780137 780138 780139 780140 780141 780142 780143 780144 780145 780146 780147 780148 780149 780150 780151 780152 780153 780154 780155 780156 780157 780158 780159 780160 780161 780162 780163 780164 780165 780166 780167 780168 780169 780170 780171 780172 780173 780174, ///
		nombres(Apoyo5614 Apoyo5615 Apoyo5616 Apoyo5617 Apoyo5619 Apoyo562_T Apoyo5621 Apoyo5622 Apoyo5629 Edu_T Edu611_T Edu6111 Edu6112 Edu6113 Edu6114 Edu6115 Edu6116 Edu6117 Salud_T Salud621_T Salud6211 Salud6212 Salud6213 Salud6214 Salud6215 Salud6216 Salud6219 Salud622_T Salud6221 Salud6222 Salud6223 Salud623_T Salud6231 Salud6232 Salud6233 Salud6239 Salud624_T Salud6241 Salud6242 Salud6243 Salud6244 Recre_T Recre711_T Recre7111 Recre7112 Recre7113 Recre7114 Recre7115 Recre712_T Recre7121 Recre713_T Recre7131 Recre7132 Recre7139 AloPrep_T AloPrep721_T AloPrep7211 AloPrep7212 AloPrep7213 AloPrep722_T AloPrep7223 AloPrep7224 AloPrep7225 Otros_T Otros811_T Otros8111 Otros8112 Otros8113 Otros8114 Otros812_T Otros8121 Otros8122 Otros8123 Otros8124 Otros8129 Otros813_T Otros8131 Otros8132 Otros814_T Otros8141 Legis_T Legis931_T Legis9311 Legis9312 Legis9313 Legis9314 Legis9315 Legis9316 Legis9317 Legis9318 Legis932_T Legis9321)

	** 7.5.2 Label variables **

	/* Sector 56: Servicios de apoyo a los negocios y manejo de residuos, y servicios de remediación */
	label var Apoyo5614     "5614 Apoyo secretarial, fotocopiado, cobranza, etc."
	label var Apoyo5615     "5615 Agencias de viajes y reservaciones"
	label var Apoyo5616     "5616 Servicios de investigación, protección y seguridad"
	label var Apoyo5617     "5617 Servicios de limpieza"
	label var Apoyo5619     "5619 Otros servicios de apoyo a los negocios"
    /* Subsector 562 */
	label var Apoyo562_T    "Total subsector 562: Manejo de residuos y desechos, y remediación"
	label var Apoyo5621     "5621 Recolección de residuos"
	label var Apoyo5622     "5622 Tratamiento y disposición final de residuos"
	label var Apoyo5629     "5629 Remediación, recuperación y otros"

    /* Sector 61: Servicios educativos */
	label var Edu_T         "Total sector 61"
    /* Subsector 611 */
	label var Edu611_T      "Total subsector 611: Servicios educativos"
	label var Edu6111       "6111 Escuelas de educación básica, media y especiales"
	label var Edu6112       "6112 Escuelas de educación técnica superior"
	label var Edu6113       "6113 Escuelas de educación superior"
	label var Edu6114       "6114 Escuelas comerciales, de computación y capacitación para ejecutivos"
	label var Edu6115       "6115 Escuelas de oficios"
	label var Edu6116       "6116 Otros servicios educativos"
	label var Edu6117       "6117 Servicios de apoyo a la educación"

    /* Sector 62: Servicios de salud y de asistencia social */
	label var Salud_T       "Total sector 62"
    /* Subsector 621 */
	label var Salud621_T    "Total subsector 621: Servicios médicos de consulta externa y afines"
	label var Salud6211     "6211 Consultorios médicos"
	label var Salud6212     "6212 Consultorios dentales"
	label var Salud6213     "6213 Otros consultorios para el cuidado de la salud"
	label var Salud6214     "6214 Centros de atención sin hospitalización"
	label var Salud6215     "6215 Laboratorios médicos y de diagnóstico"
	label var Salud6216     "6216 Servicios de enfermería a domicilio"
	label var Salud6219     "6219 Servicios de ambulancias y auxiliares"
    /* Subsector 622 */
	label var Salud622_T    "Total subsector 622: Hospitales"
	label var Salud6221     "6221 Hospitales generales"
	label var Salud6222     "6222 Hospitales psiquiátricos y para adicción"
	label var Salud6223     "6223 Hospitales de otras especialidades"
    /* Subsector 623 */
	label var Salud623_T    "Total subsector 623: Residencias de asistencia social y para cuidado de la salud"
	label var Salud6231     "6231 Residencias con cuidados de enfermería"
	label var Salud6232     "6232 Residencias para cuidado de personas con problemas mentales y adicciones"
	label var Salud6233     "6233 Asilos y residencias para ancianos"
	label var Salud6239     "6239 Orfanatos y otras residencias de asistencia social"
    /* Subsector 624 */
	label var Salud624_T    "Total subsector 624: Otros servicios de asistencia social"
	label var Salud6241     "6241 Servicios de orientación y trabajo social"
	label var Salud6242     "6242 Servicios comunitarios de alimentación, refugio y emergencia"
	label var Salud6243     "6243 Capacitación para el trabajo"
	label var Salud6244     "6244 Guarderías"

    /* Sector 71: Servicios de esparcimiento culturales y deportivos, y otros servicios recreativos */
	label var Recre_T      "Total sector 71"
	label var Recre711_T   "Total subsector 711: Servicios artísticos, culturales y deportivos, y otros servicios relacionados"
	label var Recre7111    "7111 Compañías y grupos de espectáculos artísticos y culturales"
	label var Recre7112    "7112 Deportistas y equipos deportivos profesionales"
	label var Recre7113    "7113 Promotores de espectáculos artísticos, culturales, deportivos y similares"
	label var Recre7114    "7114 Agentes y representantes de artistas, deportistas y similares"
	label var Recre7115    "7115 Artistas, escritores y técnicos independientes"
	label var Recre712_T   "Total subsector 712: Museos, sitios históricos, zoológicos y similares"
	label var Recre7121    "7121 Museos, sitios históricos, zoológicos y similares"
	label var Recre713_T   "Total subsector 713: Servicios de entretenimiento en instalaciones recreativas y otros servicios recreativos"
	label var Recre7131    "7131 Parques con instalaciones recreativas y casas de juegos electrónicos"
	label var Recre7132    "7132 Casinos, loterías y otros juegos de azar"
	label var Recre7139    "7139 Otros servicios recreativos"

    /* Sector 72: Servicios de alojamiento temporal y de preparación de alimentos y bebidas */
	label var AloPrep_T    "Total sector 72"
	label var AloPrep721_T "Total subsector 721: Servicios de alojamiento temporal"
	label var AloPrep7211  "7211 Hoteles, moteles y similares"
	label var AloPrep7212  "7212 Campamentos y albergues recreativos"
	label var AloPrep7213  "7213 Pensiones y casas de huéspedes, y departamentos y casas amueblados con servicios de hotelería"
	label var AloPrep722_T "Total subsector 722: Servicios de preparación de alimentos y bebidas"
	label var AloPrep7223  "7223 Servicios de preparación de alimentos por encargo"
	label var AloPrep7224  "7224 Centros nocturnos, bares, cantinas y similares"
	label var AloPrep7225  "7225 Servicios de preparación de alimentos y bebidas alcohólicas y no alcohólicas"

    /* Sector 81: Otros servicios excepto actividades gubernamentales */
	label var Otros_T      "Total sector 81"
	label var Otros811_T   "Total subsector 811: Servicios de reparación y mantenimiento"
	label var Otros8111    "8111 Reparación y mantenimiento de automóviles y camiones"
	label var Otros8112    "8112 Reparación y mantenimiento de equipo electrónico y de precisión"
	label var Otros8113    "8113 Reparación y mantenimiento de maquinaria y equipo agropecuario, industrial, comercial y de servicios"
	label var Otros8114    "8114 Reparación y mantenimiento de artículos para el hogar y personales"
	label var Otros812_T   "Total subsector 812: Servicios personales"
	label var Otros8121    "8121 Salones, clínicas de belleza, baños públicos y bolerías"
	label var Otros8122    "8122 Lavanderías y tintorerías"
	label var Otros8123    "8123 Servicios funerarios y administración de cementerios"
	label var Otros8124    "8124 Estacionamientos y pensiones para vehículos automotores"
	label var Otros8129    "8129 Servicios de revelado e impresión de fotografías y otros servicios personales"
	label var Otros813_T   "Total subsector 813: Asociaciones y organizaciones"
	label var Otros8131    "8131 Asociaciones y organizaciones comerciales, laborales, profesionales y recreativas"
	label var Otros8132    "8132 Asociaciones y organizaciones religiosas, políticas y civiles"
	label var Otros814_T   "Total subsector 814: Hogares con empleados domésticos"
	label var Otros8141    "8141 Hogares con empleados domésticos"

    /* Sector 93: Actividades legislativas, gubernamentales, de impartición de justicia y de organismos internacionales y extraterritoriales */
	label var Legis_T      "Total sector 93"
	label var Legis931_T   "Total subsector 931: Actividades legislativas, gubernamentales y de impartición de justicia"
	label var Legis9311    "9311 Órganos legislativos"
	label var Legis9312    "9312 Administración pública en general"
	label var Legis9313    "9313 Regulación y fomento del desarrollo económico"
	label var Legis9314    "9314 Impartición de justicia y mantenimiento del orden público"
	label var Legis9315    "9315 Regulación y fomento de actividades para mejorar y preservar el medio ambiente"
	label var Legis9316    "9316 Actividades administrativas de instituciones de bienestar social"
	label var Legis9317    "9317 Relaciones exteriores"
	label var Legis9318    "9318 Actividades de seguridad nacional"
	label var Legis932_T   "Total subsector 932: Organismos internacionales y extraterritoriales"
	label var Legis9321    "9321 Organismos internacionales y extraterritoriales"

	** 7.5.3 Dar formato a variables **
	foreach k of varlist Apoyo5614 - Legis9321 {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 7.5.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/PIBAE5.dta", replace


	***
	**# 8.1 Consumo privado en bienes y servicios, por actividad económica
	***
	AccesoBIE 725114 725115 725116 725117 725118 725119 725120 725121 725122 725123 725124 725125 725126 725127 725128 725129 725130 725131 725132 725133 725134 725135, ///
		nombres(ConsPriv_T ConsPriv_11 ConsPriv_21 ConsPriv_22 ConsPriv_23 ConsPriv_31_33 ConsPriv_43 ConsPriv_46 ConsPriv_48_49 ConsPriv_51 ConsPriv_52 ConsPriv_53 ConsPriv_54 ConsPriv_55 ConsPriv_56 ConsPriv_61 ConsPriv_62 ConsPriv_71 ConsPriv_72 ConsPriv_81 ConsPriv_93 ConsPriv_P721)

	** 8.2 Label variables **
	label var ConsPriv_T   "Gastos de consumo privado de bienes y servicios - Total"
	label var ConsPriv_11  "11 Agricultura, cría y explotación de animales, aprovechamiento forestal, pesca y caza"
	label var ConsPriv_21  "21 Minería"
	label var ConsPriv_22  "22 Generación, transmisión, distribución y comercialización de energía eléctrica, suministro de agua y de gas natural por ductos"
	label var ConsPriv_23  "23 Construcción"
	label var ConsPriv_31_33 "31-33 Industrias manufactureras"
	label var ConsPriv_43  "43 Comercio al por mayor"
	label var ConsPriv_46  "46 Comercio al por menor"
	label var ConsPriv_48_49 "48-49 Transportes, correos y almacenamiento"
	label var ConsPriv_51  "51 Información en medios masivos"
	label var ConsPriv_52  "52 Servicios financieros y de seguros"
	label var ConsPriv_53  "53 Servicios inmobiliarios y de alquiler de bienes muebles e intangibles"
	label var ConsPriv_54  "54 Servicios profesionales, científicos y técnicos"
	label var ConsPriv_55  "55 Corporativos"
	label var ConsPriv_56  "56 Servicios de apoyo a los negocios y manejo de residuos, y servicios de remediación"
	label var ConsPriv_61  "61 Servicios educativos"
	label var ConsPriv_62  "62 Servicios de salud y de asistencia social"
	label var ConsPriv_71  "71 Servicios de esparcimiento culturales y deportivos, y otros servicios recreativos"
	label var ConsPriv_72  "72 Servicios de alojamiento temporal y de preparación de alimentos y bebidas"
	label var ConsPriv_81  "81 Otros servicios excepto actividades gubernamentales"
	label var ConsPriv_93  "93 Actividades legislativas, gubernamentales, de impartición de justicia y de organismos internacionales y extraterritoriales"
	label var ConsPriv_P721 "P.721 Compras directas en el exterior por residentes:"	

	** 8.3 Dar formato a variables **
	foreach k of varlist ConsPriv_T - ConsPriv_P721 {
		replace `k' = `k'*1000000
		replace `k' = 0 if `k' == .
	}

	** 8.5 Guardar **
	compress
	save "${SIMROOT}/raw/temp/SecExt.dta", replace

	**/
	**# 9. Ingreso mixto bruto
	***
	* Tabulados CSI: se reutilizan si existen, salvo con update. *
	capture confirm file "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx"
	if _rc != 0 | "`update'" == "update" {
		cd "${SIMROOT}/raw/temp/SCN/"
		unzipfile "https://www.inegi.org.mx/contenidos/programas/si/2018/tabulados/ori/tabulados_CSI.zip", replace
	}

	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B60:AS60) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' IngMixto_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long IngMixto_, i(id) j(anio) string
	rename IngMixto_ IngMixto

	replace IngMixto = IngMixto*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace

	order anio
	format IngMixto %20.0fc
	
	save "${SIMROOT}/raw/temp/IngMixto.dta", replace


	***
	**# 10. Cuotas a la seguridad social imputada
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B41:AS41) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' SSImputada_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long SSImputada_, i(id) j(anio) string
	rename SSImputada_ SSImputada

	replace SSImputada = SSImputada*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format SSImputada %20.0fc

	save "${SIMROOT}/raw/temp/SSImputada.dta", replace


	***
	**# 11. Subsidios a los productos, producci{c o'}n e importaciones
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B54:AS54) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' SubProductos_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long SubProductos_, i(id) j(anio) string
	rename SubProductos_ SubProductos

	replace SubProductos = SubProductos*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format SubProductos %20.0fc

	save "${SIMROOT}/raw/temp/SubProductos.dta", replace


	***
	**# 12. Otros subsidios a la producci{c o'}n
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B58:AS58) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' SubProduccion_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long SubProduccion_, i(id) j(anio) string
	rename SubProduccion_ SubProduccion

	replace SubProduccion = SubProduccion*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format SubProduccion %20.0fc

	save "${SIMROOT}/raw/temp/SubProduccion.dta", replace


	***
	**# 13. Depreciaci{c o'}n del ingreso mixto
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B62:AS62) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' DepMix_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long DepMix_, i(id) j(anio) string
	rename DepMix_ DepMix

	replace DepMix = DepMix*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format DepMix %20.0fc

	save "${SIMROOT}/raw/temp/DepMix.dta", replace


	***
	**# 14. Excedente bruto de operaci{c o'}n No Financiero
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_106.xlsx", cellrange(B59:AS59) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExBOpNoFin_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExBOpNoFin_, i(id) j(anio) string
	rename ExBOpNoFin_ ExBOpNoFin

	replace ExBOpNoFin = ExBOpNoFin*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExBOpNoFin %20.0fc

	save "${SIMROOT}/raw/temp/ExBOpNoFin.dta", replace


	***
	**# 15. Excedente bruto de operaci{c o'}n Financiero
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_109.xlsx", cellrange(B59:AS59) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExBOpFin_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExBOpFin_, i(id) j(anio) string
	rename ExBOpFin_ ExBOpFin

	replace ExBOpFin = ExBOpFin*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExBOpFin %20.0fc

	save "${SIMROOT}/raw/temp/ExBOpFin.dta", replace


	***
	**# 16. Excedente bruto de operaci{c o'}n ISFLSH
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_118.xlsx", cellrange(B59:AS59) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExBOpISFLSH_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExBOpISFLSH_, i(id) j(anio) string
	rename ExBOpISFLSH_ ExBOpISFLSH

	replace ExBOpISFLSH = ExBOpISFLSH*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExBOpISFLSH %20.0fc

	save "${SIMROOT}/raw/temp/ExBOpISFLSH.dta", replace


	***
	**# 17. Excedente bruto de operaci{c o'}n Hogares
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_115.xlsx", cellrange(B59:AS59) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExBOpHog_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExBOpHog_, i(id) j(anio) string
	rename ExBOpHog_ ExBOpHog

	replace ExBOpHog = ExBOpHog*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExBOpHog %20.0fc

	save "${SIMROOT}/raw/temp/ExBOpHog.dta", replace


	***
	**# 18. Excedente bruto de operaci{c o'}n Gobierno
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_112.xlsx", cellrange(B59:AS59) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExBOpGob_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExBOpGob_, i(id) j(anio) string
	rename ExBOpGob_ ExBOpGob

	replace ExBOpGob = ExBOpGob*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExBOpGob %20.0fc

	save "${SIMROOT}/raw/temp/ExBOpGob.dta", replace


	***
	**# 19. Excedente neto de operaci{c o'}n No Financiero
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_106.xlsx", cellrange(B63:AS63) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExNOpNoFin_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExNOpNoFin_, i(id) j(anio) string
	rename ExNOpNoFin_ ExNOpNoFin

	replace ExNOpNoFin = ExNOpNoFin*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExNOpNoFin %20.0fc

	save "${SIMROOT}/raw/temp/ExNOpNoFin.dta", replace


	***
	**# 20. Excedente neto de operaci{c o'}n Financiero
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_109.xlsx", cellrange(B63:AS63) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExNOpFin_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExNOpFin_, i(id) j(anio) string
	rename ExNOpFin_ ExNOpFin

	replace ExNOpFin = ExNOpFin*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExNOpFin %20.0fc

	save "${SIMROOT}/raw/temp/ExNOpFin.dta", replace


	***
	**# 21. Excedente neto de operaci{c o'}n ISFLSH
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_118.xlsx", cellrange(B63:AS63) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExNOpISFLSH_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExNOpISFLSH_, i(id) j(anio) string
	rename ExNOpISFLSH_ ExNOpISFLSH

	replace ExNOpISFLSH = ExNOpISFLSH*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExNOpISFLSH %20.0fc

	save "${SIMROOT}/raw/temp/ExNOpISFLSH.dta", replace


	***
	**# 22. Excedente neto de operaci{c o'}n Hogares
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_115.xlsx", cellrange(B63:AS63) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExNOpHog_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExNOpHog_, i(id) j(anio) string
	rename ExNOpHog_ ExNOpHog

	replace ExNOpHog = ExNOpHog*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExNOpHog %20.0fc

	save "${SIMROOT}/raw/temp/ExNOpHog.dta", replace


	***
	**# 23. Excedente neto de operaci{c o'}n Gobierno
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_112.xlsx", cellrange(B63:AS63) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' ExNOpGob_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long ExNOpGob_, i(id) j(anio) string
	rename ExNOpGob_ ExNOpGob

	replace ExNOpGob = ExNOpGob*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format ExNOpGob %20.0fc

	save "${SIMROOT}/raw/temp/ExNOpGob.dta", replace


	***
	**# 24. Ahorro bruto
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B170:AS170) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' AhorroB_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long AhorroB_, i(id) j(anio) string
	rename AhorroB_ AhorroB

	replace AhorroB = AhorroB*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format AhorroB %20.0fc

	save "${SIMROOT}/raw/temp/AhorroB.dta", replace


	***
	**# 25. Ingreso disponible bruto
	***
	import excel using "${SIMROOT}/raw/temp/SCN/CSI_103.xlsx", cellrange(B152:AS152) clear
	local anio = 2003
	local dos = 1
	foreach k of varlist _all {
		if `dos' == 2 {
			drop `k'
			local dos = 1
			continue
		}
		rename `k' IngDisp_`anio'
		local ++anio
		local ++dos
	}

	g id = _n
	reshape long IngDisp_, i(id) j(anio) string
	rename IngDisp_ IngDisp

	replace IngDisp = IngDisp*1000000
	replace anio = substr(anio,1,4)
	destring anio, replace


	order anio
	format IngDisp %20.0fc

	save "${SIMROOT}/raw/temp/IngDisp.dta", replace


	***
	**# 25b. Sector hogares S.14 (NTA-1): B.8b, B.8n, P.3 y P.4 de CSI_115 -> raw/temp/HogaresS14.dta
	***
	capture noisily SCNHogaresS14
	local hogS14 = _rc


	***
	**# 26. Merge bases
	***
	use "${SIMROOT}/raw/temp/GenIng.dta", clear
	merge 1:1 anio using "${SIMROOT}/raw/temp/ProdBru.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/IngNacDis.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ConHog.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/GastPriv.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/GovCons.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/PIBAE1.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/PIBAE2.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/PIBAE3.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/PIBAE4.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/PIBAE5.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/SecExt.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/IngMixto.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/SSImputada.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/SubProductos.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/SubProduccion.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/DepMix.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExBOpNoFin.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExBOpFin.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExBOpISFLSH.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExBOpHog.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExBOpGob.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExNOpNoFin.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExNOpFin.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExNOpISFLSH.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExNOpHog.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/ExNOpGob.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/AhorroB.dta", nogen
	merge 1:1 anio using "${SIMROOT}/raw/temp/IngDisp.dta", nogen
	if `hogS14' == 0 {
		merge 1:1 anio using "${SIMROOT}/raw/temp/HogaresS14.dta", nogen
		SCNSectores vars
		order AhorroHogB AhorroHogN ConHogS14 ConEfecHogS14 ContribSocHog ContribComplHog CuotasHogS14 ImpProductosS1 SubProductosS1 ImpNetosProdS1 AjustePensHog PrestSocHog OtrasTransfHog ExNOpHogS14 MixNHogS14 RentaPropHogR RentaPropHogU YAHogS14 D1HogS14 D442Hog D422Hog RemesasHogS14 ImpIngHog OtrasTransfHogR OtrasTransfHogU B5nNoFin B5nFin B5nGob B5nISFLSH ImpProdGobR SubGobR RentaPropGobR RentaPropGobU RemRowU RentaPropRowU RentaPropRowR PIBCSI CapFijCSI B5nS1 RowPrimNeto D51HogS14 D51NoFin D51Fin ConISFLSH CuotasGobR CuotasFinR CuotasNoFinR CuotasISFLSHR B2nNoFin B2nFin `scn_sectores_vars', before(IngDisp)
	}
	* v8.15.2: la serie NO se corta: el asset trae la serie completa (los periodos posteriores al año de referencia llevan la etiqueta
	* INEGI, «2025 p1»). Las anclas usan anioenigh (Households, NTA, Expenditure llaman SCN, anio(anioenigh)); el pastcast de SCN §1.2
	* parte del ultimo año congelado (scn-celdas.md). Series bajadas en caliente (solo con rawwip): FLAG. *
	global SCN_SOLO_ASSET ""
	if "$SCN_CALIENTE" != "" {
		local ncal : word count $SCN_CALIENTE
		noisily _log aviso, tipo(FLAG) texto("UpdateSCN rawwip: `ncal' serie(s) sin asset congelado en raw/SCN/bie/, descargadas en caliente; sello amarillo") ref("runbook §9: refrescar-scn.sh --congelar") rojo
		global SCN_CONGELADO_SELLO "amarillo"
		global scn_sello "amarillo"
	}
	merge 1:1 (anio) using "${SIMROOT}/master/Poblaciontot.dta", nogen //keep(matched)
	
	drop periodo
	order anio
	sort anio
	tsset anio
	capture mkdir "${SIMROOT}/master/"
	save "${SIMROOT}/master/SCN.dta", replace
end


program define SCNHogaresS14
* NTA-1 (2026-10-27). Lee del tabulado S.14 Hogares (CSI_115.xlsx, cuenta II.4 utilización del
* ingreso) cuatro filas: 170 B.8b Ahorro bruto, 171 B.8n Ahorro neto, 166 P.3 Gastos de consumo
* final, 176 P.4 Consumo final efectivo. Misma mecánica que §17/§22 (columnas U/A por año, se
* descartan las R/P). Antes de usar cada fila comprueba su rótulo (columna A) y que la última
* columna de años sea la que se asume (2003 + k); si algo no cuadra, exit 459 con FLAG: el que
* llama no define los escalares. Verificación interna: P.4 - P.3 debe ser igual a D.63 (fila 157,
* columna R/P del último año); si difiere, FLAG (no se fuerza). Guarda raw/temp/HogaresS14.dta.
* NTA-1b (2026-10-27): el lector se generaliza a <cuadro> <fila> <variable> <código> <lado> (U = columna
* U/A, R = columna R/P del año) y se agregan, de CSI_115 (S.14): 117 D.61 contribuciones sociales netas (U/A)
* y 127 D.614 contribuciones complementarias (U/A) -> CuotasHogS14 = D.61 − D.614.
	local specs `""CSI_115 170 AhorroHogB B.8b U" "CSI_115 171 AhorroHogN B.8n U" "CSI_115 166 ConHogS14 P.3 U" "CSI_115 176 ConEfecHogS14 P.4 U""'
	local specs `"`specs' "CSI_115 117 ContribSocHog D.61 U" "CSI_115 127 ContribComplHog D.614 U""'
	local specs `"`specs' "CSI_103 25 ImpProductosS1 D.21 R" "CSI_103 26 SubProductosS1 D.31 R""'
	local specs `"`specs' "CSI_115 169 AjustePensHog D.8 R" "CSI_115 131 PrestSocHog D.62 R" "CSI_115 151 OtrasTransfHog D.759 R""'
	local specs `"`specs' "CSI_115 69 ExNOpHogS14 B.2n R" "CSI_115 70 MixNHogS14 B.3n R" "CSI_115 95 RentaPropHogR D.4 R" "CSI_115 95 RentaPropHogU D.4 U""'
* v8.15b (CUAD-0 firma B.11/B.13; sesion v8.15b E1/E3): D.1 y D.442 de S.14 (anclas de ing_subor y del circuito D.614/D.442), D.752 (remesas
* recibidas, informativo), D.5 y D.7 de S.14 (descomposicion de la brecha de S en NTA.do), y las filas de sector de la identidad
* PIB = YL + YA + B.5n S.11 + S.12 + B.5n S.13 + B.5n S.15 + CCF + renta primaria neta pagada al exterior + vintage BIE−CSI
* (CONC-1 §4.3): B.5n de CSI_106/109/112/118 (f.110 U/A), D.2 y D.3 recibidos por S.13 y su D.4 (CSI_112 f.80, 89, 95), D.1 y D.4 del resto
* del mundo (CSI_121 f.71, 95: U/A = pagado por el mundo a residentes, R/P = recibido por el mundo), y B.1b, P.51c y B.5n de S.1 (CSI_103). *
	local specs `"`specs' "CSI_115 71 D1HogS14 D.1 R" "CSI_115 103 D442Hog D.442 R" "CSI_115 99 D422Hog D.422 R" "CSI_115 150 RemesasHogS14 D.752 R" "CSI_115 114 ImpIngHog D.5 U" "CSI_115 139 OtrasTransfHogR D.7 R" "CSI_115 139 OtrasTransfHogU D.7 U""'
	local specs `"`specs' "CSI_106 110 B5nNoFin B.5n U" "CSI_109 110 B5nFin B.5n U" "CSI_112 110 B5nGob B.5n U" "CSI_118 110 B5nISFLSH B.5n U""'
	local specs `"`specs' "CSI_112 80 ImpProdGobR D.2 R" "CSI_112 89 SubGobR D.3 R" "CSI_112 95 RentaPropGobR D.4 R" "CSI_112 95 RentaPropGobU D.4 U""'
	local specs `"`specs' "CSI_121 71 RemRowU D.1 U" "CSI_121 95 RentaPropRowU D.4 U" "CSI_121 95 RentaPropRowR D.4 R""'
	local specs `"`specs' "CSI_103 27 PIBCSI B.1b U" "CSI_103 28 CapFijCSI P.51c U" "CSI_103 110 B5nS1 B.5n U""'
* 8.16b (CUAD-1 firma; Cuadratura II): D.51 pagado por S.14 (ancla de ISR asalariados + PF en NTA) y por S.11 y S.12 (ancla de ISR PM), P.3 de
* las ISFLSH (fila de sector del consumo con consumo_ancla = p3_s14) y D.61 RECIBIDO por cada sector (f.117 R/P: S.13, S.12, S.11, S.15; cuotas_por_sector). *
	local specs `"`specs' "CSI_115 115 D51HogS14 D.51 U" "CSI_106 115 D51NoFin D.51 U" "CSI_109 115 D51Fin D.51 U" "CSI_118 166 ConISFLSH P.3 U""'
	local specs `"`specs' "CSI_112 117 CuotasGobR D.61 R" "CSI_109 117 CuotasFinR D.61 R" "CSI_106 117 CuotasNoFinR D.61 R" "CSI_118 117 CuotasISFLSHR D.61 R""'
* 8.16b (firma, decision 7 corregida por Ricardo 2026-11-08): excedente neto de operacion de S.11 y S.12 (f.63 U/A), denominador de ISRPMTE *
	local specs `"`specs' "CSI_106 63 B2nNoFin B.2n U" "CSI_109 63 B2nFin B.2n U""'
* 8.17 (CUAD-2 §6.4; firma CUAD-1-2 §A 16, 19-23 y §B 17-18): celdas por sector del Sankey de la economia completa (hub = INBD): B.6n, B.8n, B.9,
* D.5, D.62, D.7 y sus componentes (D.71, D.72, D.73, D.74, D.751, D.752, D.759), D.8, D.63, P.3, P.32, P.5n de S.1, S.11, S.12, S.13, S.14, S.15 y
* D.7, B.11, B.12, B.9 de S.2; D.41 y D.45 del gobierno; D.59 de los hogares. El lector SCNSectores guarda la lista (specs, nombres y etiquetas). *
	SCNSectores specs
	local specs `"`specs' `scn_sectores_specs'"'
	noisily SCNCongelado, copiar
	local dir "${SIMROOT}/raw/temp/SCN"
	foreach cuadro in CSI_115 CSI_103 CSI_106 CSI_109 CSI_112 CSI_118 CSI_121 {
		local f "`dir'/`cuadro'.xlsx"
		capture confirm file "`f'"
		if _rc != 0 {
			noisily _log aviso, tipo(FLAG) texto("SCNHogaresS14: no existe `f'") rojo
			exit 459
		}
		* Encabezado de años: la última columna U/A (AR) debe ser el último año de la serie y la fila 7 debe
		* empezar con U/A (en CSI_100 el orden es R/P, U/A: no se usa aquí) *
		import excel using "`f'", cellrange(A5:AS5) clear
		capture confirm string variable AR
		if _rc == 0 local ultimo = trim(AR[1])
		else local ultimo = string(AR[1])
		local esperado = 2003 + (c(k) - 1)/2 - 1
		if "`ultimo'" != "`esperado'" {
			noisily _log aviso, tipo(FLAG) texto("SCNHogaresS14: en `cuadro' la última columna de años es `ultimo' y se esperaba `esperado'; no se leen las series S.14") rojo
			exit 459
		}
		import excel using "`f'", cellrange(A7:B7) clear
		if strpos(trim(B[1]), "U/A") != 1 {
			noisily _log aviso, tipo(FLAG) texto("SCNHogaresS14: en `cuadro' la primera columna de cada año no es U/A; no se leen las series S.14") rojo
			exit 459
		}
	}

	tempfile acc
	local first = 1
	foreach spec of local specs {
		gettoken cuadro spec : spec
		gettoken fila spec : spec
		gettoken var spec : spec
		gettoken cod spec : spec
		local lado = trim("`spec'")
		import excel using "`dir'/`cuadro'.xlsx", cellrange(A`fila':AS`fila') clear
		local rotulo = trim(A[1])
		if strpos("`rotulo'", "`cod' ") != 1 {
			noisily _log aviso, tipo(FLAG) texto(`"SCNHogaresS14: la fila `fila' de `cuadro' dice "`rotulo'" y se esperaba `cod'; no se leen las series S.14"') rojo
			exit 459
		}
		drop A
		local anio = 2003
		local col = 1
		foreach k of varlist _all {
			if ("`lado'" == "U" & `col' == 2) | ("`lado'" == "R" & `col' == 1) {
				drop `k'
			}
			else {
				capture confirm string variable `k'
				if _rc == 0 destring `k', replace force
				rename `k' `var'_`anio'
			}
			if `col' == 2 {
				local ++anio
				local col = 1
			}
			else local col = 2
		}
		g id = _n
		* 8.17.2: sin eco del reshape (lineas «(j = 2003 …)» de 115 columnas rompian prueba-log-ancho.sh en la primera corrida que relee las series) *
		quietly reshape long `var'_, i(id) j(anio) string
		rename `var'_ `var'
		replace `var' = `var'*1000000
		replace anio = substr(anio,1,4)
		destring anio, replace
		drop id
		order anio
		format `var' %20.0fc
		if `first' == 0 {
			merge 1:1 anio using `acc', nogen
		}
		save `acc', replace
		local first = 0
	}

	* Verificación: P.4 - P.3 = D.63 (fila 157, columna R/P del último año) *
	import excel using "`dir'/CSI_115.xlsx", cellrange(A157:AS157) clear
	local rotulo = trim(A[1])
	local d63 = .
	if strpos("`rotulo'", "D.63 ") == 1 {
		capture confirm string variable AS
		if _rc == 0 destring AS, replace force
		local d63 = AS[1]*1000000
	}
	use `acc', clear
	sort anio
	label var AhorroHogB "Ahorro bruto de los hogares (S.14 B.8b)"
	label var AhorroHogN "Ahorro neto de los hogares (S.14 B.8n)"
	label var ConHogS14 "Gasto de consumo final de los hogares (S.14 P.3)"
	label var ConEfecHogS14 "Consumo final efectivo de los hogares (S.14 P.4)"
	label var ContribSocHog "Contribuciones sociales netas pagadas por los hogares (S.14 D.61)"
	label var ContribComplHog "Contribuciones sociales complementarias de los hogares (S.14 D.614)"
	g double CuotasHogS14 = ContribSocHog - ContribComplHog
	format CuotasHogS14 %20.0fc
	label var CuotasHogS14 "Cuotas pagadas por los hogares a los sistemas (S.14 D.61 - D.614)"
	* D.21 y D.31 de la economía total (CSI_103, cuenta I de producción, filas 25 y 26, columna R/P): el tabulado
	* trae los subsidios con signo negativo ("D.3 - Subsidios (-)"); se toma el valor absoluto para restar *
	label var ImpProductosS1 "Impuestos sobre los productos, economía total (S.1 D.21)"
	label var SubProductosS1 "Subsidios a los productos, economía total (S.1 D.31; signo del tabulado)"
	g double ImpNetosProdS1 = ImpProductosS1 - abs(SubProductosS1)
	format ImpNetosProdS1 %20.0fc
	label var ImpNetosProdS1 "Impuestos netos a los productos, economía total (S.1 D.21 - D.31)"
	label var AjustePensHog "Ajuste por cambio en los derechos de pensiones de los hogares (S.14 D.8, cuenta II.4.1 fila 169, R/P)"
	label var PrestSocHog "Prestaciones sociales distintas de las transferencias en especie recibidas por los hogares (S.14 D.62, fila 131, R/P)"
	label var OtrasTransfHog "Otras transferencias corrientes diversas recibidas por los hogares (S.14 D.759, fila 151, R/P)"
	* NTA-1c: ingreso de activos del sector hogares = B.2n (excedente neto, vivienda; cuenta II.1.2 fila 69 R/P) + 1/3 de B.3n
	* (ingreso mixto neto, fila 70 R/P; la convención NTA) + D.4 renta de la propiedad recibida menos pagada (fila 95, R/P − U/A) *
	label var ExNOpHogS14 "Excedente neto de operación de los hogares (S.14 B.2n, fila 69, R/P)"
	label var MixNHogS14 "Ingreso mixto neto de los hogares (S.14 B.3n, fila 70, R/P)"
	label var RentaPropHogR "Renta de la propiedad recibida por los hogares (S.14 D.4, fila 95, R/P)"
	label var RentaPropHogU "Renta de la propiedad pagada por los hogares (S.14 D.4, fila 95, U/A)"
	g double YAHogS14 = ExNOpHogS14 + MixNHogS14/3 + RentaPropHogR - RentaPropHogU
	format YAHogS14 %20.0fc
	label var YAHogS14 "Ingreso de activos NTA del sector hogares (S.14 B.2n + 1/3 B.3n + D.4 neto)"
	* v8.15b: etiquetas de las celdas de sector y renta primaria neta pagada al exterior (D.4 recibida por el mundo − D.4 pagada por el mundo −
	* D.1 pagada por el mundo a residentes): PIB − INB = RowPrimNeto (SNA 2008 §7.21) *
	label var D1HogS14 "Remuneracion de los asalariados recibida por los hogares (S.14 D.1, fila 71, R/P; incluye la del exterior)"
	label var D442Hog "Renta de inversion a pagar sobre derechos de pension recibida por los hogares (S.14 D.442, fila 103, R/P)"
	* 8.17.2 (CUAD-3 §4.0, decision 2): D.422 retiros de los ingresos de cuasisociedades recibidos por los hogares (dentro de D.42 y de D.4 f.95):
	* con ing_mixto_ancla = b3n_d422 suma a la celda de ing_mixto (B.3n + D.422, del Castillo 2023 cuadro 69) y sale de la celda D.4 de ing_capital *
	label var D422Hog "Retiros de los ingresos de cuasi sociedades recibidos por los hogares (S.14 D.422, fila 99, R/P)"
	label var RemesasHogS14 "Transferencias corrientes entre hogares residentes y no residentes recibidas (S.14 D.752, fila 150, R/P)"
	label var ImpIngHog "Impuestos corrientes sobre el ingreso y la riqueza pagados por los hogares (S.14 D.5, fila 114, U/A)"
	label var OtrasTransfHogR "Otras transferencias corrientes recibidas por los hogares (S.14 D.7, fila 139, R/P)"
	label var OtrasTransfHogU "Otras transferencias corrientes pagadas por los hogares (S.14 D.7, fila 139, U/A)"
	label var B5nNoFin "Saldo de ingresos primarios neto, sociedades no financieras (S.11 B.5n, fila 110)"
	label var B5nFin "Saldo de ingresos primarios neto, sociedades financieras (S.12 B.5n, fila 110)"
	label var B5nGob "Saldo de ingresos primarios neto, gobierno general (S.13 B.5n, fila 110)"
	label var B5nISFLSH "Saldo de ingresos primarios neto, ISFLSH (S.15 B.5n, fila 110)"
	label var ImpProdGobR "Impuestos sobre la produccion y las importaciones recibidos por el gobierno (S.13 D.2, fila 80, R/P)"
	label var SubGobR "Subsidios pagados por el gobierno, con signo (S.13 D.3, fila 89, R/P)"
	label var RentaPropGobR "Renta de la propiedad recibida por el gobierno (S.13 D.4, fila 95, R/P)"
	label var RentaPropGobU "Renta de la propiedad pagada por el gobierno (S.13 D.4, fila 95, U/A)"
	label var RemRowU "Remuneracion de asalariados pagada por el resto del mundo a residentes (S.2 D.1, fila 71, U/A)"
	label var RentaPropRowU "Renta de la propiedad pagada por el resto del mundo a residentes (S.2 D.4, fila 95, U/A)"
	label var RentaPropRowR "Renta de la propiedad recibida por el resto del mundo de residentes (S.2 D.4, fila 95, R/P)"
	label var PIBCSI "Producto interno bruto, economia total, vintage CSI (S.1 B.1b, fila 27)"
	label var CapFijCSI "Consumo de capital fijo, economia total, vintage CSI (S.1 P.51c, fila 28)"
	label var B5nS1 "Saldo de ingresos primarios neto, economia total (S.1 B.5n, fila 110)"
	label var D51HogS14 "Impuestos sobre el ingreso pagados por los hogares (S.14 D.51, fila 115, U/A)"
	label var D51NoFin "Impuestos sobre el ingreso pagados por las sociedades no financieras (S.11 D.51, fila 115, U/A)"
	label var D51Fin "Impuestos sobre el ingreso pagados por las sociedades financieras (S.12 D.51, fila 115, U/A)"
	label var ConISFLSH "Gasto de consumo final de las ISFLSH (S.15 P.3, fila 166, U/A)"
	label var CuotasGobR "Contribuciones sociales netas recibidas por el gobierno general (S.13 D.61, fila 117, R/P)"
	label var CuotasFinR "Contribuciones sociales netas recibidas por las sociedades financieras (S.12 D.61, fila 117, R/P; incluye D.614)"
	label var CuotasNoFinR "Contribuciones sociales netas recibidas por las sociedades no financieras (S.11 D.61, fila 117, R/P)"
	label var CuotasISFLSHR "Contribuciones sociales netas recibidas por las ISFLSH (S.15 D.61, fila 117, R/P)"
	label var B2nNoFin "Excedente neto de operacion, sociedades no financieras (S.11 B.2n, fila 63, U/A)"
	label var B2nFin "Excedente neto de operacion, sociedades financieras (S.12 B.2n, fila 63, U/A)"
	SCNSectores labels
	g double RowPrimNeto = RentaPropRowR - RentaPropRowU - RemRowU
	format RowPrimNeto %20.0fc
	label var RowPrimNeto "Renta primaria neta pagada al resto del mundo (S.2: D.4 recibida − D.4 pagada − D.1 pagada; PIB − INB)"
	summarize anio, meanonly
	local u = r(max)
	local p4p3 = ConEfecHogS14[_N] - ConHogS14[_N]
	if `d63' != . & reldif(`p4p3', `d63') > 1e-9 {
		noisily _log aviso, tipo(FLAG) texto("SCNHogaresS14: P.4 − P.3 (`u') = `: di %14.3fc `p4p3'/1e9' bn difiere de D.63 = `: di %14.3fc `d63'/1e9' bn") rojo
	}
	noisily _log linea "S.14 hogares `u' (miles de millones): B.8n `: di %12.3fc AhorroHogN[_N]/1e9'; B.8b `: di %12.3fc AhorroHogB[_N]/1e9'; P.4 − P.3 `: di %12.3fc `p4p3'/1e9'; D.61 − D.614 `: di %12.3fc CuotasHogS14[_N]/1e9'"
	save "${SIMROOT}/raw/temp/HogaresS14.dta", replace
end


program define SCNSectores
* 8.17 (CUAD-2 §6.4; sesion 8.17). Lector de las celdas CSI por sector institucional que alimentan el Sankey de la economia completa (NTA.do §7d).
* Una sola lista, tres usos: `SCNSectores specs` agrega las specs "<cuadro> <fila> <variable> <codigo> <lado>" al local `specs' del que llama
* (SCNHogaresS14 las lee con la misma mecanica que las de S.14: rotulo verificado, U/A o R/P del año); `SCNSectores vars` deja la lista de
* variables en el local `scn_sectores_vars' del que llama (orden del dataset, sentinelas de §1.1b, escalares de R.2b); `SCNSectores labels`
* etiqueta las variables; `SCNSectores tabla <obs>` agrega las filas al cuadro de _tabla_anclas. Sectores: S.1 (CSI_103), S.11 (CSI_106),
* S.12 (CSI_109), S.13 (CSI_112), S.14 (CSI_115), S.15 (CSI_118), S.2 (CSI_121). Un codigo por fila, nombre INEGI via 05_scripts/scn-cuentas.csv.
	args que obs
	local L ""
	* cuadro fila variable codigo lado | sector | etiqueta
	local L `"`L' "CSI_103 171 B8nS1 B.8n U|S.1|Ahorro neto, economia total" "CSI_103 153 B6nS1 B.6n U|S.1|Ingreso disponible neto, economia total" "CSI_103 265 B9S1 B.9 U|S.1|Prestamo neto, economia total" "CSI_103 166 P3S1 P.3 U|S.1|Gasto de consumo final, economia total""'
	local L `"`L' "CSI_106 114 D5NoFin D.5 U|S.11|Impuestos corrientes sobre el ingreso pagados por S.11" "CSI_106 131 D62NoFinU D.62 U|S.11|Prestaciones sociales pagadas por S.11" "CSI_106 139 D7NoFinU D.7 U|S.11|Otras transferencias corrientes pagadas por S.11" "CSI_106 139 D7NoFinR D.7 R|S.11|Otras transferencias corrientes recibidas por S.11" "CSI_106 140 D71NoFinU D.71 U|S.11|Primas netas pagadas por S.11" "CSI_106 143 D72NoFinR D.72 R|S.11|Indemnizaciones recibidas por S.11" "CSI_106 149 D751NoFinU D.751 U|S.11|Transferencias a ISFLSH pagadas por S.11" "CSI_106 151 D759NoFinU D.759 U|S.11|Otras transferencias diversas pagadas por S.11" "CSI_106 151 D759NoFinR D.759 R|S.11|Otras transferencias diversas recibidas por S.11" "CSI_106 153 B6nNoFin B.6n U|S.11|Ingreso disponible neto S.11" "CSI_106 171 B8nNoFin B.8n U|S.11|Ahorro neto S.11" "CSI_106 189 P5nNoFin P.5n U|S.11|Formacion neta de capital S.11" "CSI_106 265 B9NoFin B.9 U|S.11|Prestamo neto S.11""'
	local L `"`L' "CSI_109 114 D5Fin D.5 U|S.12|Impuestos corrientes sobre el ingreso pagados por S.12" "CSI_109 131 D62FinU D.62 U|S.12|Prestaciones sociales pagadas por S.12" "CSI_109 139 D7FinU D.7 U|S.12|Otras transferencias corrientes pagadas por S.12" "CSI_109 139 D7FinR D.7 R|S.12|Otras transferencias corrientes recibidas por S.12" "CSI_109 140 D71FinU D.71 U|S.12|Primas netas pagadas por S.12" "CSI_109 140 D71FinR D.71 R|S.12|Primas netas recibidas por S.12" "CSI_109 143 D72FinU D.72 U|S.12|Indemnizaciones pagadas por S.12" "CSI_109 143 D72FinR D.72 R|S.12|Indemnizaciones recibidas por S.12" "CSI_109 149 D751FinU D.751 U|S.12|Transferencias a ISFLSH pagadas por S.12" "CSI_109 151 D759FinU D.759 U|S.12|Otras transferencias diversas pagadas por S.12" "CSI_109 151 D759FinR D.759 R|S.12|Otras transferencias diversas recibidas por S.12" "CSI_109 153 B6nFin B.6n U|S.12|Ingreso disponible neto S.12" "CSI_109 169 D8FinU D.8 U|S.12|Ajuste por derechos de pension pagado por S.12" "CSI_109 171 B8nFin B.8n U|S.12|Ahorro neto S.12" "CSI_109 189 P5nFin P.5n U|S.12|Formacion neta de capital S.12" "CSI_109 265 B9Fin B.9 U|S.12|Prestamo neto S.12""'
	local L `"`L' "CSI_112 96 D41GobU D.41 U|S.13|Intereses pagados por el gobierno general" "CSI_112 105 D45GobR D.45 R|S.13|Renta de recursos naturales recibida por el gobierno" "CSI_112 131 D62GobU D.62 U|S.13|Prestaciones sociales pagadas por S.13" "CSI_112 139 D7GobU D.7 U|S.13|Otras transferencias corrientes pagadas por S.13" "CSI_112 139 D7GobR D.7 R|S.13|Otras transferencias corrientes recibidas por S.13" "CSI_112 140 D71GobU D.71 U|S.13|Primas netas pagadas por S.13" "CSI_112 143 D72GobR D.72 R|S.13|Indemnizaciones recibidas por S.13" "CSI_112 146 D73Gob D.73 U|S.13|Transferencias dentro del gobierno general" "CSI_112 147 D74GobU D.74 U|S.13|Cooperacion internacional pagada por S.13" "CSI_112 149 D751GobU D.751 U|S.13|Transferencias a ISFLSH pagadas por S.13" "CSI_112 151 D759GobU D.759 U|S.13|Otras transferencias diversas pagadas por S.13" "CSI_112 151 D759GobR D.759 R|S.13|Otras transferencias diversas recibidas por S.13" "CSI_112 153 B6nGob B.6n U|S.13|Ingreso disponible neto S.13" "CSI_112 157 D63GobU D.63 U|S.13|Transferencias sociales en especie pagadas por S.13" "CSI_112 166 P3Gob P.3 U|S.13|Gasto de consumo final S.13" "CSI_112 168 P32Gob P.32 U|S.13|Gasto de consumo colectivo S.13" "CSI_112 171 B8nGob B.8n U|S.13|Ahorro neto S.13" "CSI_112 189 P5nGob P.5n U|S.13|Formacion neta de capital S.13" "CSI_112 265 B9Gob B.9 U|S.13|Prestamo neto S.13""'
	local L `"`L' "CSI_115 116 D59Hog D.59 U|S.14|Otros impuestos corrientes pagados por los hogares" "CSI_115 140 D71HogU D.71 U|S.14|Primas netas pagadas por los hogares" "CSI_115 143 D72HogR D.72 R|S.14|Indemnizaciones recibidas por los hogares" "CSI_115 149 D751HogU D.751 U|S.14|Transferencias a ISFLSH pagadas por los hogares" "CSI_115 150 D752HogU D.752 U|S.14|Remesas enviadas por los hogares" "CSI_115 151 D759HogU D.759 U|S.14|Otras transferencias diversas pagadas por los hogares" "CSI_115 153 B6nHog B.6n U|S.14|Ingreso disponible neto S.14" "CSI_115 189 P5nHog P.5n U|S.14|Formacion neta de capital S.14" "CSI_115 265 B9Hog B.9 U|S.14|Prestamo neto S.14""'
	local L `"`L' "CSI_118 131 D62ISFLSHU D.62 U|S.15|Prestaciones sociales pagadas por S.15" "CSI_118 139 D7ISFLSHU D.7 U|S.15|Otras transferencias corrientes pagadas por S.15" "CSI_118 139 D7ISFLSHR D.7 R|S.15|Otras transferencias corrientes recibidas por S.15" "CSI_118 140 D71ISFLSHU D.71 U|S.15|Primas netas pagadas por S.15" "CSI_118 149 D751ISFLSHR D.751 R|S.15|Transferencias a ISFLSH recibidas por S.15" "CSI_118 149 D751ISFLSHU D.751 U|S.15|Transferencias a ISFLSH pagadas por S.15" "CSI_118 153 B6nISFLSH B.6n U|S.15|Ingreso disponible neto S.15" "CSI_118 157 D63ISFLSHU D.63 U|S.15|Transferencias sociales en especie pagadas por S.15" "CSI_118 171 B8nISFLSH B.8n U|S.15|Ahorro neto S.15" "CSI_118 265 B9ISFLSH B.9 U|S.15|Prestamo neto S.15""'
	local L `"`L' "CSI_121 66 B11Row B.11 R|S.2|Saldo exterior en bienes y servicios" "CSI_121 139 D7RowU D.7 U|S.2|Otras transferencias corrientes pagadas por el mundo a residentes" "CSI_121 139 D7RowR D.7 R|S.2|Otras transferencias corrientes recibidas por el mundo de residentes" "CSI_121 172 B12Row B.12 U|S.2|Saldo corriente con el exterior" "CSI_121 265 B9Row B.9 U|S.2|Prestamo neto del resto del mundo""'
	local specs_add ""
	local vars ""
	foreach item of local L {
		gettoken spec rest : item, parse("|")
		gettoken bar rest : rest, parse("|")
		gettoken sector rest : rest, parse("|")
		gettoken bar etiqueta : rest, parse("|")
		local etiqueta = trim(`"`etiqueta'"')
		gettoken cuadro spec2 : spec
		gettoken fila spec2 : spec2
		gettoken var spec2 : spec2
		gettoken cod spec2 : spec2
		local lado = trim("`spec2'")
		if "`que'" == "specs" local specs_add `"`specs_add' "`spec'""'
		local vars "`vars' `var'"
		if "`que'" == "labels" {
			capture confirm variable `var'
			if _rc == 0 label var `var' "`etiqueta' (`sector' `cod', `cuadro' fila `fila', `=cond("`lado'" == "U", "U/A", "R/P")')"
		}
		if "`que'" == "tabla" {
			capture confirm variable `var'
			if _rc == 0 _tabla_anclas add, codigo(`cod') sector(`sector') fuente("`cuadro' · f.`fila' `=cond("`lado'" == "U", "U/A", "R/P")'") valor(`var'[`obs']) variable(`var')
		}
	}
	if "`que'" == "specs" c_local scn_sectores_specs `"`specs_add'"'
	if "`que'" == "vars" c_local scn_sectores_vars "`vars'"
end

program define SCNCongelado, rclass
* v8.15b (E4, 2026-10-31; CUAD-0 §4 bis «congelamiento»): assets congelados del SCN en raw/SCN/ (refrescar-scn.sh --congelar):
* bie/<serie>.csv (periodo,valor; solo años <= año de referencia) y CSI_1xx.xlsx, registrados en 05_scripts/manifest.json bajo
* scn_vintage (sha256, fecha de consulta, etiqueta INEGI, vía). Verifica cada archivo presente contra su sha256; con copiar los deja
* en raw/temp/AccesoBIE/ y raw/temp/SCN/, que es lo que UpdateSCN y SCNHogaresS14 leen (AccesoBIE salta la red cuando el sello
* esta puesto). Un sha distinto es el candado de ensure_asset: aborta (198), salvo con `global rawwip` (avisa). Deja el sello en
* $SCN_CONGELADO_SELLO (verde | amarillo) y el resumen en $SCN_CONGELADO_RES; Households.do lo imprime junto a las anclas S.14.
	syntax [, Copiar]
	global SCN_CONGELADO_ERR ""
	global SCN_CONGELADO_RES ""
	global SCN_CONGELADO_DET ""
	* Asset del manifest (raw/SCN/scn-congelado-2024.zip, refrescar-scn.sh --congelar): en una maquina sin raw/SCN/ se descarga de la
	* Release (ensure_asset, sha256) y se desempaca; si el asset no esta declarado o la Release no lo trae, se sigue sin el (sello amarillo) *
	capture confirm file "${SIMROOT}/raw/SCN/bie/724025.csv"
	if _rc != 0 {
		capture noisily ensure_asset "scn-congelado-2024.zip"
		if _rc == 0 {
			local cwd0 "`c(pwd)'"
			cd "${SIMROOT}/raw/SCN"
			capture noisily unzipfile "scn-congelado-2024.zip", replace
			if _rc != 0 noisily _log aviso, tipo(IMPORTANTE) texto("SCNCongelado: no se pudo desempacar raw/SCN/scn-congelado-2024.zip") rojo
			cd "`cwd0'"
		}
	}
	python: scn_congelado("`copiar'", "$rawwip")
	if "$SCN_CONGELADO_ERR" != "" {
		noisily _log aviso, tipo(IMPORTANTE) texto("SCNCongelado: $SCN_CONGELADO_ERR") rojo
		exit 198
	}
	noisily _log aviso, tipo(Sello) texto("$SCN_CONGELADO_SELLO · SCN congelado en raw/SCN, manifest scn_vintage$SCN_CONGELADO_DET") ref("runbook §9")
	noisily _log aviso, tipo(Nota) texto("$SCN_CONGELADO_RES")
	global scn_sello "$SCN_CONGELADO_SELLO"
	return local sello "$SCN_CONGELADO_SELLO"
end

python:
import hashlib, json, os, shutil
from sfi import Macro

def _sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for ch in iter(lambda: f.read(65536), b''):
            h.update(ch)
    return h.hexdigest()

def scn_congelado(copiar, rawwip):
    root = Macro.getGlobal('SIMROOT')
    mp = os.path.join(root, '05_scripts', 'manifest.json')
    try:
        man = json.load(open(mp, encoding='utf-8'))
    except Exception as e:
        Macro.setGlobal('SCN_CONGELADO_SELLO', 'amarillo')
        Macro.setGlobal('SCN_CONGELADO_RES', f'sin manifest legible ({e}); el motor lee raw/temp/ (descarga en caliente)')
        return
    sv = man.get('scn_vintage')
    Macro.setGlobal('SCN_CONGELADO_ANIO', str((sv or {}).get('anio_referencia') or ''))
    if not sv:
        Macro.setGlobal('SCN_CONGELADO_SELLO', 'amarillo')
        Macro.setGlobal('SCN_CONGELADO_RES', 'manifest sin scn_vintage: nada congelado (refrescar-scn.sh --congelar); el motor lee raw/temp/ (descarga en caliente)')
        return
    ok = falta = 0
    malos = []
    pares = []
    for s, e in (sv.get('bie') or {}).items():
        pares.append((os.path.join(root, e['archivo']), e['sha256'], os.path.join(root, 'raw', 'temp', 'AccesoBIE', f'{s}.csv')))
    for c, e in ((sv.get('csi') or {}).get('cuadros') or {}).items():
        pares.append((os.path.join(root, e['archivo']), e['sha256'], os.path.join(root, 'raw', 'temp', 'SCN', f'{c}.xlsx')))
    for src, sha, dst in pares:
        if not os.path.isfile(src):
            falta += 1
            continue
        if _sha(src) != sha:
            malos.append(os.path.relpath(src, root))
            continue
        ok += 1
        if copiar:
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(src, dst)
    res = f"{ok} archivos verificados por sha256, {falta} ausentes, {len(malos)} con sha distinto; consulta {sv.get('consulta', '?')}"
    Macro.setGlobal('SCN_CONGELADO_DET', f" ({sv.get('series_congeladas', '?')} series + {len((sv.get('csi') or {}).get('cuadros') or {})} cuadros CSI, año de referencia {sv.get('anio_referencia', '?')})")
    if malos:
        msg = 'sha256 distinto al manifest (scn_vintage) en: ' + ', '.join(malos[:5]) + ('…' if len(malos) > 5 else '')
        msg = msg + '. Si no los editaste, borra raw/SCN/ y re-corre refrescar-scn.sh --congelar; si los actualizaste a proposito, declaralo en el manifest (PR de datos).'
        if rawwip:
            print('  AVISO (rawwip): ' + msg)
        else:
            Macro.setGlobal('SCN_CONGELADO_ERR', msg)
            Macro.setGlobal('SCN_CONGELADO_SELLO', 'rojo')
            Macro.setGlobal('SCN_CONGELADO_RES', res)
            return
    sello = 'verde' if (ok and not falta and not malos) else 'amarillo'
    if ok == 0:
        res += '; sin assets en raw/SCN/: el motor lee raw/temp/ (descarga en caliente)'
    Macro.setGlobal('SCN_CONGELADO_SELLO', sello)
    Macro.setGlobal('SCN_CONGELADO_RES', res)
end
