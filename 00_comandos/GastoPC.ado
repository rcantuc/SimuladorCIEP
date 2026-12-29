*! version 8.0 CIEP 03jul2026
* §1 Propósito (procedencia: 00_comandos/GastoPC.sthlp «Descripción»; 03_help/manual-investigador-ciep.md §4.9): `GastoPC` calcula el gasto público per
*   cápita por función (educación, salud, pensiones, energía, infraestructura y otros), distribuyéndolo entre los individuos de la ENIGH según sus
*   características socioeconómicas: el gasto total de cada función se divide entre el número de beneficiarios identificados en la ENIGH, asignando a
*   cada individuo el monto per cápita según su condición (si asiste a la escuela, si tiene seguro médico, si recibe pensión).
* §2 Entradas (procedencia: 00_comandos/GastoPC.sthlp «Descripción»):
*   | Base | Fuente / institución | Vintage usado | Variables clave | Llave única | Sello |
*   | master/PEF.dta (vía PEF, cache de Precache) | SHCP | vintage del asset | montos presupuestados por ramo y función | anio divCIEP | verde |
*   | master/perfiles<anioPE>.dta y master/<anioenigh>/households.dta (ENIGH armonizada) | INEGI vía PerfilesSim / Households | ENIGH anioenigh | alumnos, asegurados, pensionados, población | folioviv foliohog numren | según Households §2 |
*   | PIBDeflactor | INEGI (BIE) | en vivo | deflactor para pesos constantes | anio | amarillo |
* §4 Decisiones: salud_reparto (SIM.do §0.8) = bolsillo (el gasto de cada institución ∝ gasto de bolsillo en salud dentro del hogar) | uso (según la
*   institución donde se atendió cada quien, con el peso por edad y sexo de los registros administrativos: SaludUso.ado). Los totales por
*   institución y los «por derechohabiente» no dependen de este parámetro. Por omisión, uso (decisión de Ricardo, 28-dic-2026); bolsillo sigue
*   como opción.
* §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md filas 9, 10 y 11):
*   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
*   | Pensiones | Pensiones contributivas y no contributivas con perfil por edad y sexo de beneficiarios y de cotizantes | IMSS, ISSSTE, Pensión Bienestar: beneficiarios y monto por edad y sexo; Ley 73/97 |
*   | Salud | Gasto público en salud por edad y sexo (o perfil de uso) y población cubierta por régimen | IMSS, ISSSTE, IMSS-Bienestar: gasto y derechohabiencia; perfil de gasto por edad |
*   | Educación | Matrícula por nivel y edad y gasto público por nivel, nacional y subnacional | SEP matrícula por nivel y edad; gasto por nivel |
program define GastoPC, return
quietly {
	// 0.1 Inicia un temporizador para medir el rendimiento
	timer on 9

	// 0.2 Obtiene el año actual
	local fecha : di %td_CY-N-D  date("$S_DATE", "DMY")
	local aniovp = substr(`"`=trim("`fecha'")'"',1,4)

	// 0.3 Verifica si el escalar aniovp existe y asigna su valor a una macro local
	capture confirm scalar aniovp
	if _rc == 0 {
		local aniovp = scalar(aniovp)
	}

	// 0.4 Verifica si el escalar anioPE existe y asigna su valor a una macro local
	// 0.4.1 Si no existe, asigna el valor de aniovp a la macro local aniope
	capture confirm scalar anioPE
	if _rc == 0 {
		local aniope = scalar(anioPE)
	}
	else {
		local aniope = `aniovp'
	}

	// 0.5 Define los inputs que este script acepta
	// 0.5.1 ANIOvp y ANIOPE son enteros opcionales que por defecto son aniovp y aniope
	syntax [anything] [, ANIOVP(int `aniovp') ANIOpe(int `aniope') EXCEL CACHE PRECACHEar(string)]
	* cache / precachear(dir) (v8.12 fase 2a): §2 (perfiles + households + conteos de
	* población) no depende de ningún input del escenario y cuesta ~2 s por clic.
	* precachear(dir) corre §1-2, guarda la micro y las matrices de conteos en dir/ y
	* termina (lo llama Precache en el batch); cache las lee de users/$idbase/cache/
	* vía _precache_usa (aborta con receta si falta o caducó) y salta §2. §1 (PIB y
	* deflator, que sí dependen de CRECPIB/CRECDEF) corre siempre.
	local matrices_s2 "pobenigh Educacion Salud SaludPer Pension MADRES Resto Energia"
	tokenize `anything'
	local word_count = wordcount("`anything'")

	if  "`anything'" == "" local word_count = 1
	
	// 0.6 Muestra una cadena formateada
	noisily _log modulo "GastoPC  ·  gasto público per cápita `aniope', MXN `aniovp'" ref("runbook §9; /metodo")



	******************************************
	***                                    ***
	**# Sección 1: Cuentas macroeconómicas ***
	***                                    ***
	******************************************
	// Ejecuta el comando PIBDeflactor para el año especificado por aniovp, suprimiendo la salida gráfica y otros tipos de salida
	PIBDeflactor, aniovp(`aniovp') nographs nooutput
	keep if anio == `aniope'
	local PIB = pibY[1]
	local deflator = deflator[1]



	*****************************************
	***                                   ***
	**# Sección 2: Información de hogares ***
	***                                   ***
	*****************************************
	// Asigna el año de ENIGH correspondiente al año de referencia
	if `aniope' >= 2024 local anioenigh = 2024
	else if `aniope' >= 2022 & `aniope' < 2024 local anioenigh = 2022
	else if `aniope' >= 2020 & `aniope' < 2022 local anioenigh = 2020
	else if `aniope' >= 2018 & `aniope' < 2020 local anioenigh = 2018
	else if `aniope' >= 2016 & `aniope' < 2018 local anioenigh = 2016
	else if `aniope' >= 2013 & `aniope' < 2016 local anioenigh = 2014
	else if `aniope' >= 2012 & `aniope' < 2013 local anioenigh = 2012
	else if `aniope' >= 2010 & `aniope' < 2012 local anioenigh = 2010
	else if `aniope' >= 2008 & `aniope' < 2010 local anioenigh = 2008

	if "`cache'" == "cache" {
		* v8.12 fase 2a: la base de §2 ya hecha por Precache (misma micro, mismas matrices de conteos)
		_precache_usa GastoPC_base_`aniope'
		local fn_mat `"`r(fn_mat)'"'
		use `"`r(fn)'"', clear
		preserve
		use `"`fn_mat'"', clear
		sort matriz columna
		foreach m of local matrices_s2 {
			tempname `m'
			quietly count if matriz == "`m'"
			matrix ``m'' = J(1, r(N), .)
			local nombres ""
		}
		forvalues k = 1/`=_N' {
			local m = matriz[`k']
			local j = columna[`k']
			matrix ``m''[1, `j'] = valor[`k']	// copia exacta del double guardado
			local nombres_`m' "`nombres_`m'' `=nombre[`k']'"
		}
		foreach m of local matrices_s2 {
			matrix colnames ``m'' = `nombres_`m''
			matrix rownames ``m'' = sum
		}
		restore
		local pens_pam = `Pension'[1,1]
		local pens_imss = `Pension'[1,2]
		local pens_issste = `Pension'[1,3]
		local pens_pemex = `Pension'[1,4]
		local pens_otro = `Pension'[1,5]
	}
	else {
	* (v8.12 fase 2a: §2 completo; sin re-indentar para que el diff sea legible)
	// Carga la base de datos de ENIGH correspondiente al año de referencia
	capture use "${SIMROOT}/master/perfiles`aniope'.dta", clear	
	if _rc != 0 {
		noisily _log aviso, tipo(UPDATE) texto("GastoPC: se crea master/perfiles`aniope'.dta con ENIGH `anioenigh' (PerfilesSim)") ref("runbook §9")
		noisily run `"${SIMROOT}/01_modulos/PerfilesSim.do"' `aniope'
	}
	merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/households.dta", ///
		nogen keepus(asis_esc tipoesc nivel inst_* ing_jubila jubilado ing_PAM formal) update
	capture drop __*

	// Calcula la suma de los factores de ponderación de la base de datos de ENIGH
	tabstat factor, stat(sum) f(%20.0fc) save
	tempname pobenigh
	matrix `pobenigh' = r(StatTotal)

	** 2.1 Alumnos y beneficiarios **
	capture drop alum_*
	if `anioenigh' >= 2024 {
		g alum_basica = asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad <= 15
		g alum_medsup = asis_esc == "1" & tipoesc == "1" & (nivel >= "08" & nivel <= "09")
		g alum_superi = asis_esc == "1" & tipoesc == "1" & (nivel >= "10" & nivel <= "12")
		g alum_posgra = asis_esc == "1" & tipoesc == "1" & (nivel >= "13" & nivel <= "14")
		g alum_adulto = asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad > 15
	}

	if `anioenigh' < 2024 & `anioenigh' >= 2016 {
		g alum_basica = asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad <= 15
		g alum_medsup = asis_esc == "1" & tipoesc == "1" & (nivel >= "08" & nivel <= "09")
		g alum_superi = asis_esc == "1" & tipoesc == "1" & (nivel >= "10" & nivel <= "12")
		g alum_posgra = asis_esc == "1" & tipoesc == "1" & nivel == "13"
		g alum_adulto = asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad > 15
	}

	if `anioenigh' < 2016 {
		g alum_basica = asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "03") & edad <= 15
		g alum_medsup = asis_esc == "1" & tipoesc == "1" & (nivel >= "04" & nivel <= "06")
		g alum_superi = asis_esc == "1" & tipoesc == "1" & (nivel >= "07" & nivel <= "08")
		g alum_posgra = asis_esc == "1" & tipoesc == "1" & nivel == "09"
		g alum_adulto = asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "03") & edad > 15
	}
	g alum_totales = alum_basica != 0 | alum_medsup != 0 | alum_superi != 0 | alum_posgra != 0 | alum_adulto != 0
	g alum_priminf = edad < 3

	tabstat alum_basica alum_medsup alum_superi alum_posgra alum_adulto alum_totales alum_priminf [fw=factor], stat(sum) f(%20.0fc) save
	tempname Educacion
	matrix `Educacion' = r(StatTotal)

	** 2.2 Asegurados y beneficiarios **
	egen gas_tot_SaluT = sum(gas_pc_SaluT), by(folioviv foliohog)
	g gas_prom_SaluT = gas_pc_SaluT/gas_tot_SaluT
	replace gas_prom_SaluT = 0 if gas_prom_SaluT == .
	
	capture drop benef_*
	g benef_ssa = gas_prom_SaluT
	
	g benef_imss = gas_prom_SaluT if inst_1 == "1"
	replace benef_imss = 0 if benef_imss == .
	
	g benef_issste = gas_prom_SaluT if inst_2 == "2"
	replace benef_issste = 0 if benef_issste == .
	
	g benef_isssteEst = gas_prom_SaluT if inst_3 == "3"
	replace benef_isssteEst = 0 if benef_isssteEst == .
	
	g benef_pemex = gas_prom_SaluT if inst_4 == "4"
	replace benef_pemex = 0 if benef_pemex == .
	* TODO(Ricardo): ancla administrativa 602513/1169476 = derechohabientes
	* Pemex / total inst_4 (Pemex+Defensa+Marina) para partir la afiliación
	* ENIGH. FALTA documentar fuente y corte (¿anuario estadístico
	* Pemex/ISSFAM, año?) antes de recalibrar. La misma ancla parte el
	* conteo de personas en 4.5.1/4.6.1.
	replace benef_pemex = benef_pemex*602513/1169476
	
	g benef_issfam = gas_prom_SaluT if inst_4 == "4"
	replace benef_issfam = 0 if benef_issfam == .
	replace benef_issfam = benef_issfam - benef_pemex

	capture confirm variable inst_6	
	if _rc != 0 {
		g benef_otros = gas_prom_SaluT if inst_5 == "5"
		replace benef_otros = 0 if benef_otros == .
	}
	else {
		g benef_otros = gas_prom_SaluT if inst_6 == "6"
		replace benef_otros = 0 if benef_otros == .
	}
	g benef_imssbien = gas_prom_SaluT // inst_5 == "5"
	replace benef_imssbien = 0 if benef_imss != 0 | benef_issste != 0 | benef_pemex != 0 | benef_issfam != 0 | benef_otros != 0

	g benef_invers = gas_prom_SaluT

	* salud_reparto = uso (SIM.do §0.8; decisión de Ricardo, 25-dic-2026): el peso de cada persona sale de la institución donde se atendió
	* (SaludUso.ado). SSa e IMSS-Bienestar comparten peso, y Pemex e ISSFAM también. La inversión va en proporción a lo ya recibido y depende
	* de los presupuestos del escenario: se arma en 4.7. El criterio viaja con la base (char), así el sitio usa el del batch. Sin el global,
	* uso: es el valor por omisión de SIM.do §0.8 desde el 28-dic-2026 (decisión de Ricardo).
	if "$salud_reparto" == "" global salud_reparto "uso"
	if !inlist("$salud_reparto", "bolsillo", "uso") {
		noisily _log aviso, tipo(IMPORTANTE) texto(`"GastoPC: salud_reparto = "$salud_reparto" no es bolsillo | uso"') ref("SIM.do §0.8") rojo
		exit 198
	}
	char _dta[salud_reparto] "$salud_reparto"
	if "$salud_reparto" == "uso" {
		noisily SaludUso, anio(`anioenigh')
		capture drop benef_*
		rename (uso_ssa uso_imss uso_issste uso_pemdef) (benef_ssa benef_imss benef_issste benef_pemex)
		g double benef_imssbien = benef_ssa
		g double benef_issfam = benef_pemex
		g double benef_otros = 0
	}

	tabstat benef_ssa benef_imss benef_issste benef_pemex benef_issfam benef_otros benef_imssbien ///
		[fw=factor], stat(sum) f(%20.0fc) save
	tempname Salud
	matrix `Salud' = r(StatTotal)

	** 2.2.1 Derechohabientes (personas) — v8.2.0 **
	* Conteos de PERSONAS para display/PC/web (los benef_* de arriba son
	* participaciones del gasto en salud del hogar y quedan SOLO como pesos
	* de incidencia). El factor de perfiles ya está proyectado a la población
	* CONAPO del año PE (reescalado ENIGH→CONAPO calculado en la corrida,
	* no hardcodeado). La doble afiliación declarada (~0.7%) se cuenta en
	* AMBAS instituciones, como en los registros administrativos.
	* TODO(Ricardo): inst_3 (ISSSTE estatal, ~2.0M personas) queda DENTRO del
	* residuo IMSS-Bienestar por continuidad metodológica — candidato de
	* refinamiento registrado en bitácora (v8.2.0).
	g der_imss = inst_1 == "1"
	g der_issste = inst_2 == "2"
	g der_pemdef = inst_4 == "4"
	capture confirm variable inst_6
	if _rc != 0 {
		g der_otros = inst_5 == "5"
	}
	else {
		g der_otros = inst_6 == "6"
	}
	g der_imssbien = der_imss == 0 & der_issste == 0 & der_pemdef == 0 & der_otros == 0

	tabstat der_imss der_issste der_pemdef der_otros der_imssbien ///
		[fw=factor], stat(sum) f(%20.0fc) save
	tempname SaludPer
	matrix `SaludPer' = r(StatTotal)
	drop der_imss der_issste der_pemdef der_otros der_imssbien

	** 2.3 Pensionados **
	capture drop pens_*
	g pens_pam = /*ing_PAM != 0 &*/ edad >= 65
	g pens_imss = ing_jubila != 0 & formal == 1 & jubilado == 1
	g pens_issste = ing_jubila != 0 & formal == 2 & jubilado == 1
	g pens_pemex = ing_jubila != 0 & formal == 3 & jubilado == 1
	* TODO(Ricardo): ancla administrativa 110000/181290 = pensionados Pemex /
	* total pensionados con formal==3. FALTA documentar fuente y corte antes
	* de recalibrar.
		replace pens_pemex = pens_pemex*110000/181290
	g pens_otro = ing_jubila != 0 & formal == 3 & jubilado == 1
		replace pens_otro = pens_otro - pens_pemex

	tabstat pens_pam pens_imss pens_issste pens_pemex pens_otro [fw=factor], stat(sum) f(%20.0fc) save
	tempname Pension
	matrix `Pension' = r(StatTotal)

	local pens_pam = `Pension'[1,1]
	local pens_imss = `Pension'[1,2]
	local pens_issste = `Pension'[1,3]
	local pens_pemex = `Pension'[1,4]
	local pens_otro = `Pension'[1,5]

	** 2.4 Personas en discapacidad **
	g discap = 0
	capture replace discap = 0 if disc_camin == "3" | disc_camin == "4" ///
		| disc_ver == "3" | disc_ver == "4" | disc_brazo == "3" | disc_brazo == "4" ///
		| disc_apren == "3" | disc_apren == "4" | disc_oir == "3" | disc_oir == "4" ///
		| disc_vest == "3" | disc_vest == "4" | disc_habla == "3" | disc_habla == "4" ///
		| disc_acti == "3" | disc_acti == "4"
	capture replace discap = 1 if disc_camin == "1" | disc_camin == "2" ///
		| disc_ver == "1" | disc_ver == "2" | disc_brazo == "1" | disc_brazo == "2" ///
		| disc_apren == "1" | disc_apren == "2" | disc_oir == "1" | disc_oir == "2" ///
		| disc_vest == "1" | disc_vest == "2" | disc_habla == "1" | disc_habla == "2" ///
		| disc_acti == "1" | disc_acti == "2"


	** 2.5 Adultos mayores con dependencia ** 
	g mayores_depe = edad >= 65 & discap == 1

	** 2.6 Primera infancia con y sin discapacidad **
	g primi = edad < 6 & discap == 0
	g primi_discap = edad < 6 & discap == 1
	g discap_2 = discap == 1 & edad < 65
	
	** 2.7 Primera infancia de madres trabajadoras **
	g primi2 = edad < 4 | (edad < 6 & discap == 1)
	tabstat primi2 [fw=factor], stat(sum) f(%20.0fc) save
	tempname MADRES
	matrix `MADRES' = r(StatTotal)

	** 2.8 Población potencial cuidados **
	g cuidados_pot = (primi == 1 | discap_2 == 1 | mayores_depe == 1 | primi_discap == 1)
	tabstat cuidados_pot [fw=factor], stat(sum) f(%20.0fc) save
	tempname Resto
	matrix `Resto' = r(StatTotal)

	** 2.9 Población total **
	capture drop pob
	g pob = 1
	tabstat pob [fw=factor], stat(sum) f(%20.0fc) save
	tempname Energia
	matrix `Energia' = r(StatTotal)

	if `"`precachear'"' != "" {
		* v8.12 fase 2a: guardar la micro de §2 y las matrices de conteos (unidades crudas) y salir
		quietly save `"`precachear'/GastoPC_base_`aniope'.dta"', replace
		local nvars = c(k)
		preserve
		clear
		quietly set obs 0
		quietly gen str32 matriz = ""
		quietly gen int columna = .
		quietly gen str32 nombre = ""
		quietly gen double valor = .
		foreach m of local matrices_s2 {
			local kk = colsof(``m'')
			local cn : colnames ``m''
			forvalues j = 1/`kk' {
				local N1 = _N + 1
				quietly set obs `N1'
				quietly replace matriz = "`m'" in `N1'
				quietly replace columna = `j' in `N1'
				quietly replace nombre = "`: word `j' of `cn''" in `N1'
				quietly replace valor = ``m''[1, `j'] in `N1'
			}
		}
		quietly save `"`precachear'/GastoPC_base_`aniope'_mat.dta"', replace
		restore
		return local precache_item "GastoPC_base_`aniope'"
		return local precache_archivo "GastoPC_base_`aniope'.dta"
		return local precache_insumos "master/perfiles`aniope'.dta master/`anioenigh'/households.dta"
		return local precache_nvars "`nvars'"
		exit
	}
	}


	*******************
	***             ***
	**# 3 Educación ***
	***             ***
	*******************
	forvalues tok = 1(1)`word_count' {
		if "``tok''" == "educacion" | "`1'" == "" {

			** 3.1 Primera infancia y cuidados **
			capture confirm scalar iniciaA
			if _rc == 0 {
				local iniciaA = scalar(iniciaA)/100*`PIB'
				local iniciaB = 0
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM == "Cuidados", anio(`aniope') by(desc_pp) min(0) nographs
				local iniciaA = r(expansion_de_la_educaci)
				if `iniciaA' == . {
					local iniciaA = 0
				}
				local iniciaB = r(educacion_inicial_y_ba)
				if `iniciaB' == . {
					local iniciaB = 0
				}
				restore
			}

			** 3.1.1 Scalars **
			escalar mxnpc iniciaAPC = ((`iniciaA' + `iniciaB')/`Educacion'[1,7])/`deflator'
			escalar pctpib iniciaAPIB = (`iniciaA' + `iniciaB')/`PIB'*100
			escalar personas iniciaAPob = `Educacion'[1,7]

			** 3.1.2 Asignación de gasto en variable **
			capture drop Educacion
			_GPCsuma Educacion `"scalar(iniciaAPC)*alum_priminf"'  // v8.12 fase 2b: = g Educacion = ... (apagado) o término acumulado (algebra)


			** 3.2 Básica **
			capture confirm scalar basica
			if _rc == 0 {
				local basica = scalar(basica)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM != "Inversión" & divSIM != "Cuidados", anio(`aniope') by(desc_subfuncion) min(0) rows(3) nographs
				local basica = r(educacion_basica)
				restore
			}

			** 3.2.1 Scalars **
			escalar mxnpc basicaPC = ((`basica')/`Educacion'[1,1])/`deflator'
			escalar pctpib basicaPIB = (`basica')/`PIB'*100
			escalar personas basicaPob = `Educacion'[1,1]

			** 3.2.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(basicaPC)*alum_basica"' `""'


			** 3.3 Media superior **
			capture confirm scalar medsup
			if _rc == 0 {
				local medsup = scalar(medsup)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM != "Inversión" & divSIM != "Cuidados", anio(`aniope') by(desc_subfuncion) min(0) nographs
				local medsup = r(educacion_media_superio)
				restore
			}

			** 3.3.1 Scalars **
			escalar mxnpc medsupPC = ((`medsup')/`Educacion'[1,2])/`deflator'
			escalar pctpib medsupPIB = (`medsup')/`PIB'*100
			escalar personas medsupPob = `Educacion'[1,2]

			** 3.3.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(medsupPC)*alum_medsup"' `""'


			** 3.4 Superior **
			capture confirm scalar superi
			if _rc == 0 {
				local superi = scalar(superi)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM != "Inversión" & divSIM != "Cuidados", anio(`aniope') by(desc_subfuncion) min(0) nographs
				local superi = r(educacion_superior)
				restore
			}

			** 3.4.1 Scalars **
			escalar mxnpc superiPC = ((`superi')/`Educacion'[1,3])/`deflator'
			escalar pctpib superiPIB = (`superi')/`PIB'*100
			escalar personas superiPob = `Educacion'[1,3]

			** 3.4.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(superiPC)*alum_superi"' `""'


			** 3.5 Posgrado **
			capture confirm scalar posgra
			if _rc == 0 {
				local posgra = scalar(posgra)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM != "Inversión" & divSIM != "Cuidados", anio(`aniope') by(desc_subfuncion) min(0) nographs
				local posgra = r(posgrado)
				restore
			}

			** 3.5.1 Scalars **
			escalar mxnpc posgraPC = ((`posgra')/`Educacion'[1,4])/`deflator'
			escalar pctpib posgraPIB = (`posgra')/`PIB'*100
			escalar personas posgraPob = `Educacion'[1,4]

			** 3.5.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(posgraPC)*alum_posgra"' `""'


			** 3.6 Educación para adultos **
			capture confirm scalar eduadu
			if _rc == 0 {
				local eduadu = scalar(eduadu)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM != "Inversión" & divSIM != "Cuidados", anio(`aniope') by(desc_subfuncion) min(0) nographs
				local eduadu = r(educacion_para_adultos)
				restore
			}

			** 3.6.1 Scalars **
			* Denominador = alumnos ADULTOS (col 5), no el total de alumnos (col 6):
			* con col 6 el per capita se multiplicaba solo por alum_adulto y el
			* monto distribuido era ~1% del PEF (2027: 5,862 mill. perdidos;
			* detectado en FiscalGap A, 2026-09-12). *
			escalar mxnpc eduaduPC = ((`eduadu')/`Educacion'[1,5])/`deflator'
			escalar pctpib eduaduPIB = (`eduadu')/`PIB'*100
			escalar personas eduaduPob = `Educacion'[1,5]

			** 3.6.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(eduaduPC)*alum_adulto"' `""'


			** 3.7 Inversión educativa **
			capture confirm scalar invere
			if _rc == 0 {
				local invere = scalar(invere)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM == "Inversión" & divSIM != "Cuidados", anio(`aniope') by(divCIEP) min(0) nographs
				local invere = r(Gasto_neto)
				restore
			}

			** 3.7.1 Scalars **
			escalar mxnpc inverePC = ((`invere')/`Educacion'[1,6])/`deflator'
			escalar pctpib inverePIB = (`invere')/`PIB'*100
			escalar personas inverePob = `Educacion'[1,6]

			** 3.7.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(inverePC)"' `"alum_totales > 0"'


			** 3.8 Otros gastos educativos **
			capture confirm scalar otrose
			if _rc == 0 {
				local cultur = scalar(cultur)/100*`PIB'
				local invest = scalar(invest)/100*`PIB'
				local otrose = scalar(otrose)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Educación" & divSIM != "Inversión" & divSIM != "Cuidados", anio(`aniope') by(desc_subfuncion) min(0) nographs
				local otrose = r(otros_servicios_educativ) + r(funcion_publica)
				local cultur = r(cultura) + r(deporte_y_recreacion)
				local invest = r(desarrollo_tecnologico) + r(investigacion_cientifi) + r(servicios_cientificos_y)
				restore
			}

			** 3.8.1 Scalars **
			escalar mxnpc otrosePC = ((`otrose')/(`Educacion'[1,1]+`Educacion'[1,2]+`Educacion'[1,3]+`Educacion'[1,4]+`Educacion'[1,5]))/`deflator'
			escalar pctpib otrosePIB = (`otrose')/`PIB'*100
			escalar personas otrosePob = `Educacion'[1,6]

			escalar mxnpc culturPC = ((`cultur')/`pobenigh'[1,1])/`deflator'
			escalar pctpib culturPIB = (`cultur')/`PIB'*100
			escalar personas culturPob = `pobenigh'[1,1]

			escalar mxnpc investPC = ((`invest')/`pobenigh'[1,1])/`deflator'
			escalar pctpib investPIB = (`invest')/`PIB'*100
			escalar personas investPob = `pobenigh'[1,1]


			** 3.8.2 Asignación de gasto en variable **
			_GPCsuma Educacion `"scalar(otrosePC)"' `"alum_basica+alum_medsup+alum_superi+alum_posgra+alum_adulto > 0"'
			_GPCsuma Educacion `"scalar(culturPC)"' `""'
			_GPCsuma Educacion `"scalar(investPC)"' `""'
			_GPCcierra Educacion	// v8.12 fase 2b: con algebra, una sola pasada: g Educacion = suma de términos


			** 3.9 Total Educación **
			escalar pctpib educacPIB = scalar(basicaPIB) + scalar(medsupPIB) + scalar(superiPIB) + scalar(posgraPIB) + scalar(eduaduPIB) + scalar(otrosePIB) + scalar(inverePIB) + scalar(iniciaAPIB)
			escalar mxnpc educacPC = (scalar(educacPIB)/100*`PIB'/(`Educacion'[1,1]+`Educacion'[1,2]+`Educacion'[1,3]+`Educacion'[1,4]+`Educacion'[1,5]))/`deflator'
			escalar personas educacPob = `Educacion'[1,6]

			escalar pctpib EducacPIB = scalar(basicaPIB) + scalar(medsupPIB) + scalar(superiPIB) + scalar(posgraPIB) + scalar(eduaduPIB) + scalar(otrosePIB) + scalar(inverePIB) + scalar(iniciaAPIB) + scalar(culturPIB) + scalar(investPIB)
			escalar mxnpc EducacPC = (scalar(EducacPIB)/100*`PIB'/`pobenigh'[1,1])/`deflator'
			escalar personas EducacPob = `pobenigh'[1,1]


			** 3.10 Resultados **
			noisily _log cuadro clear
			noisily _log cuadro col, titulo("Gasto por nivel") flex
			noisily _log cuadro col, titulo("Alumnos") fmt(%13.0fc)
			noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
			noisily _log cuadro col, titulo("MXN `aniovp' per cápita") fmt(%11.0fc)
			noisily _log cuadro fila "Inicial y comunitaria" "scalar(iniciaAPob)" "scalar(iniciaAPIB)" "scalar(iniciaAPC)", sep
			noisily _log cuadro fila "Básica" "scalar(basicaPob)" "scalar(basicaPIB)" "scalar(basicaPC)"
			noisily _log cuadro fila "Media superior" "scalar(medsupPob)" "scalar(medsupPIB)" "scalar(medsupPC)"
			noisily _log cuadro fila "Superior" "scalar(superiPob)" "scalar(superiPIB)" "scalar(superiPC)"
			noisily _log cuadro fila "Posgrado" "scalar(posgraPob)" "scalar(posgraPIB)" "scalar(posgraPC)"
			noisily _log cuadro fila "Para adultos" "scalar(eduaduPob)" "scalar(eduaduPIB)" "scalar(eduaduPC)"
			noisily _log cuadro fila "Otros gastos educativos" "scalar(educacPob)" "scalar(otrosePIB)" "scalar(otrosePC)"
			noisily _log cuadro fila "Inversión en educación" "scalar(educacPob)" "scalar(inverePIB)" "scalar(inverePC)"
			noisily _log cuadro fila "Gasto público en educación" "scalar(educacPob)" "scalar(educacPIB)" "scalar(educacPC)", sep negrita
			noisily _log cuadro fila "Cultura y deportes" "scalar(culturPob)" "scalar(culturPIB)" "scalar(culturPC)", sep
			noisily _log cuadro fila "Ciencia y tecnología" "scalar(investPob)" "scalar(investPIB)" "scalar(investPC)"
			noisily _log cuadro fila "Gasto público total" "scalar(EducacPob)" "scalar(EducacPIB)" "scalar(EducacPC)", sep negrita
			noisily _log cuadro print, titulo("A. Educación: gasto público por nivel, `aniope'") unidad("% del PIB `aniope'; MXN `aniovp' per cápita") ref("runbook §9; /metodo")


			** 3.11 Put excel **
			if "`excel'" == "excel" {
				if `aniope' == 2014 {
					local col "I"
				}
				if `aniope' == 2016 {
					local col "J"
				}
				if `aniope' == 2018 {
					local col "K"
				}
				if `aniope' == 2020 {
					local col "L"
				}
				if `aniope' == 2022 {
					local col "M"
				}
				if `aniope' == 2024 {
					local col "N"
				}
				putexcel set "$export/Deciles.xlsx", modify sheet("Educación")
				putexcel `col'17 = `=scalar(iniciaA)', nformat(number_sep)
				putexcel `col'18 = `=scalar(basica)', nformat(number_sep)
				putexcel `col'19 = `=scalar(medsup)', nformat(number_sep)
				putexcel `col'20 = `=scalar(superi)', nformat(number_sep)
				putexcel `col'21 = `=scalar(posgra)', nformat(number_sep)
				putexcel `col'22 = `=scalar(eduadu)', nformat(number_sep)
				putexcel `col'23 = `=scalar(otrose)', nformat(number_sep)
				putexcel `col'24 = `=scalar(invere)', nformat(number_sep)
				putexcel `col'25 = `=scalar(cultur)', nformat(number_sep)
				putexcel `col'26 = `=scalar(invest)', nformat(number_sep)
				putexcel `col'27 = `=scalar(Educacion)', nformat(number_sep)
			}

			** 3.12 Asignación per cápita en la base de datos de individuos **
			*noisily tabstat Educacion [fw=factor], stat(sum) f(%20.0fc)
		}


		**************/
		***         ***
		**# 4 Salud ***
		***         ***
		***************

		if "``tok''" == "salud" | "`1'" == "" {

			** 4.0 Criterio de reparto: el de la base de §2 (bolsillo si no lo trae) **
			local reparto : char _dta[salud_reparto]
			if "`reparto'" == "" local reparto "bolsillo"
			if "$salud_reparto" != "" & "$salud_reparto" != "`reparto'" {
				noisily _log aviso, tipo(IMPORTANTE) texto("GastoPC: la base se hizo con salud_reparto = `reparto' y la sesión pide $salud_reparto; corre PerfilesSim y Precache") ref("SIM.do §3.3, §5.1b") rojo
				exit 198
			}
			local uso = "`reparto'" == "uso"
			local doble = cond(`uso', "double", "")	// con uso, el relativo no se redondea aunque la sesión esté en float
			foreach k in imssbien ssa imss issste pemex issfam {
				local rel_`k' = cond(`uso', "benef_`k'", "gas_pc_Salu")
			}

			_GPCpropios imssbien ssa imss issste pemex issfam
			local propiosSalud = r(propios)

			** 4.1 IMSS-Bienestar **
			capture confirm scalar imssbien
			if _rc == 0 {
				local imssbien = scalar(imssbien)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(desc_pp) min(0) nographs
				local imssbien0 = r(programa_imss_bienestar)
				if `imssbien0' == . {
					local imssbien0 = r(programa_imss_prospera)
				}
				if `imssbien0' == . {
					local imssbien0 = r(programa_imss_oportunida)
				}
				if `imssbien0' == . {
					PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión" & ramo == 56, anio(`aniope') by(ramo) min(0) nographs
					local imssbien0 = r(Gasto_neto)
				}
				if `imssbien0' == . {
					local imssbien0 = 0
				}
				local segpop0 = r(seguro_popular)
				if `segpop0' == . {
					local segpop0 = r(atencion_a_la_salud_y_m)
				}
				if `segpop0' == . {
					local segpop0 = 0
				}

				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión" & ramo == 12, anio(`aniope') by(desc_pp) min(0) nographs
				local atencINSABI = r(atencion_a_la_salud)
				if `atencINSABI' == . {
					local atencINSABI = r(prestacion_de_servicios)
				}
				if `atencINSABI' == . {
					local atencINSABI = 0
				}
				
				local fortaINSABI = r(fortalecimiento_a_la_ate)
				if `fortaINSABI' == . {
					local fortaINSABI = 0
				}

				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(ramo) min(0) nographs
				local fassa = r(fassa)
				if `fassa' == . {
					local fassa = r(Aportaciones_Federales_p)
				}
				local nosec = r(no_sectorizadas)
				if `nosec' == . {
					local nosec = r(Entidades_No_Sectorizada)
				}
				if `nosec' == . {
					local nosec = 0
				}
				local saludbienestar = r(Bienestar)
				if `saludbienestar' == . {
					local saludbienestar = 0
				}
				local imssbien = `imssbien0'+`fassa'+`fortaINSABI'+`atencINSABI'+`nosec'+`saludbienestar'
				restore
			}

			* 4.1.1 Scalars *
			* v8.2.0: Pob/PC sobre PERSONAS (residuo sin seguridad social);
			* el cociente hogares-equivalentes queda como tempname scalar
			* *PCinc (double exacto, NO local: un local stringifica y mueve
			* el último bit de la incidencia) SOLO para la imputación de
			* incidencia — benef_* intactos. Se dropea tras su único uso
			* para no contaminar scalarlatex.
			escalar mxnpc imssbienPC = ((`imssbien')/`SaludPer'[1,5])/`deflator'
			escalar pctpib imssbienPIB = (`imssbien')/`PIB'*100
			escalar personas imssbienPob = `SaludPer'[1,5]
			tempname imssbienPCinc
			scalar `imssbienPCinc' = ((`imssbien')/`Salud'[1,7])/`deflator'

			* 4.1.2 Asignación de gasto en variable *
			tempvar gas_pc_imssbien
			g `doble' `gas_pc_imssbien' = `rel_imssbien' if benef_imssbien != 0
			replace `gas_pc_imssbien' = 0 if `gas_pc_imssbien' == .
			Distribucion imssbien, relativo(`gas_pc_imssbien') macro(`imssbien')
			replace imssbien = 0 if imssbien == .

			capture drop Salud
			egen equivalenciasSalu = sum(gas_pc_Salu), by(folioviv foliohog)
			egen tot_integ = count(factor), by(folioviv foliohog)
			_GPCsuma Salud `"scalar(`imssbienPCinc')*benef_imssbien"'  // v8.12 fase 2b: = g Salud = ... (apagado) o término acumulado (algebra)
			if "$algebra" == "" & !`uso' scalar drop `imssbienPCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque


			** 4.2 Secretaría de Salud **
			capture confirm scalar ssa
			if _rc == 0 {
				local ssa = scalar(ssa)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(desc_pp) min(0) nographs
				local incorpo = r(regimen_de_incorporaci)
				if `incorpo' == . {
					local incorpo = 0
				}
				local adeusal = r(adeudos_con_el_imss_e_is)
				if `adeusal' == . {
					local adeusal = 0
				}
				local caneros = r(seguridad_social_canero)
				if `caneros' == . {
					local caneros = 0
				}

				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(ramo) min(0) nographs
				local ssa = r(Salud)+`incorpo'+`adeusal'+`caneros'-`fortaINSABI'-`atencINSABI'
				restore
			}

			* 4.2.1 Scalars *
			* v8.2.0: SSa sobre población total (CONAPO del año PE, coherente
			* con Energía/Cultura); incidencia con hogares-equivalentes.
			escalar mxnpc ssaPC = (`ssa'/`pobenigh'[1,1])/`deflator'
			escalar pctpib ssaPIB = (`ssa')/`PIB'*100
			escalar personas ssaPob = `pobenigh'[1,1]
			tempname ssaPCinc
			scalar `ssaPCinc' = (`ssa'/`Salud'[1,1])/`deflator'

			* 4.2.2 Asignación de gasto en variable *
			tempvar gas_pc_ssa
			g `doble' `gas_pc_ssa' = `rel_ssa' if benef_ssa != 0
			replace `gas_pc_ssa' = 0 if `gas_pc_ssa' == .
			Distribucion ssa, relativo(`gas_pc_ssa') macro(`ssa')
			replace ssa = 0 if ssa == .
			_GPCsuma Salud `"scalar(`ssaPCinc')*benef_ssa"' `""'
			if "$algebra" == "" & !`uso' scalar drop `ssaPCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque


			** 4.3 IMSS (salud) **
			capture confirm scalar imss
			if _rc == 0 {
				local imss = scalar(imss)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(ramo) min(0) nographs
				local imss = r(Instituto_Mexicano_del_S)
				restore
			}

			* 4.3.1 Scalars *
			escalar mxnpc imssPC = (`imss'/`SaludPer'[1,1])/`deflator'
			escalar pctpib imssPIB = (`imss')/`PIB'*100
			escalar personas imssPob = `SaludPer'[1,1]
			tempname imssPCinc
			scalar `imssPCinc' = (`imss'/`Salud'[1,2])/`deflator'

			* 4.3.2 Asignación de gasto en variable *	
			tempvar gas_pc_imss
			g `doble' `gas_pc_imss' = `rel_imss' if benef_imss != 0
			replace `gas_pc_imss' = 0 if `gas_pc_imss' == .
			if `uso' {
				* Distribucion acepta abreviaturas: con imssbien en memoria la toma por imss, la borra y reparte con sus valores. Se aparta *
				tempvar aparte
				rename imssbien `aparte'
			}
			Distribucion imss, relativo(`gas_pc_imss') macro(`imss')
			if `uso' rename `aparte' imssbien
			replace imss = 0 if imss == .
			_GPCsuma Salud `"scalar(`imssPCinc')*benef_imss"' `""'
			if "$algebra" == "" & !`uso' scalar drop `imssPCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque


			** 4.4 ISSSTE Federal (salud) **
			capture confirm scalar issste
			if _rc == 0 {
				local issste = scalar(issste)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(ramo) min(0) nographs
				local issste = r(Instituto_de_Seguridad_y)
				restore
			}

			* 4.4.1 Scalars *
			escalar mxnpc issstePC = (`issste'/`SaludPer'[1,2])/`deflator'
			escalar pctpib issstePIB = (`issste')/`PIB'*100
			escalar personas issstePob = `SaludPer'[1,2]
			tempname issstePCinc
			scalar `issstePCinc' = (`issste'/`Salud'[1,3])/`deflator'

			* 4.4.2 Asignación de gasto en variable *	
			tempvar gas_pc_issste
			g `doble' `gas_pc_issste' = `rel_issste' if benef_issste != 0
			replace `gas_pc_issste' = 0 if `gas_pc_issste' == .
			Distribucion issste, relativo(`gas_pc_issste') macro(`issste')
			replace issste = 0 if issste == .
			_GPCsuma Salud `"scalar(`issstePCinc')*benef_issste"' `""'
			if "$algebra" == "" & !`uso' scalar drop `issstePCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque


			** 4.5 Pemex (salud) **
			capture confirm scalar pemex
			if _rc == 0 {
				local pemex = scalar(pemex)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(ramo) min(0) nographs
				local pemex = r(Petroleos_Mexicanos)
				restore
			}

			* 4.5.1 Scalars *
			* Ancla administrativa 602513/1169476: ver TODO en 2.2 (benef_pemex).
			local pemexPer = `SaludPer'[1,3]*602513/1169476
			escalar mxnpc pemexPC = (`pemex'/`pemexPer')/`deflator'
			escalar pctpib pemexPIB = (`pemex')/`PIB'*100
			escalar personas pemexPob = `pemexPer'
			tempname pemexPCinc
			scalar `pemexPCinc' = (`pemex'/`Salud'[1,4])/`deflator'

			* 4.5.2 Asignación de gasto en variable *	
			tempvar gas_pc_pemex
			g `doble' `gas_pc_pemex' = `rel_pemex' if benef_pemex != 0
			replace `gas_pc_pemex' = 0 if `gas_pc_pemex' == .
			Distribucion pemex, relativo(`gas_pc_pemex') macro(`pemex')
			replace pemex = 0 if pemex == .
			_GPCsuma Salud `"scalar(`pemexPCinc')*benef_pemex"' `""'
			if "$algebra" == "" & !`uso' scalar drop `pemexPCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque

			
			** 4.6 ISSFAM (salud) **
			capture confirm scalar issfam
			if _rc == 0 {
				local issfam = scalar(issfam)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM != "Inversión", anio(`aniope') by(ramo) min(0) nographs
				local issfam = r(Defensa_Nacional) + r(Marina)
				local netoSalud = r(Gasto_neto)
				restore
			}

			* 4.6.1 Scalars *
			local issfamPer = `SaludPer'[1,3] - `pemexPer'
			escalar mxnpc issfamPC = (`issfam'/`issfamPer')/`deflator'
			escalar pctpib issfamPIB = (`issfam')/`PIB'*100
			escalar personas issfamPob = `issfamPer'
			tempname issfamPCinc
			scalar `issfamPCinc' = (`issfam'/`Salud'[1,5])/`deflator'

			* 4.6.2 Asignación de gasto en variable *	
			tempvar gas_pc_issfam
			g `doble' `gas_pc_issfam' = `rel_issfam' if benef_issfam != 0
			replace `gas_pc_issfam' = 0 if `gas_pc_issfam' == .
			Distribucion issfam, relativo(`gas_pc_issfam') macro(`issfam')
			replace issfam = 0 if issfam == .

			_GPCsuma Salud `"scalar(`issfamPCinc')*benef_issfam"' `""'
			if "$algebra" == "" & !`uso' scalar drop `issfamPCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque


			** 4.7 Inversión en salud **
			capture confirm scalar invers
			if _rc == 0 {
				local invers = scalar(invers)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Salud" & divSIM == "Inversión", anio(`aniope') by(divCIEP) min(0) nographs
				local invers = r(Gasto_neto)
				restore
			}

			* 4.7.1 Scalars *
			escalar mxnpc inversPC = (`invers'/`pobenigh'[1,1])/`deflator'
			escalar pctpib inversPIB = (`invers')/`PIB'*100
			escalar personas inversPob = `pobenigh'[1,1]
			tempname inversPCinc
			tempvar gas_pc_invers
			if `uso' {
				* salud_reparto = uso: en proporción a lo que cada quien ya recibió de las seis partidas. Es un término más de _GPCsuma, con los
				* mismos escalares *PCinc y benef_*, así que la forma cerrada y la ruta por persona evalúan la misma expresión. *
				local corriente = `imssbien' + `ssa' + `imss' + `issste' + `pemex' + `issfam'
				if `corriente' > 0 scalar `inversPCinc' = `invers'/`corriente'
				else {
					scalar `inversPCinc' = 0
					if `invers' > 0 noisily _log aviso, tipo(FLAG) texto("GastoPC: inversión en salud sin repartir (las demás partidas valen cero)") ref("GastoPC §4.7") rojo
				}
				local recibido ""
				foreach k in imssbien ssa imss issste pemex issfam {
					local recibido `"`recibido'`=cond("`recibido'" == "", "", " + ")'scalar(``k'PCinc')*benef_`k'"'
				}

				* 4.7.2 Asignación de gasto en variable *
				g double `gas_pc_invers' = `recibido'
				if `corriente' > 0 Distribucion invers, relativo(`gas_pc_invers') macro(`invers')
				else g double invers = 0
				_GPCsuma Salud `"scalar(`inversPCinc')*(`recibido')"' `""'
			}
			else {
				scalar `inversPCinc' = (`invers'/`Salud'[1,1])/`deflator'

				* 4.7.2 Asignación de gasto en variable *
				g `gas_pc_invers' = gas_pc_Salu if benef_invers != 0
				replace `gas_pc_invers' = 0 if `gas_pc_invers' == .
				Distribucion invers, relativo(`gas_pc_invers') macro(`invers')
				replace invers = 0 if invers == .
				_GPCsuma Salud `"scalar(`inversPCinc')*benef_invers"' `""'
			}
			_GPCcierra Salud	// v8.12 fase 2b: con algebra, una sola pasada: g Salud = suma de términos
			if "$algebra" == "" {
				scalar drop `inversPCinc'	// v8.12 fase 2b: con algebra el término se evalúa al cerrar el bloque
				if `uso' scalar drop `imssbienPCinc' `ssaPCinc' `imssPCinc' `issstePCinc' `pemexPCinc' `issfamPCinc'
			}


			** 4.8 Total SALUD **
			noisily _GPCexige imssbien ssa imss issste pemex issfam, valores(`imssbien' `ssa' `imss' `issste' `pemex' `issfam') ///
				rubro(Salud) anio(`aniope') total(`=cond(`propiosSalud', 0, 0`netoSalud')')
			escalar pctpib saludPIB = scalar(ssaPIB)+scalar(imssbienPIB)+scalar(imssPIB)+scalar(issstePIB)+scalar(pemexPIB)+scalar(issfamPIB)+scalar(inversPIB)
			escalar mxnpc saludPC = (scalar(saludPIB)/100*`PIB'/`pobenigh'[1,1])/`deflator'
			escalar personas saludPob = `pobenigh'[1,1]


			** 4.9 Resultados **
			noisily _log cuadro clear
			noisily _log cuadro col, titulo("Gasto por institución") flex
			noisily _log cuadro col, titulo("Derechohabientes") fmt(%13.0fc)
			noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
			noisily _log cuadro col, titulo("MXN `aniovp' per cápita") fmt(%11.0fc)
			noisily _log cuadro fila "SSa" "scalar(ssaPob)" "scalar(ssaPIB)" "scalar(ssaPC)", sep
			noisily _log cuadro fila "IMSS-Bienestar" "scalar(imssbienPob)" "scalar(imssbienPIB)" "scalar(imssbienPC)"
			noisily _log cuadro fila "IMSS" "scalar(imssPob)" "scalar(imssPIB)" "scalar(imssPC)"
			noisily _log cuadro fila "ISSSTE" "scalar(issstePob)" "scalar(issstePIB)" "scalar(issstePC)"
			noisily _log cuadro fila "Pemex" "scalar(pemexPob)" "scalar(pemexPIB)" "scalar(pemexPC)"
			noisily _log cuadro fila "ISSFAM" "scalar(issfamPob)" "scalar(issfamPIB)" "scalar(issfamPC)"
			noisily _log cuadro fila "Inversión en salud" "scalar(inversPob)" "scalar(inversPIB)" "scalar(inversPC)"
			noisily _log cuadro fila "Gasto público total" "scalar(saludPob)" "scalar(saludPIB)" "scalar(saludPC)", sep negrita
			noisily _log cuadro print, titulo("B. Salud: gasto público por institución, `aniope'") unidad("% del PIB `aniope'; MXN `aniovp' per cápita") ref("runbook §9; /metodo")


			** 4.10 Put excel **
			if "`excel'" == "excel" {
				if `aniope' == 2014 {
					local col "I"
				}
				if `aniope' == 2016 {
					local col "J"
				}
				if `aniope' == 2018 {
					local col "K"
				}
				if `aniope' == 2020 {
					local col "L"
				}
				if `aniope' == 2022 {
					local col "M"
				}
				if `aniope' == 2024 {
					local col "N"
				}
				putexcel set "$export/Deciles.xlsx", modify sheet("Salud")
				putexcel `col'17 = `=scalar(ssa)+scalar(imssbien)', nformat(number_sep)
				putexcel `col'18 = `=scalar(imss)', nformat(number_sep)
				putexcel `col'19 = `=scalar(issste)', nformat(number_sep)
				putexcel `col'20 = `=scalar(pemex)', nformat(number_sep)
				putexcel `col'21 = `=scalar(issfam)', nformat(number_sep)
				putexcel `col'22 = `=scalar(invers)', nformat(number_sep)
				putexcel `col'23 = `=scalar(salud)', nformat(number_sep)
			}

			** 4.11 Asignación per cápita en la base de datos de individuos **
			*noisily tabstat Salud [fw=factor], stat(sum) f(%20.0fc)
		}


		******************/
		**# 5 Pensiones ***
		*******************

		if "``tok''" == "pensiones" | "`1'" == "" {

			_GPCpropios penimss penisss penpeme penotro
			local propiosPensiones = r(propios)

			** 5.1 Pensión para adultos mayores **
			capture confirm scalar pam
			if _rc == 0 {
				local pam = scalar(pam)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Pensión AM", anio(`aniope') by(divCIEP) min(0) nographs
				local pam = r(Pension_AM)
				restore
			}

			** 5.1.1 Scalars **
			escalar mxnpc pamPC = (`pam'/`pens_pam')/`deflator'
			escalar pctpib pamPIB = (`pam')/`PIB'*100
			escalar personas pamPob = `pens_pam'

			** 5.1.2 Asignación de gasto en variable **
			g Pensión_AM = scalar(pamPC)*pens_pam


			** 5.2 Pensiones IMSS **
			capture confirm scalar penimss
			if _rc == 0 {
				local penimss = scalar(penimss)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Pensiones", anio(`aniope') by(ramo) min(0) nographs
				local penimss = r(Instituto_Mexicano_del_S)
				restore
			}

			** 5.2.1 Scalars **
			escalar mxnpc penimssPC = (`penimss'/`pens_imss')/`deflator'
			escalar pctpib penimssPIB = (`penimss')/`PIB'*100
			escalar personas penimssPob = `pens_imss'

			** 5.2.2 Asignación de gasto en variable **
			capture drop Pensiones
			_GPCsuma Pensiones `"scalar(penimssPC)*pens_imss"'  // v8.12 fase 2b: = g Pensiones = ... (apagado) o término acumulado (algebra)


			** 5.3 Pensiones ISSSTE **
			capture confirm scalar penisss
			if _rc == 0 {
				local penisss = scalar(penisss)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Pensiones", anio(`aniope') by(ramo) min(0) nographs
				local penisss = r(Instituto_de_Seguridad_y)
				restore
			}

			** 5.3.1 Scalars **
			escalar mxnpc penisssPC = (`penisss'/`pens_issste')/`deflator'
			escalar pctpib penisssPIB = (`penisss')/`PIB'*100
			escalar personas penisssPob = `pens_issste'

			** 5.3.2 Asignación de gasto en variable **
			_GPCsuma Pensiones `"scalar(penisssPC)*pens_issste"' `""'


			** 5.4 Pensiones Pemex **
			capture confirm scalar penpeme
			if _rc == 0 {
				local penpeme = scalar(penpeme)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Pensiones", anio(`aniope') by(ramo) min(0) nographs
				local penpeme = r(Petroleos_Mexicanos)
				restore
			}

			** 5.4.1 Scalars **
			escalar mxnpc penpemePC = (`penpeme'/`pens_pemex')/`deflator'
			escalar pctpib penpemePIB = (`penpeme')/`PIB'*100
			escalar personas penpemePob = `pens_pemex'

			** 5.4.2 Asignación de gasto en variable **
			_GPCsuma Pensiones `"scalar(penpemePC)*pens_pemex"' `""'


			** 5.5 Pensiones CFE, LFC, Ferronales, ISSFAM **
			capture confirm scalar penotro
			if _rc == 0 {
				local penotro = scalar(penotro)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Pensiones", anio(`aniope') by(ramo) min(0) nographs
				local penotro = r(Aportaciones_a_Seguridad)+r(Comision_Federal_de_Ele)
				local netoPensiones = r(Gasto_neto)
				restore
			}

			** 5.5.1 Scalars **
			escalar mxnpc penotroPC = (`penotro'/`pens_otro')/`deflator'
			escalar pctpib penotroPIB = (`penotro')/`PIB'*100
			escalar personas penotroPob = `pens_otro'

			** 5.5.2 Asignación de gasto en variable **
			_GPCsuma Pensiones `"scalar(penotroPC)*pens_otro"' `""'
			_GPCcierra Pensiones	// v8.12 fase 2b: con algebra, una sola pasada: g Pensiones = suma de términos

			noisily _GPCexige penimss penisss penpeme penotro, valores(`penimss' `penisss' `penpeme' `penotro') ///
				rubro(Pensiones) anio(`aniope') total(`=cond(`propiosPensiones', 0, 0`netoPensiones')')
			escalar pctpib pensionPIB = scalar(pamPIB)+scalar(penimssPIB)+scalar(penisssPIB)+scalar(penpemePIB)+scalar(penotroPIB)
			escalar personas pensionPob = scalar(pamPob)+scalar(penimssPob)+scalar(penisssPob)+scalar(penpemePob)+scalar(penotroPob)
			escalar mxnpc pensionPC = (scalar(pensionPIB)/100*`PIB')/scalar(pensionPob)


			** 5.6 Resultados **
			noisily _log cuadro clear
			noisily _log cuadro col, titulo("Gasto por institución") flex
			noisily _log cuadro col, titulo("Pensionados") fmt(%13.0fc)
			noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
			noisily _log cuadro col, titulo("MXN `aniovp' per cápita") fmt(%11.0fc)
			noisily _log cuadro fila "Pensión Adultos Mayores" "scalar(pamPob)" "scalar(pamPIB)" "scalar(pamPC)", sep
			noisily _log cuadro fila "IMSS" "scalar(penimssPob)" "scalar(penimssPIB)" "scalar(penimssPC)"
			noisily _log cuadro fila "ISSSTE" "scalar(penisssPob)" "scalar(penisssPIB)" "scalar(penisssPC)"
			noisily _log cuadro fila "Pemex" "scalar(penpemePob)" "scalar(penpemePIB)" "scalar(penpemePC)"
			noisily _log cuadro fila "CFE, LFC, Ferro, ISSFAM" "scalar(penotroPob)" "scalar(penotroPIB)" "scalar(penotroPC)"
			noisily _log cuadro fila "Gasto público total" "scalar(pensionPob)" "scalar(pensionPIB)" "scalar(pensionPC)", sep negrita
			noisily _log cuadro print, titulo("C. Pensiones: gasto público por institución, `aniope'") unidad("% del PIB `aniope'; MXN `aniovp' per cápita") ref("runbook §9; /metodo")


			** 5.7 Put excel **/
			if "`excel'" == "excel" {
				if `aniope' == 2014 {
					local col "I"
				}
				if `aniope' == 2016 {
					local col "J"
				}
				if `aniope' == 2018 {
					local col "K"
				}
				if `aniope' == 2020 {
					local col "L"
				}
				if `aniope' == 2022 {
					local col "M"
				}
				if `aniope' == 2024 {
					local col "N"
				}
				putexcel set "$export/Deciles.xlsx", modify sheet("Pensiones")
				putexcel `col'17 = `=scalar(pamPC)', nformat(number_sep)
				putexcel `col'18 = `=scalar(penimssPC)', nformat(number_sep)
				putexcel `col'19 = `=scalar(penisssPC)', nformat(number_sep)
				putexcel `col'20 = `=scalar(penpemePC)', nformat(number_sep)
				putexcel `col'21 = `=scalar(penotroPC)', nformat(number_sep)
				putexcel `col'22 = `=scalar(pensionPC)', nformat(number_sep)
			}

			** 5.8 Asignación per cápita en la base de datos de individuos **
			*noisily tabstat Pension Pensión_AM [fw=factor], stat(sum) f(%20.0fc)
		}




		*****************
		**# 6 Energía ***
		*****************
		if "``tok''" == "energia" | "`1'" == "" {
			capture drop pob
			g pob = 1
			tabstat pob [fw=factor], stat(sum) f(%20.0fc) save
			tempname Energia
			matrix `Energia' = r(StatTotal)


			** 6.1 CFE **
			capture confirm scalar gascfe
			if _rc == 0 {
				local gascfe = scalar(gascfe)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Energía" & divSIM != "Inversión" & divSIM != "Costo de la deuda", by(ramo) anio(`aniope') min(0) nographs
				local gascfe = r(Comision_Federal_de_Ele)
				restore
			}
			escalar mxnpc gascfePC = (`gascfe'/`Energia'[1,1])/`deflator'
			escalar pctpib gascfePIB = `gascfe'/`PIB'*100
			escalar personas gascfePob = `Energia'[1,1]
			
			capture drop Energia
			_GPCsuma Energia `"scalar(gascfePC)"'  // v8.12 fase 2b: = g Energia = ... (apagado) o término acumulado (algebra)


			** 6.2 Pemex **
			capture confirm scalar gaspemex
			if _rc == 0 {
				local gaspemex = scalar(gaspemex)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Energía" & divSIM != "Inversión" & capitulo != 9, by(ramo) anio(`aniope') min(0) nographs
				local gaspemex = r(Petroleos_Mexicanos)
				restore
			}
			escalar mxnpc gaspemexPC = (`gaspemex'/`Energia'[1,1])/`deflator'
			escalar pctpib gaspemexPIB = `gaspemex'/`PIB'*100
			escalar personas gaspemexPob = `Energia'[1,1]
			_GPCsuma Energia `"scalar(gaspemexPC)"' `""'


			** 6.3 SENER y otros **
			capture confirm scalar gassener
			if _rc == 0 {
				local gassener = scalar(gassener)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Energía" & divSIM != "Inversión" & divSIM != "Costo de la deuda", by(ramo) anio(`aniope') min(0) nographs
				local gassener = r(Gasto_neto)-r(Comision_Federal_de_Ele)-r(Petroleos_Mexicanos)
				restore
			}
			escalar mxnpc gassenerPC = (`gassener'/`Energia'[1,1])/`deflator'
			escalar pctpib gassenerPIB = `gassener'/`PIB'*100
			escalar personas gassenerPob = `Energia'[1,1]
			_GPCsuma Energia `"scalar(gassenerPC)"' `""'


			** 6.4 Inversión en energía **
			capture confirm scalar gasinverf
			if _rc == 0 {
				local gasinverf = scalar(gasinverf)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Energía" & divSIM == "Inversión" & divSIM != "Costo de la deuda", by(ramo) anio(`aniope') min(0) nographs
				local gasinverf = r(Gasto_neto)
				restore
			}
			escalar mxnpc gasinverfPC = (`gasinverf'/`Energia'[1,1])/`deflator'
			escalar pctpib gasinverfPIB = `gasinverf'/`PIB'*100
			escalar personas gasinverfPob = `Energia'[1,1]
			_GPCsuma Energia `"scalar(gasinverfPC)"' `""'


			** 6.5 Cost de la deuda (energía) **
			capture confirm scalar gascosdeue
			if _rc == 0 {
				local gascosdeue = scalar(gascosdeue)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP == "Energía" & divSIM == "Costo de la deuda", by(ramo) anio(`aniope') min(0) nographs
				local gascosdeue = r(Gasto_neto)
				restore
			}
			escalar mxnpc gascosdeuePC = (`gascosdeue'/`Energia'[1,1])/`deflator'
			escalar pctpib gascosdeuePIB = `gascosdeue'/`PIB'*100
			escalar personas gascosdeuePob = `Energia'[1,1]
			_GPCsuma Energia `"scalar(gascosdeuePC)"' `""'
			_GPCcierra Energia	// v8.12 fase 2b: con algebra, una sola pasada: g Energia = suma de términos

			noisily _GPCexige gascfe gaspemex gassener, valores(`gascfe' `gaspemex' `gassener') rubro(Energía) anio(`aniope')
			escalar pctpib gasenergiaPIB = scalar(gaspemexPIB)+scalar(gascfePIB)+scalar(gassenerPIB)+scalar(gasinverfPIB)+scalar(gascosdeuePIB)
			escalar mxnpc gasenergiaPC = scalar(gaspemexPC)+scalar(gascfePC)+scalar(gassenerPC)+scalar(gasinverfPC)+scalar(gascosdeuePC)
			escalar personas gasenergiaPob = `Energia'[1,1]


			** 6.6 Resultados **
			noisily _log cuadro clear
			noisily _log cuadro col, titulo("Gasto por organismo") flex
			noisily _log cuadro col, titulo("Poblacion") fmt(%13.0fc)
			noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
			noisily _log cuadro col, titulo("MXN `aniovp' per cápita") fmt(%11.0fc)
			noisily _log cuadro fila "CFE" "scalar(gascfePob)" "scalar(gascfePIB)" "scalar(gascfePC)", sep
			noisily _log cuadro fila "Pemex" "scalar(gaspemexPob)" "scalar(gaspemexPIB)" "scalar(gaspemexPC)"
			noisily _log cuadro fila "SENER y otros" "scalar(gassenerPob)" "scalar(gassenerPIB)" "scalar(gassenerPC)"
			noisily _log cuadro fila "Inversión en energía" "scalar(gasinverfPob)" "scalar(gasinverfPIB)" "scalar(gasinverfPC)"
			noisily _log cuadro fila "Costo de la deuda (energía)" "scalar(gascosdeuePob)" "scalar(gascosdeuePIB)" "scalar(gascosdeuePC)"
			noisily _log cuadro fila "Gastos público total" "scalar(gasenergiaPob)" "scalar(gasenergiaPIB)" "scalar(gasenergiaPC)", sep negrita
			noisily _log cuadro print, titulo("D. Energía: gasto público por organismo, `aniope'") unidad("% del PIB `aniope'; MXN `aniovp' per cápita") ref("runbook §9; /metodo")

		}


		****************************/
		**# 7 Resto de los gastos ***
		*****************************
		if "``tok''" == "resto" | "`1'" == "" {

			** 7.1 Gasto federalizado **
			capture confirm scalar gasfeder
			if _rc == 0 {
				local gasfeder = scalar(gasfeder)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope', by(divCIEP) anio(`aniope') min(0) nographs
				local gasfeder = r(Federalizado)
				restore
			}
			escalar mxnpc gasfederPC = (`gasfeder'/`Energia'[1,1])/`deflator'
			escalar pctpib gasfederPIB = `gasfeder'/`PIB'*100
			escalar personas gasfederPob = `Energia'[1,1]
			
			capture drop Federalizado
			Distribucion Federalizado, relativo(infra_entidad) macro(`gasfeder')
			replace Federalizado = 0 if Federalizado == .
			
			g OtrosGastosT = Federalizado


			** 7.2 Costo financiero de la deuda **
			capture confirm scalar gascosto
			if _rc == 0 {
				local gascosto = scalar(gascosto)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope', by(divCIEP) anio(`aniope') min(0) nographs
				local gascosto = r(Costo_de_la_deuda)
				restore
			}
			escalar mxnpc gascostoPC = (`gascosto'/`Energia'[1,1])/`deflator'
			escalar pctpib gascostoPIB = `gascosto'/`PIB'*100
			escalar personas gascostoPob = `Energia'[1,1]
			replace OtrosGastosT = OtrosGastosT + scalar(gascostoPC)


			** 7.3 Gasto en otras inversiones **
			capture confirm scalar gasinfra
			if _rc == 0 {
				local gasinfra = scalar(gasinfra)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divCIEP != "Energía", by(divCIEP) anio(`aniope') min(0) nographs
				local gasinfra = r(Otras_inversiones)
				restore
			}
			escalar mxnpc gasinfraPC = (`gasinfra'/`Energia'[1,1])/`deflator'
			escalar pctpib gasinfraPIB = `gasinfra'/`PIB'*100
			escalar personas gasinfraPob = `Energia'[1,1]
			replace OtrosGastosT = OtrosGastosT + scalar(gasinfraPC)
			
			capture drop OtrasInversiones
			Distribucion OtrasInversiones, relativo(infra_entidad) macro(`gasinfra')
			replace OtrasInversiones = 0 if OtrasInversiones == .
			replace OtrosGastosT = OtrosGastosT + OtrasInversiones
			

			** 8.1 Gastos en cuidados **
			capture confirm scalar gascuidados
			if _rc == 0 {
				local gascuidados = scalar(gascuidados)/100*`PIB'
			}
			else {
				if `aniope' <= 2023 {
					local FAM_cuidados = .65
				}
				if `aniope' >= 2024 {
					local FAM_cuidados = .81
				}
				preserve
				PEF if anio == `aniope' & divSIM == "Cuidados" & divCIEP != "Educación" & divCIEP != "Salud", by(desc_pp) anio(`aniope') min(0) nographs
				local FAM_gastocuidados = r(fam_asistencia_social)*(1-`FAM_cuidados')
				local gasmadres = r(programa_de_apoyo_para_e)
				if `gasmadres' == . {
					local gasmadres = 0
				}

				local gascuidados = r(Gasto_neto) - `FAM_gastocuidados' - `gasmadres'
				restore
			}
			escalar mxnpc gascuidadosPC = (`gascuidados'/`Resto'[1,1])/`deflator'
			escalar pctpib gascuidadosPIB = `gascuidados'/`PIB'*100
			escalar personas gascuidadosPob = `Resto'[1,1]

			** 7.6 Otros gastos **
			capture confirm scalar gasotros
			if _rc == 0 {
				local gasotros = scalar(gasotros)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope', by(divCIEP) anio(`aniope') min(0) nographs
				* Otros gastos BRUTO (sin netar cuotas ISSSTE; ver PerfilesSim.do 1.2, 2026-09-12),
				* menos las transferencias que se separan en IngBasico (cuidados, madres). *
				local gasotros = r(Otros_gastos)-`gascuidados'-`gasmadres'
				restore
			}
			escalar mxnpc gasotrosPC = (`gasotros'/`Energia'[1,1])/`deflator'
			escalar pctpib gasotrosPIB = `gasotros'/`PIB'*100
			escalar personas gasotrosPob = `Energia'[1,1]
			replace OtrosGastosT = OtrosGastosT + scalar(gasotrosPC)
			replace OtrosGastos = scalar(gasotrosPC)

			escalar pctpib otrosgasPIB = scalar(gasfederPIB)+scalar(gascostoPIB)+scalar(gasinfraPIB)+scalar(gasotrosPIB)
			escalar mxnpc otrosgasPC = scalar(gasfederPC)+scalar(gascostoPC)+scalar(gasinfraPC)+scalar(gasotrosPC)
			escalar personas otrosgasPob = `Energia'[1,1]

			* Resultados *
			noisily _log cuadro clear
			noisily _log cuadro col, titulo("Gasto por concepto") flex
			noisily _log cuadro col, titulo("Poblacion") fmt(%13.0fc)
			noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
			noisily _log cuadro col, titulo("MXN `aniovp' per cápita") fmt(%11.0fc)
			noisily _log cuadro fila "Otras inversiones" "scalar(gasinfraPob)" "scalar(gasinfraPIB)" "scalar(gasinfraPC)", sep
			noisily _log cuadro fila "Resto de los gastos" "scalar(gasotrosPob)" "scalar(gasotrosPIB)" "scalar(gasotrosPC)"
			noisily _log cuadro fila "Part y otras Aport" "scalar(gasfederPob)" "scalar(gasfederPIB)" "scalar(gasfederPC)"
			noisily _log cuadro fila "Costo de la deuda (gobierno)" "scalar(gascostoPob)" "scalar(gascostoPIB)" "scalar(gascostoPC)"
			noisily _log cuadro fila "Gasto público total" "scalar(otrosgasPob)" "scalar(otrosgasPIB)" "scalar(otrosgasPC)", sep negrita
			noisily _log cuadro print, titulo("E. Otros gastos públicos, `aniope'") unidad("% del PIB `aniope'; MXN `aniovp' per cápita") ref("runbook §9; /metodo")

			*capture drop Inversión
			*Distribucion Inversión, relativo(infra_entidad) macro(`gasinfra')
			*tabstat Otros Energía Inversión [fw=factor], stat(sum) f(%20.0fc)
		}


		****************************/
		**# 8 Ingreso b{c a'}sico ***
		*****************************
		if "``tok''" == "transferencias" | "`1'" == "" {

			** 8.1 Gastos en cuidados **
			capture confirm scalar gascuidados
			if _rc == 0 {
				local gascuidados = scalar(gascuidados)/100*`PIB'
			}
			else {
				if `aniope' <= 2023 {
					local FAM_cuidados = .65
				}
				if `aniope' >= 2024 {
					local FAM_cuidados = .81
				}
				preserve
				PEF if anio == `aniope' & divSIM == "Cuidados" & divCIEP != "Educación" & divCIEP != "Salud", by(desc_pp) anio(`aniope') min(0) nographs
				local FAM_gastocuidados = r(fam_asistencia_social)*(1-`FAM_cuidados')
				local gasmadres = r(programa_de_apoyo_para_e)
				if `gasmadres' == . {
					local gasmadres = 0
				}

				local gascuidados = r(Gasto_neto) - `FAM_gastocuidados' - `gasmadres'
				restore
			}
			escalar mxnpc gascuidadosPC = (`gascuidados'/`Resto'[1,1])/`deflator'
			escalar pctpib gascuidadosPIB = `gascuidados'/`PIB'*100
			escalar personas gascuidadosPob = `Resto'[1,1]

			** 8.2 Apoyo a madres trabajadoras (cuidados) **
			capture confirm scalar gasmadres
			if _rc == 0 {
				local gasmadres = scalar(gasmadres)/100*`PIB'
			}
			else {
				preserve
				PEF if anio == `aniope' & divSIM == "Cuidados" & divCIEP != "Educación" & divCIEP != "Salud", by(desc_pp) anio(`aniope') min(0) nographs
				local gasmadres = r(programa_de_apoyo_para_e)
				if `gasmadres' == . {
					local gasmadres = 0
				}
				restore
			}
			escalar mxnpc gasmadresPC = (`gasmadres'/`MADRES'[1,1])/`deflator'
			escalar pctpib gasmadresPIB = `gasmadres'/`PIB'*100
			escalar personas gasmadresPob = `MADRES'[1,1]

			local bititle = "General"
			capture confirm scalar ingbasico18
			if _rc != 0 {
				scalar ingbasico18 = 1
			}
			capture confirm scalar ingbasico65
			if _rc != 0 {
				scalar ingbasico65 = 1
			}

			if ingbasico18 == 0 & ingbasico65 == 1 {
				tabstat factor if edad >= 18, stat(sum) f(%20.0fc) save
				tempname pobIngBas
				matrix `pobIngBas' = r(StatTotal)
				local bititle = "Ingreso Básico (18 <)"
			}
			else if ingbasico18 == 1 & ingbasico65 == 0 {
				tabstat factor if edad < 65, stat(sum) f(%20.0fc) save
				tempname pobIngBas
				matrix `pobIngBas' = r(StatTotal)
				local bititle = "Ingreso Básico (< 65)"
			}
			else if ingbasico18 == 0 & ingbasico65 == 0 {
				tabstat factor if edad < 65 & edad >= 18, stat(sum) f(%20.0fc) save
				tempname pobIngBas
				matrix `pobIngBas' = r(StatTotal)
				local bititle = "Ingreso Básico (18 y 65)"
			}
			else {
				tabstat factor, stat(sum) f(%20.0fc) save
				tempname pobIngBas
				matrix `pobIngBas' = r(StatTotal)
				local bititle = "Ingreso Básico Universal"
			}

			* Inputs *
			capture confirm scalar IngBas
			if _rc == 0 {
				local IngBas = scalar(IngBas)/100*`PIB'
			}
			else {
				local IngBas = 0
			}
			escalar mxnpc IngBasPC = (`IngBas'/`pobIngBas'[1,1])/`deflator'
			escalar pctpib IngBasPIB = `IngBas'/`PIB'*100
			escalar personas IngBasPob = `pobIngBas'[1,1]
			
			escalar pctpib transfPIB = scalar(IngBasPIB)+scalar(gasmadresPIB)+scalar(gascuidadosPIB)
			escalar mxnpc transfPC = scalar(IngBasPC)+scalar(gasmadresPC)+scalar(gascuidadosPC)
			escalar personas transfPob = `pobIngBas'[1,1]

			capture drop IngBasico
			g IngBasico = 0
			if ingbasico18 == 0 & ingbasico65 == 1 {
				replace IngBasico = scalar(IngBasPC) if edad >= 18
			}
			else if ingbasico18 == 1 & ingbasico65 == 0 {
				replace IngBasico = scalar(IngBasPC) if edad < 65
			}
			else if ingbasico18 == 0 & ingbasico65 == 0 {
				replace IngBasico = scalar(IngBasPC) if edad >= 18 & edad < 65
			}
			else { 
				replace IngBasico = scalar(IngBasPC)
			}

			* Resultados *
			noisily _log cuadro clear
			noisily _log cuadro col, titulo("Gasto por concepto") flex
			noisily _log cuadro col, titulo("Población") fmt(%13.0fc)
			noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
			noisily _log cuadro col, titulo("MXN `aniovp' per cápita") fmt(%11.0fc)
			noisily _log cuadro fila "`bititle'" "scalar(IngBasPob)" "scalar(IngBasPIB)" "scalar(IngBasPC)", sep
			noisily _log cuadro fila "Apoyo a madres trabajadoras" "scalar(gasmadresPob)" "scalar(gasmadresPIB)" "scalar(gasmadresPC)"
			noisily _log cuadro fila "Gasto en cuidados" "scalar(gascuidadosPob)" "scalar(gascuidadosPIB)" "scalar(gascuidadosPC)"

			noisily _log cuadro fila "Gasto público total" "scalar(transfPob)" "scalar(transfPIB)" "scalar(transfPC)", sep negrita
			noisily _log cuadro print, titulo("F. Transferencias, `aniope'") unidad("% del PIB `aniope'; MXN `aniovp' per cápita") ref("runbook §9; /metodo")

			replace IngBasico = IngBasico + scalar(gasmadresPC) if primi2 == 1
			replace IngBasico = IngBasico + scalar(gascuidadosPC) if cuidados_pot == 1
		}
	}



	*****************************/
	*** 8 Salarios de gobierno ***
	/*****************************
	tabstat ing_subor if scian == "93" [fw=factor], stat(sum) f(%20.0fc) save
	tempname salarios
	matrix `salarios' = r(StatTotal)

	g Salarios = ing_subor*`servpers'/`salarios'[1,1] if scian == "93"
	replace Salarios = 0 if Salarios == .





	*****************/
	*** 9 Base SIM ***
	******************
	capture drop __*
	capture mkdir `"${SIMROOT}/users/"'
	capture mkdir `"${SIMROOT}/users/$id/"'
	save `"${SIMROOT}/users/$id/gastos.dta"', replace	


	if "$textbook" == "textbook" {
		noisily scalarlatex, log(gastopc) alt(gpc)
	}


	***********
	*** END ***
	***********
	timer off 9
	timer list 9
	noisily _log tiempo, timer(9) texto("GastoPC")
}
end

* v8.12 fase 2b — forma cerrada tras interruptor ($algebra, SIM.do §0.4 / Web.Stata.do §0).
* Apagado (default): _GPCsuma ejecuta exactamente el `g`/`replace ... [if]` de siempre.
* Encendido: acumula los términos y _GPCcierra genera la variable en UNA pasada:
*   g Var = t1 + t2 + ... con cada término condicional como (expr)*(cond)  — misma
* asociación izquierda-derecha que la cadena de replace, y x + 0 = x exacto donde la
* condición no aplica. Mismo .ado para batch y web (sin fork).
program define _GPCsuma
	args var expr cond
	if "$algebra" == "" {
		capture confirm variable `var'
		if _rc {
			g `var' = `expr'
		}
		else if `"`cond'"' == "" {
			replace `var' = `var' + `expr'
		}
		else {
			replace `var' = `var' + `expr' if `cond'
		}
	}
	else {
		local t = cond(`"`cond'"' == "", `"`expr'"', `"(`expr')*(`cond')"')
		if `"${GPC_acum_`var'}"' == "" {
			global GPC_acum_`var' `"`t'"'
		}
		else {
			global GPC_acum_`var' `"${GPC_acum_`var'} + `t'"'
		}
	}
end
program define _GPCcierra
	args var
	if "$algebra" != "" {
		capture drop `var'
		g `var' = ${GPC_acum_`var'}
		macro drop GPC_acum_`var'
	}
end

* Lecturas del PEF por institución: PEF devuelve r() vacío, sin error, si el nombre del ramo no es exacto (mayúsculas incluidas). Así
* salud, pensiones y energía salieron vacías en 2013-2027 hasta el 27-dic-2026. _GPCexige se detiene si una lectura llega vacía o si,
* cuando todas vienen del PEF, su suma no es el gasto neto del rubro (un componente opcional que falla en silencio vale 0).
program define _GPCpropios, rclass
	local n = 0
	foreach s of local 0 {
		capture confirm scalar `s'
		if _rc == 0 local ++n
	}
	return scalar propios = `n'
end
program define _GPCexige
	syntax namelist, VALores(string) RUBRO(string) ANIO(int) [TOTAL(real 0)]
	local vacios ""
	local suma = 0
	local k = 0
	foreach s of local namelist {
		local ++k
		local v : word `k' of `valores'
		if `v' >= . local vacios "`vacios' `s'"
		else local suma = `suma' + `v'
	}
	if "`vacios'" != "" {
		noisily _log aviso, tipo(GATE) texto("GastoPC `rubro' `anio': el PEF no devolvió`vacios'; revisa el nombre del ramo en r()") rojo
		exit 459
	}
	if `total' > 0 & abs(`suma'/`total' - 1) > .001 {
		noisily _log aviso, tipo(GATE) texto("GastoPC `rubro' `anio': las instituciones suman `=strtrim(string(`suma'/1e9, "%12.1fc"))' mmp y el PEF trae `=strtrim(string(`total'/1e9, "%12.1fc"))'") rojo
		exit 459
	}
end
