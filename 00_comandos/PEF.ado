*! version 8.1 CIEP 19jul2026
* §1 Propósito (procedencia: 00_comandos/PEF.sthlp «Descripción»): `PEF` descarga y analiza el gasto público federal combinando, con una jerarquía
*   automática de prioridad, la Cuenta Pública (gasto ejercido), el PEF aprobado y el PPEF (proyecto), más el BIE para expresar valores como % del
*   PIB. Permite consultar el gasto histórico desde 2013, comparar su evolución entre años, analizar la composición del gasto por función (salud,
*   educación, pensiones, seguridad, etc.) y evaluar su relación con el PIB.
* §2 Entradas (procedencia: 00_comandos/PEF.sthlp «Descripción»; CUAD-0 §2 fila «LIF / PEF»; manifest.json assets raw/PEFs/):
*   | Base | Fuente / institución | Vintage usado | Variables clave | Llave única | Sello |
*   | CP <año>.xlsx (Cuenta Pública), PEF <año>.xlsx, PPEF <año>.xlsx, Diccionario.csv | SHCP, Paquete Económico y Cuenta Pública | vintage del asset (manifest) | gasto por ramo, función y capítulo (divCIEP, divSIM) | anio + división | verde |
*   | 05_scripts/gasto-neto-total.csv | SHCP, decretos del PEF y Cuenta Pública | fecha de consulta por renglón | gasto neto total, para calcular las aportaciones al ISSSTE («Cuotas ISSSTE») | anio + momento | verde |
* §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md fila 6):
*   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
*   | Gasto público funcional | Gasto ejecutado (no aprobado) por función y por nivel de gobierno, con clasificación que permita separar consumo individual (salud, educación, pensiones) de colectivo | Cuenta Pública (SHCP), clasificación funcional y económica CONAC, Transparencia Presupuestaria; ramos 28 y 33 para lo estatal |
program define PEF, return
	capture mkdir `"${SIMROOT}/users/"'
	capture mkdir `"${SIMROOT}/users/$id/"'
	capture mkdir `"${SIMROOT}/users/$id/graphs/"'
timer on 5
quietly {

	*****************
	*** 0. INICIO ***
	*****************

	** 0.1 Anio valor presente **
	capture confirm scalar aniovp
	if _rc == 0 {
		local aniovp = scalar(aniovp)
	}
	else {
		local fecha : di %td_CY-N-D  date("$S_DATE", "DMY")
		local aniovp = substr(`"`=trim("`fecha'")'"',1,4)
	}

	** 0.2 Base PEF **
	capture confirm file "${SIMROOT}/master/PEF.dta"
	if _rc != 0 {
		noisily UpdatePEF
	}



	****************
	*** 1 SYNTAX ***
	****************
	use in 1 using "${SIMROOT}/master/PEF.dta", clear
	syntax [if] [, ANIO(int `aniovp') BY(varname) ///
		UPDATE NOGraphs Base ///
		MINimum(real 1) DESDE(int -1) ///
		ROWS(int 1) COLS(int 5) ///
		HIGHlight(int 0) ///
		TITle(string) ///
		CACHE PRECACHEar(string)]
	* cache / precachear(dir) (v8.12 fase 2a): el colapso anual de master/PEF.dta (3.56 M
	* filas; ~8 s por llamada) es invariante al escenario. precachear(dir) lo guarda en
	* dir/<clave>.dta y termina (lo llama Precache en el batch); cache lo lee de
	* users/$idbase/cache/ vía _precache_usa (aborta con receta si falta o caducó).
	* La clave sale de by() e if: la misma llamada produce y consume. Sin ninguna de
	* las dos opciones, PEF calcula como siempre. La clave se forma en 1.4b (by ya resuelto).

	noisily _log modulo "PEF  ·  gasto público `anio', por `by'" ref("runbook §9")

	* 1.1 Valor año mínimo *
	* desde() debe ser < anio() (mismo guard que LIF, 2026-09-12): con desde >= anio
	* la tabla B dividiria entre nyears = 0 y las graficas perderian el anio. *
	if `desde' == -1 | `desde' >= `anio' {
		local desde = `anio'-9
	}

	* 1.2 Títulos y fuentes *
	if "`title'" == "" {
		local graphtitle "{bf:Gasto público}"
		local graphfuente "{bf:Fuente}: Elaborado por el CIEP, con informaci{c o'}n de la SHCP/CPs/PEFs y $paqueteEconomico."
	}
	else {
		local graphtitle "{bf:`title'}"
		local graphfuente ""
	}

	** 1.3 Base RAW **
	if "`base'" == "base" {
		use `if' using "${SIMROOT}/master/PEF.dta", clear
		exit
	}

	** 1.4 Valor default `by' **
	if "`by'" == "" {
		local by = "divCIEP"
	}

	** 1.4b Clave del cache (v8.12 fase 2a) **
	_PEF_cachekey "`by'" `"`if'"'
	local cachekey "`r(key)'"

	* 1.5 Nombres r() estables para catalogos de texto *
	* Los desc_* se guardan en Title Case (limpieza 1.4, v8.3.4) pero el
	* contrato publico de r() se mantiene en minusculas (r(educacion_basica)),
	* como lo leen GastoPC.ado, Households.do y usuarios externos. divCIEP,
	* ramo, entidad, etc. conservan su capitalizacion (r(Pension_AM)). *
	local lowername = substr("`by'", 1, 5) == "desc_"

	** 2.4 Etiquetas abreviadas **
	label define ramo 7 "SEDENA", modify
	label define ramo 19 "Aport a Seg Soc", modify
	label define ramo 33 "Aport federales", modify
	label define ramo 47 "No sectorizadas", modify
	label define ramo 50 "IMSS", modify
	label define ramo 51 "ISSSTE", modify
	label define ramo 52 "Pemex", modify
	label define ramo 53 "CFE", modify



	****************
	*** 2. DATOS ***
	****************

	** 2.1 PIB + Deflactor **
	PIBDeflactor, anio(`anio') nographs nooutput //`update'
	local currency = currency[1]
	forvalues k=1(1)`=_N' {
		if anio[`k'] == `anio' {
			local pibYR`anio' = pibYR[`k']
		}
		if anio[`k'] == `desde' {
			local pibYR`desde' = pibYR[`k']
		}
	}
	tempfile PIB
	save `PIB'


	** 2.2 Update PEF **
	if "`update'" == "update" {
		noisily UpdatePEF `update'
	}



	***************
	*** 3 Merge ***
	***************
	if "`cache'" == "cache" {
		* v8.12 fase 2a: el colapso de abajo, ya hecho por Precache con esta misma by()/if
		_precache_usa `cachekey'
		use `"`r(fn)'"', clear
	}
	else {
	use "${SIMROOT}/master/PEF.dta", clear

	** 3.1 Gasto total **
	egen double gastoTOT = sum(gasto) if transf_gf == 0, by(anio)

	** 3.2 Cuotas ISSSTE **
	g double cuotasTOT = -gasto if ramo == -1
	egen double CuoTOT = sum(cuotasTOT), by(anio)

	* Los tres renglones de «Cuotas ISSSTE» (variable neteo, que escribe _PEFaportaciones). *
	*   Qué hace: una columna por renglón, que se suma en el mismo colapso que el total.    *
	*   Por qué: el total mezcla aportaciones al ISSSTE con subsidios a las tarifas.        *
	*   Cuándo cambió y quién lo aprobó: 30-dic-2026, Ricardo Cantú.                        *
	*   Dónde se usa: conciliación de 5.2, r(Neteo_*) y, con ellos, Households.do §6.1.     *
	capture confirm variable neteo, exact
	if _rc != 0 {
		noisily di as error "PEF: master/PEF.dta es anterior a la separación de «Cuotas ISSSTE» en tres renglones."
		noisily di as error "  Regenérala con: PEF, update"
		error 459
	}
	forvalues n = 1/3 {
		g double neteo_`n' = gasto*(neteo == `n')
	}

	** 3.3 Gasto neto **
	replace gastoTOT = gastoTOT + CuoTOT
	capture collapse (sum) gasto neteo_1 neteo_2 neteo_3 (max) gastoTOT CuoTOT `if', by(anio `by' transf_gf) fast
	if _rc != 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto(`"PEF: no hay información para `if'"') rojo
		return local rc = "NoData"
		exit
	}
	if `"`precachear'"' != "" {
		* v8.12 fase 2a: guardar el colapso (pesos corrientes; el % PIB se calcula después) y salir
		save `"`precachear'/`cachekey'.dta"', replace
		return local precache_item "`cachekey'"
		return local precache_archivo "`cachekey'.dta"
		return local precache_insumos "master/PEF.dta"
		exit
	}
	}
	sort anio `by'
	merge m:1 (anio) using "`PIB'", nogen keepus(pibY indiceY deflator lambda Poblacion) keep(matched) sorted
	forvalues k=1(1)`=_N' {
		if gasto[`k'] != . & "`first'" != "first" { 
			local aniofirst = 2014 //anio[`k']
			local first "first"
		}
	}
	local aniolast = anio[_N]

	** 3.4 Valores como % del PIB **
	foreach k of varlist gasto* {
		g double `k'PIB = `k'/pibY*100
	}
	g double gastoR = gasto/deflator
	g double gastoPC = gasto/Poblacion					// per capita: `currency' por persona (Poblacion de PIBDeflactor)
	format *PIB %10.3fc
	format gastoR gastoTOT CuoTOT %20.0fc
	format gastoPC %10.0fc



	******************
	*** 4 Resumido ***
	******************
	*keep if anio >= `desde'-1
	capture confirm string variable `by'
	if _rc != 0 {
		tempvar by2
		rename `by' `by2'
		decode `by2', g(resumido)
		decode `by2', g(`by')
	}
	else {
		g resumido = `by'
	}

	capture label copy `by' label
	if _rc != 0 {
		capture label copy num`by' label
	}
	capture label values resumido label

	tempvar gastoPIB
	egen `gastoPIB' = max(gastoPIB), by(`by')
	replace resumido = `"_menor_a_`minimum'_PIB"' if abs(`gastoPIB') < `minimum' & lower(resumido) != "cuotas issste"
	*replace resumido = `"< `=string(`minimum',"%5.1fc")'% PIB"' if abs(`gastoPIB') < `minimum' & resumido != "Cuotas ISSSTE"


	*******************************************************************
	** 5. Display PEF — simetrico con LIF (2026-09-12):                 **
	**    A. Nivel `anio' por `by' (MXN, % PIB, % Tot, MXN per capita) y
	**       conciliacion bruto -> neto (cuotas ISSSTE, aportaciones).  **
	**    B. Crecimiento `desde'-`anio' por grupo resumido (dif % PIB,  **
	**       %G real, elasticidad). Los r() conservan nombres y valores. **
	*******************************************************************

	** 5.1 A. Nivel por `by' **
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("`currency'") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	noisily _log cuadro col, titulo("% total") fmt(%7.1f)
	noisily _log cuadro col, titulo("Per cápita") fmt(%10.0fc)

	capture tabstat gasto gastoPIB gastoPC if anio == `anio' & lower(`by') != "cuotas issste", by(`by') stat(sum) f(%20.0fc) save
	if _rc != 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto("PEF: no hay información para el año `anio'") rojo
		return local rc = "NoData"
		exit
	}
	tempname mattot
	matrix `mattot' = r(StatTotal)

	local k = 1
	while `"`=r(name`k')'"' != "." {
		tempname mat`k'
		matrix `mat`k'' = r(Stat`k')

		* Display text *
		if substr(`"`=r(name`k')'"',1,35) == `"'"' {
			local disptext = substr(`"`=r(name`k')'"',1,34)
		}
		else {
			local disptext = substr(`"`=r(name`k')'"',1,35)
		}
		if `lowername' local disptext = lower(`"`disptext'"')
		local name = strtoname(`"`disptext'"')

		* Display *
		*return scalar `name' = `mat`k''[1,1]
		local `by' `"``by'' `name'"'

		noisily _log cuadro fila `"(+) `disptext'"' "`mat`k''[1,1]" "`mat`k''[1,2]" "`mat`k''[1,1]/`mattot'[1,1]*100" "`mat`k''[1,3]"
		local ++k
	}
	return local `by' `"``by''"'

	noisily _log cuadro fila "(=) Gasto bruto" "`mattot'[1,1]" "`mattot'[1,2]" "100" "`mattot'[1,3]", sep negrita
	
	return scalar Gasto_bruto = `mattot'[1,1]
	return scalar Gasto_brutoPIB = `mattot'[1,2]
	return scalar Gasto_brutoPC = `mattot'[1,3]

	** 5.2 Gasto neto **
	* Aportaciones y cuotas de la Federacion *
	capture tabstat gasto gastoPIB gastoPC if anio == `anio' & transf_gf == 1, stat(sum) f(%20.0fc) save by(`by')
	tempname Aportaciones_Federacion
	if _rc == 0 {
		matrix `Aportaciones_Federacion' = r(StatTotal)
	}
	else {
		matrix `Aportaciones_Federacion' = J(1,3,0)
	}
	return scalar Aportaciones_a_Seguridad_Social = `Aportaciones_Federacion'[1,1]
	local k = 1
	while `"`=r(name`k')'"' != "." {
		tempname tgf`k'
		matrix `tgf`k'' = r(Stat`k')
		
		if `tgf`k''[1,1] == . {
			matrix `tgf`k'' = J(1,1,0)
		}

		* Display text *
		local disptext = r(name`k')
		local disptext = subinstr(`"`disptext'"',"á","a",.)
		local disptext = subinstr(`"`disptext'"',"é","e",.)
		local disptext = subinstr(`"`disptext'"',"í","i",.)
		local disptext = subinstr(`"`disptext'"',"ó","o",.)
		local disptext = subinstr(`"`disptext'"',"ú","u",.)
		local disptext = subinstr(`"`disptext'"',"ñ","n",.)
		local disptext = subinstr(`"`disptext'"',"ü","u",.)
		local disptext = ustrregexra(`"`disptext'"',`"[^a-zA-Z0-9 ]"',"")
		if `lowername' local disptext = lower(`"`disptext'"')
		local name = strtoname(`"`disptext'"')

		* Display *
		return scalar `name' = `tgf`k''[1,1]
		local ++k
	}

	capture tabstat gasto gastoPIB gastoPC if lower(`by') == "cuotas issste" & anio == `anio', stat(sum) f(%20.0fc) save
	tempname Cuotas_ISSSTE
	if _rc == 0 {
		matrix `Cuotas_ISSSTE' = r(StatTotal)
		return scalar Cuotas_ISSSTE = `Cuotas_ISSSTE'[1,1]
	}
	else {
		matrix `Cuotas_ISSSTE' = J(1,3,0)
	}

	* Los tres renglones que suman «Cuotas ISSSTE»: r(Neteo_aportaciones), r(Neteo_tarifas) y r(Neteo_sin_identificar), en positivo. *
	tempname Neteo
	matrix `Neteo' = J(1,3,0)
	if `Cuotas_ISSSTE'[1,1] != 0 {
		tabstat neteo_1 neteo_2 neteo_3 if lower(`by') == "cuotas issste" & anio == `anio', stat(sum) save
		matrix `Neteo' = r(StatTotal)
		return scalar Neteo_aportaciones = `Neteo'[1,1]
		return scalar Neteo_tarifas = `Neteo'[1,2]
		return scalar Neteo_sin_identificar = `Neteo'[1,3]
	}

	* Conciliacion bruto -> neto (solo las lineas con monto) *
	if `Cuotas_ISSSTE'[1,1] != 0 {
		noisily _log cuadro fila "(-) Cuotas ISSSTE" "`Cuotas_ISSSTE'[1,1]" "`Cuotas_ISSSTE'[1,2]" "`Cuotas_ISSSTE'[1,1]/`mattot'[1,1]*100" "`Cuotas_ISSSTE'[1,3]"
		local n = 0
		foreach rot in "aportaciones al ISSSTE" "subsidio a las tarifas eléctricas" "diferencia sin identificar" {
			local ++n
			noisily _log cuadro fila "· de esas, `rot'" "`Neteo'[1,`n']" "`Neteo'[1,`n']/`Cuotas_ISSSTE'[1,1]*`Cuotas_ISSSTE'[1,2]" "`Neteo'[1,`n']/`mattot'[1,1]*100" "`Neteo'[1,`n']/`Cuotas_ISSSTE'[1,1]*`Cuotas_ISSSTE'[1,3]"
		}
	}
	if `Aportaciones_Federacion'[1,1] != 0 {
		noisily _log cuadro fila "(-) Aportaciones a la seguridad social" "`Aportaciones_Federacion'[1,1]" "`Aportaciones_Federacion'[1,2]" "`Aportaciones_Federacion'[1,1]/`mattot'[1,1]*100" "`Aportaciones_Federacion'[1,3]"
	}
	if `Cuotas_ISSSTE'[1,1] != 0 | `Aportaciones_Federacion'[1,1] != 0 {
		noisily _log cuadro fila "(=) Gasto neto" "`mattot'[1,1]-`Cuotas_ISSSTE'[1,1]-`Aportaciones_Federacion'[1,1]" "`mattot'[1,2]-`Cuotas_ISSSTE'[1,2]-`Aportaciones_Federacion'[1,2]" "(`mattot'[1,1]-`Cuotas_ISSSTE'[1,1]-`Aportaciones_Federacion'[1,1])/`mattot'[1,1]*100" "`mattot'[1,3]-`Cuotas_ISSSTE'[1,3]-`Aportaciones_Federacion'[1,3]", sep negrita
	}
	noisily _log cuadro print, titulo("A. Gasto bruto `anio' por `by' y conciliación a gasto neto") unidad("`currency', miles de millones; per cápita en `currency'") ref("runbook §9")


	**********************************************************************
	** 5.2 B. Crecimiento `desde'-`anio' por grupo resumido               **
	** (el dataset resumido —cuotas ISSSTE en negativo, grupos < minimum   **
	**  agregados, balanceado por reshape— es el que consumen los graficos **
	**  y los r() por rubro: name, namePIB, nameTot, namePC, nameC, Ename) **
	**********************************************************************
	replace gasto = -gasto if lower(resumido) == "cuotas issste"
	replace gastoR = -gastoR if lower(resumido) == "cuotas issste"
	replace gastoPIB = -gastoPIB if lower(resumido) == "cuotas issste"
	replace gastoPC = -gastoPC if lower(resumido) == "cuotas issste"
	
	replace gasto = 0 if gasto == .
	replace gastoR = 0 if gastoR == .
	replace gastoPIB = 0 if gastoPIB == .
	replace gastoPC = 0 if gastoPC == .

	rename resumido resumido2
	replace resumido2 = strtoname(resumido2)
	replace resumido2 = substr(resumido2,1,24)
	collapse (sum) gasto gastoPIB gastoR gastoPC (max) pibY deflator lambda Poblacion if transf_gf == 0, by(anio resumido2)
	reshape wide gasto*, i(anio) j(resumido2) string
	reshape long
	replace resumido2 = subinstr(resumido2,"_"," ",.)
	encode resumido2, g(resumido)
	local nyears = `aniovp'-`desde'
	
	* Anio base: matrices por posicion k (el reshape balancea los grupos,
	* asi que la k-esima fila de `desde' y de `anio' es el mismo grupo) *
	local haspre = 0
	capture tabstat gastoR gastoPIB if anio == `desde', by(resumido) stat(sum) f(%20.1fc) save missing
	if _rc == 0 & "`pibYR`desde''" != "" {
		local haspre = 1
		tempname pregastot
		matrix `pregastot' = r(StatTotal)
		local k = 1
		while `"`=r(name`k')'"' != "." {
			tempname pre`k'
			matrix `pre`k'' = r(Stat`k')
			local ++k
		}
		local gpib = ((`pibYR`anio''/`pibYR`desde'')^(1/`nyears')-1)*100
	}

	capture tabstat gasto gastoPIB gastoR gastoPC if anio == `anio', by(resumido) stat(sum) f(%20.1fc) save missing
	tempname mattot
	if _rc == 0 {
		matrix `mattot' = r(StatTotal)
	}
	else {
		matrix `mattot' = J(1,4,0)
	}

	if `haspre' {
		noisily _log cuadro clear
		noisily _log cuadro col, titulo("Concepto") flex
		noisily _log cuadro col, titulo("`desde' % PIB") fmt(%7.3f)
		noisily _log cuadro col, titulo("`anio' % PIB") fmt(%7.3f)
		noisily _log cuadro col, titulo("Dif pp") fmt(%7.3f)
		noisily _log cuadro col, titulo("Crec. real %") fmt(%7.3f)
		noisily _log cuadro col, titulo("Elasticidad") fmt(%7.3f)
	}

	local k = 1
	while `"`=r(name`k')'"' != "." {
		tempname mat`k'
		matrix `mat`k'' = r(Stat`k')
		
		if `mat`k''[1,1] == . {
			matrix `mat`k'' = J(1,4,0)
		}

		* Display text *
		local disptext = r(name`k')
		local disptext = subinstr(`"`disptext'"',"á","a",.)
		local disptext = subinstr(`"`disptext'"',"é","e",.)
		local disptext = subinstr(`"`disptext'"',"í","i",.)
		local disptext = subinstr(`"`disptext'"',"ó","o",.)
		local disptext = subinstr(`"`disptext'"',"ú","u",.)
		local disptext = subinstr(`"`disptext'"',"ñ","n",.)
		local disptext = subinstr(`"`disptext'"',"ü","u",.)
		local disptext = ustrregexra(`"`disptext'"',`"[^a-zA-Z0-9 ]"',"")
		if `lowername' local disptext = lower(`"`disptext'"')
		local name = strtoname(`"`disptext'"')

		* Returns de nivel *
		return scalar `name' = `mat`k''[1,1]
		return scalar `name'PIB = `mat`k''[1,2]
		return scalar `name'Tot = `mat`k''[1,1]/`mattot'[1,1]*100
		return scalar `name'PC = `mat`k''[1,4]
		local divResumido `"`divResumido' `name'"'

		* Crecimiento real (geometrico) y elasticidad, si hay anio base *
		if `haspre' {
			capture confirm matrix `pre`k''
			if _rc != 0 {
				tempname pre`k'
				matrix `pre`k'' = J(1,2,0)
			}
			local g = (abs(`mat`k''[1,3]/`pre`k''[1,1])^(1/`nyears')-1)*100
			return scalar `name'C = `g'
			if `gpib' != 0 {
				return scalar E`name' = `g'/`gpib'
			}
			noisily _log cuadro fila `"(+) `disptext'"' "`pre`k''[1,2]" "`mat`k''[1,2]" "`mat`k''[1,2]-`pre`k''[1,2]" "`g'" "cond(`gpib' != 0, `g'/`gpib', .)"
		}
		local ++k
	}
	return local divResumido `"`divResumido'"'

	return scalar Gasto_neto = `mattot'[1,1]
	return scalar Gasto_netoPIB = `mattot'[1,2]
	return scalar Gasto_netoPC = `mattot'[1,4]
	if `haspre' {
		local gtot = ((`mattot'[1,3]/`pregastot'[1,1])^(1/`nyears')-1)*100
		return scalar Gasto_netoC = `gtot'
		if `gpib' != 0 {
			return scalar EGasto_neto = `gtot'/`gpib'
		}
		noisily _log cuadro fila "(=) Gasto neto" "`pregastot'[1,2]" "`mattot'[1,2]" "`mattot'[1,2]-`pregastot'[1,2]" "`gtot'" "cond(`gpib' != 0, `gtot'/`gpib', .)", sep negrita
		noisily _log cuadro nota "PIB real: `=strtrim(string(`gpib', "%5.3f"))' % anual (`desde'-`anio'); crecimientos sobre el gasto real (deflactor `aniovp'); elasticidad = crecimiento / crecimiento del PIB"
		noisily _log cuadro print, titulo("B. Crecimiento real `desde'-`anio' del gasto neto, grupos resumidos") unidad("% del PIB; % anual") ref("runbook §9")
	}

	tempname Resumido_total
	matrix `Resumido_total' = r(StatTotal)
	return scalar Resumido_total = `Resumido_total'[1,1]


	*******************
	*** 5. Gráficos ***
	*******************
	preserve
	if "`nographs'" != "nographs" & "$nographs" == "" {

		* Normalizar valores a billones *
		*replace gasto=gasto/deflator/1000000000000
		*replace monto=monto/deflator/1000000000000

		collapse (sum) gasto gastoR gastoPIB (max) pibY deflator if anio >= `desde', by(anio resumido)
		levelsof resumido, local(lev_resumido)

		foreach k of local lev_resumido {
			local legend`k' : label resumido `k'
			if "`legend`k''" == "Cuotas ISSSTE" | "`legend`k''" == "cuotas issste" {
				replace resumido = -1 if resumido == `k'
				label define resumido -1 "Cuotas ISSSTE", add
				*label define resumido 1 `"< `=string(`minimum',"%5.1fc")'% PIB"', modify
			}
		}
		
		* Ciclo para poner los paréntesis (% del total) en el legend *
		tabstat gastoPIB if anio == `anio', by(resumido) stat(sum) f(%20.0fc) save
		tempname SUM
		matrix `SUM' = r(StatTotal)

		levelsof resumido if resumido != -1, local(lev_resumido)
		local totlev = 0
		foreach k of local lev_resumido {
			local ++totlev
			tempname SUM`totlev'
			matrix `SUM`totlev'' = r(Stat`totlev')

			local legend`k' : label resumido `k'
			local legend`k' = substr("`legend`k''",1,20)
			local legend = `"`legend' label(`totlev' "{bf:`legend`k''}")"'  
			//"(`=string(`SUM`totlev''[1,1]/`SUM'[1,1]*100,"%7.1fc")'%)"
			
			tempvar gastoPIB`k' connectedPIB`k' connectedTOT`k'
			egen `gastoPIB`k'' = sum(gastoPIB) if resumido >= `k', by(anio)
			replace `gastoPIB`k'' = 0 if `gastoPIB`k'' == .
			label var `gastoPIB`k'' "`legend`k''"

			egen `connectedTOT`k'' = sum(gastoR), by(anio)
			g `connectedPIB`k'' = gastoR/`connectedTOT`k''*100 if resumido == `k'
			format `gastoPIB`k'' `connectedPIB`k'' %7.1fc

			local extras = `"`extras' (bar `gastoPIB`k'' anio if anio <= `anio' & resumido == `k', mlabpos(6) mlabcolor("111 111 111") barwidth(.8)) "'
		}
		*local legend `"`legend' label(`=`totlev'+1' "Gasto total")"'
		
		* Ciclo para determinar el orden de mayor a menor, según gastoneto *
		tempvar ordervar
		bysort anio: g `ordervar' = _n
		gsort -anio -gasto
		forvalues k=1(1)`=_N'{
			if anio[`k'] == `anio' {
				*local order "`order' `=`ordervar'[`k']'"
			}
		}
		sort anio resumido

		tempvar gastobar gastoline gastoby
		g `gastobar' = gastoR
		replace `gastobar' = 0 if `gastobar' == .

		egen `gastoby' = sum(gasto), by(anio)
		g `gastoline' = `gastoby'/(pibY)*100
		format gasto* `gastobar' `gastoline' `gastoby' %15.1fc
		label var `gastoline' "Como % del PIB"

		* Información agregada *
		egen gastoPIBTOT = sum(gastoPIB), by(anio)
		format gastoPIBTOT %7.1fc


		***********
		** Texto **
		* Máximo *
		tabstat gastoPIBTOT `gastoline', stat(max) by(anio) save
		tempname maxPIBTOT
		matrix `maxPIBTOT' = r(StatTotal)

		* Inicial *
		tempname iniPIBTOT
		capture tabstat gastoPIBTOT if anio == `desde', stat(max) save by(anio)
		if _rc == 0 {
			matrix `iniPIBTOT' = r(StatTotal)
		}
		else {
			matrix `iniPIBTOT' = J(1,1,0)
		}

		* Final *
		tabstat gastoPIBTOT if anio == `anio', stat(max) save by(anio)
		tempname finPIBTOT
		matrix `finPIBTOT' = r(StatTotal)

		* Cambios * 
		if (`finPIBTOT'[1,1]-`iniPIBTOT'[1,1]) > 0 {
			local cambio = "aumentó"
		}
		else {
			local cambio = "disminuyó"
		}

		* Define color intensity based on highlight option *
		local int1 = cond(`highlight' == 0 | `highlight' == 1, "100", "30")
		local int2 = cond(`highlight' == 0 | `highlight' == 2, "100", "30")
		local int3 = cond(`highlight' == 0 | `highlight' == 3, "100", "30")
		local int4 = cond(`highlight' == 0 | `highlight' == 4, "100", "30")
		local int5 = cond(`highlight' == 0 | `highlight' == 5, "100", "30")
		local int6 = cond(`highlight' == 0 | `highlight' == 6, "100", "30")
		local int7 = cond(`highlight' == 0 | `highlight' == 7, "100", "30")
		local int8 = cond(`highlight' == 0 | `highlight' == 8, "100", "30")
		local int9 = cond(`highlight' == 0 | `highlight' == 9, "100", "30")
		local int10 = cond(`highlight' == 0 | `highlight' == 10, "100", "30")
		
		graph bar gastoPIB if anio <= `anio', ///
			over(resumido, sort(1) descending) over(anio, gap(25)) ///
			stack asyvars outergap(0) ///
			bar(1, color("255 189 0%`int1'")) ///
			bar(2, color("209 212 32%`int2'")) ///
			bar(3, color("57 197 183%`int3'")) ///
			bar(4, color("255 55 0%`int4'")) ///
			bar(5, color("0 150 200%`int5'")) ///
			bar(6, color("226 228 99%`int6'")) ///
			bar(7, color("224 97 95%`int7'")) ///
			bar(8, color("255 128 0%`int8'")) ///
			bar(9, color("103 222 86%`int9'")) ///
			bar(10, color("150 6 92%`int10'")) ///
			name(gastos`by'PIB, replace) ///
			title("`graphtitle'") ///
			ylabel(, format(%7.1fc) labsize(small)) ///
			ytitle("% PIB") ///
			blabel(bar, format(%5.1fc) size(medsmall)) ///
			legend(on position(6) rows(`rows') cols(`cols') /*`legend' order(`order')*/ justification(left)) ///
			/// Added text 
			///text(`=recaudacionPIBTOT[1]' `=anio[1]' "{bf:% PIB}", placement(6)) ///
			///text(`=`recaudacionline'[1]' `=anio[1]' "{bf:% LIF}", placement(6) yaxis(2)) ///
			///caption("{bf:Fuente}: Elaborado por el CIEP, con informaci{c o'}n de SHCP/EOFP, INEGI/BIE y $paqueteEconomico.") ///
			b1title("De `desde' a `anio', el {bf:gasto `cambio' `=string(abs(`finPIBTOT'[1,1]-`iniPIBTOT'[1,1]),"%7.1fc")'} puntos porcentuales del PIB.")

		/*grc1leg ///
		///graph combine ///
		ingresos`by'PIB ingresosMXN`by' , ///
			title("{bf:`graphtitle'}") ///
			caption("Fuente: Elaborado por el CIEP, con informaci{c o'}n de SHCP/EOFP, INEGI/BIE y $paqueteEconomico.") ///
			name(ingresos`by', replace) xcommon */

		*capture window manage close graph ingresosMXN`by'
		*capture window manage close graph ingresos`by'PIB
	
		graph save gastos`by'PIB "${SIMROOT}/users/$id/graphs/gastos`by'PIB", replace
		if "$export" != "" {
			graph export "$export/gastos`by'PIB.png", as(png) name("gastos`by'PIB") replace
		}
	}
	restore



	**********/
	*** END ***
	***********
	capture drop __*
	timer off 5
	timer list 5
	noisily _log tiempo, timer(5) texto("PEF")
}
end





*************************
****                 ****
**** UpdatePEF.do    ****
**** De .xlsx a .dta ****
****                 ****
*************************
program define UpdatePEF

	*************************
	*** 1. BASES DE DATOS ***
	*************************
	* 1.1. Descargar archivos *
	capture confirm file "${SIMROOT}/raw/temp/prePEF.dta"
	if _rc != 0 {
		* Asegurar que los assets esten descargados: TODOS los que el manifest
		* declara bajo raw/PEFs/ (CP/PEF/PPEF por anio, Diccionario; CuotasISSSTE *
		* sigue declarado, pero ya no se lee).                                   *
		* La lista se DERIVA del manifest — hasta v8.3.0 era un foreach tecleado
		* a mano desde v7.0 y dejo fuera PPEF.2027.xlsx y Diccionario.csv: el
		* modulo descubre anios con `dir raw/PEFs`, asi que un asset no pedido
		* simplemente no existia, sin error (2026-09-14, v8.3.1). *
		ensure_asset, dir(raw/PEFs)
		* Prioridad por año: CP (Cuenta Publica, ejercido) > PEF (aprobado) >    *
		* PPEF (proyecto). Si coexisten dos versiones del mismo año, se usa la  *
		* de mayor prioridad y se avisa; asi no se duplica el año ni hay que    *
		* borrar xlsx a mano cuando llega la CP.                                *
		local todos: dir "${SIMROOT}/raw/PEFs" files "*.xlsx"
		local archivos
		foreach k of local todos {
			* Archivos de bloqueo de Excel (~$nombre.xlsx): el xlsx esta abierto. *
			* macval() evita que Stata expanda el "$" como macro global.         *
			if strpos(`"`macval(k)'"', "~$") == 1 {
				noisily di in g "Omitiendo archivo de bloqueo de Excel (cerrar el xlsx abierto)."
				continue
			}
			* CuotasISSSTE.xlsx ya no se lee (30-dic-2026): era una cifra por año, *
			* escrita a mano. Ahora se calcula (_PEFaportaciones, seccion 5).     *
			if `"`k'"' == "CuotasISSSTE.xlsx" {
				continue
			}
			if regexm(`"`k'"', "^(CP|PEF|PPEF) ([0-9][0-9][0-9][0-9])\.xlsx$") {
				local tipo = regexs(1)
				local yr = regexs(2)
				local mejor "`tipo'"
				foreach t in CP PEF PPEF {
					if `: list posof `"`t' `yr'.xlsx"' in todos' > 0 {
						local mejor "`t'"
						continue, break
					}
				}
				if "`tipo'" != "`mejor'" {
					noisily di in g "Omitiendo " in y "`k'" in g ": lo supersede " in y "`mejor' `yr'.xlsx" in g "."
					continue
				}
			}
			local archivos `"`archivos' `"`k'"'"'
		}

		foreach k of local archivos {

			* 1.1 Importar el archivo `k'.xlsx (Cuenta Pública) *
			* Deteccion de la hoja de datos: SHCP publica algunas CPs con hojas   *
			* pivote adicionales (p.ej. el archivo pristino de CP 2013 trae una   *
			* hoja pivote ANTES de la hoja de datos). Se elige la hoja con mas    *
			* filas; NO se depende de que el xlsx local este curado a mano.       *
			noisily di in g "Importando: " in y "`k'"
			tokenize `k'
			import excel "${SIMROOT}/raw/PEFs/`k'", describe
			local hoja = r(worksheet_1)
			if r(N_worksheet) > 1 {
				local nsheets = r(N_worksheet)
				forvalues s = 1/`nsheets' {
					local ws`s' = r(worksheet_`s')
					local rg`s' = r(range_`s')
				}
				local maxfilas = 0
				forvalues s = 1/`nsheets' {
					local filas = 0
					if regexm("`rg`s''", "[A-Z]+([0-9]+)$") {
						local filas = real(regexs(1))
					}
					if `filas' > `maxfilas' {
						local maxfilas = `filas'
						local hoja "`ws`s''"
					}
				}
				noisily di in g "  hoja de datos: " in y "`hoja'" in g " (de `nsheets' hojas)"
			}
			import excel "${SIMROOT}/raw/PEFs/`k'", clear firstrow case(lower) allstring sheet("`hoja'")
			capture drop v*

			* 1.2 Limpiar observaciones: filas sin CICLO (CP 2022 trae 1,000 vacias) *
			capture confirm variable ciclo
			if _rc != 0 {
				noisily di as error "ALARMA UpdatePEF (`k'): el archivo no trae la columna CICLO."
				error 459
			}
			quietly count if trim(ciclo) == ""
			if r(N) > 0 {
				noisily di in g "  filas sin CICLO eliminadas: " in y r(N)
				drop if trim(ciclo) == ""
			}

			* 1.3 Homologar nombres de columna al layout canonico y validar *
			* (diccionario unico para todos los layouts SHCP 2013-2027; una  *
			* columna desconocida o una canonica faltante DETIENE el proceso) *
			_PEFhomologa, archivo(`"`k'"')

			* 1.4 Limpiar valores: montos numericos, caracteres raros, codigos *
			_PEFlimpia, archivo(`"`k'"')

			* 1.5 Save *
			tempfile `=strtoname("`k'")'				// strtoname convierte el texto en Stata var_type_name
			save ``=strtoname("`k'")''
		}

		* Cuarto, loop para unir los archivos ya limpios y en formato Stata *
		local j = 0
		foreach k of local archivos {
		*foreach k in "CP 2019" {					// <-- Dejar para hacer pruebas
			noisily di in g "Appending: " in y "`k'"
			if `j' == 0 {
				use ``=strtoname("`k'")'', clear
				local ++j
			}
			else {
				capture append using ``=strtoname("`k'")''
				if _rc != 0 {
					local rc = _rc
					noisily di as error "ALARMA UpdatePEF: fallo el append de `k' (error r(`rc')). Tipos en conflicto:"
					_PEFtipos using ``=strtoname("`k'")''
					error `rc'
				}
			}
		}

		* Un renglon por año para las aportaciones al ISSSTE (ramo -1), sin monto: *
		* _PEFaportaciones lo calcula en la seccion 5 y lo parte en tres renglones *
		* (variable neteo, 30-dic-2026). desc_ramo conserva la                    *
		* escritura que ya tenia, porque r() de by(ramo) sale de ella.           *
		foreach v in proyecto aprobado ejercido {
			capture confirm variable `v', exact
			if _rc != 0 {
				g double `v' = .
			}
		}
		levelsof anio, local(aniosPEF)
		foreach a of local aniosPEF {
			set obs `=_N+1'
			replace anio = `a' in `=_N'
			replace ramo = "-1" in `=_N'
			replace desc_ramo = "Cuotas Issste" in `=_N'
		}

		* Quinto, verificar comparabilidad intertemporal (año por año) *
		_PEFverifica


		***********************************
		***                             ***
		*** 2. HOMOLOGACION DE TÉRMINOS ***
		***                             ***
		***********************************

		** 2.1 Finalidad **
		replace desc_finalidad = "Otras" if finalidad == 4
		capture labmask finalidad, values(desc_finalidad)
		if _rc == 199 {
			net install labutil.pkg
			labmask finalidad, values(desc_finalidad)
		}
		drop desc_finalidad

		** 2.2 Ramo **
		replace ramo = "50" if ramo == "GYR"
		replace ramo = "51" if ramo == "GYN"
		replace ramo = "52" if ramo == "TZZ" | ur == "Tzz"	// ur viene en Title Case (limpieza 1.4)
		replace ramo = "53" if ramo == "TOQ" | ur == "Toq"
		destring ramo, replace

		replace desc_ramo = "Oficina de la Presidencia de la República" if ramo == 2
		replace desc_ramo = "Agricultura y Desarrollo Rural" if ramo == 8
		replace desc_ramo = "Infraestructura, Comunicaciones y Transportes" if ramo == 9
		replace desc_ramo = "Desarrollo Agrario, Territorial y Urbano" if ramo == 15
		replace desc_ramo = "Bienestar" if ramo == 20
		replace desc_ramo = "Instituto Nacional Electoral" if ramo == 22
		replace desc_ramo = "Anticorrupción y Buen Gobierno" if ramo == 27
		replace desc_ramo = "Tribunal Federal de Justicia Administrativa" if ramo == 32
		replace desc_ramo = "Seguridad y Protección Ciudadana" if ramo == 36
		replace desc_ramo = "Humanidades, Ciencias, Tecnologías e Innovación" if ramo == 38
		replace desc_ramo = "Instituto Nacional de Transparencia, Acceso a la Información y Protección de Datos Personales" if ramo == 44
		replace desc_ramo = "Petróleos Mexicanos" if ramo == 52
		replace desc_ramo = "Comisión Federal de Electricidad" if ramo == 53
		*replace desc_ramo = lower(desc_ramo)

		labmask ramo, values(desc_ramo)
		drop desc_ramo

		** 2.3 Descripción Entidad Federativa **
		capture replace desc_entidad = trim(desc_entidad)
		if _rc != 0 {
			g desc_entidad = ""
			g entidad = .
		}
		replace entidad = 34 if entidad == .
		replace desc_entidad = "Aguascalientes" if entidad == 1
		replace desc_entidad = "Baja California" if entidad == 2
		replace desc_entidad = "Baja California Sur" if entidad == 3
		replace desc_entidad = "Campeche" if entidad == 4
		replace desc_entidad = "Coahuila" if entidad == 5
		replace desc_entidad = "Colima" if entidad == 6
		replace desc_entidad = "Chiapas" if entidad == 7
		replace desc_entidad = "Chihuahua" if entidad == 8
		replace desc_entidad = "Ciudad de México" if entidad == 9
		replace desc_entidad = "Durango" if entidad == 10
		replace desc_entidad = "Guanajuato" if entidad == 11
		replace desc_entidad = "Guerrero" if entidad == 12
		replace desc_entidad = "Hidalgo" if entidad == 13
		replace desc_entidad = "Jalisco" if entidad == 14
		replace desc_entidad = "Estado de México" if entidad == 15
		replace desc_entidad = "Michoacán" if entidad == 16
		replace desc_entidad = "Morelos" if entidad == 17
		replace desc_entidad = "Nayarit" if entidad == 18
		replace desc_entidad = "Nuevo León" if entidad == 19
		replace desc_entidad = "Oaxaca" if entidad == 20
		replace desc_entidad = "Puebla" if entidad == 21
		replace desc_entidad = "Querétaro" if entidad == 22
		replace desc_entidad = "Quintana Roo" if entidad == 23
		replace desc_entidad = "San Luis Potosí" if entidad == 24
		replace desc_entidad = "Sinaloa" if entidad == 25
		replace desc_entidad = "Sonora" if entidad == 26
		replace desc_entidad = "Tabasco" if entidad == 27
		replace desc_entidad = "Tamaulipas" if entidad == 28
		replace desc_entidad = "Tlaxcala" if entidad == 29
		replace desc_entidad = "Veracruz" if entidad == 30
		replace desc_entidad = "Yucatán" if entidad == 31
		replace desc_entidad = "Zacatecas" if entidad == 32
		replace desc_entidad = "En El Extranjero" if entidad == 33
		replace desc_entidad = "No Distribuible Geográficamente" if entidad == 34
		labmask entidad, values(desc_entidad)
		drop desc_entidad

		** 2.4 Capítulo de gasto **
		capture drop capitulo
		g capitulo = substr(string(objeto),1,1) if objeto != -1
		destring capitulo, replace
		replace capitulo = -1 if ramo == -1

		label define capitulo 1 "Servicios personales" 2 "Materiales y suministros" ///
			3 "Gastos generales" 4 "Subsidios y transferencias" ///
			5 "Bienes muebles e inmuebles" 6 "Obras públicas" 7 "Inversión financiera" ///
			8 "Participaciones y aportaciones" 9 "Deuda pública" -1 "Cuotas ISSSTE"
		label values capitulo capitulo

		** 2.5 Tipo de ramo **
		g ramo_tipo = .
		replace ramo_tipo = -1 if ramo == -1
		replace ramo_tipo = 1 if ramo == 1 | ramo == 3 | ramo == 22 | ramo == 32 | ramo == 35 ///
			| ramo == 40 | ramo == 41 | ramo == 42 | ramo == 43 | ramo == 44
		replace ramo_tipo = 2 if ramo == 19 | ramo == 23 | ramo == 25  | ramo == 33
		replace ramo_tipo = 3 if ramo == 50 | ramo == 51
		replace ramo_tipo = 4 if (ramo == 52 | ramo == 53) & capitulo != 9
		replace ramo_tipo = 5 if ramo == 2 | ramo == 4 | ramo == 5 | ramo == 6  | ramo == 7  ///
			| ramo == 8  | ramo == 9 | ramo == 10 | ramo == 11  | ramo == 12  | ramo == 13  ///
			| ramo == 14 | ramo == 15 | ramo == 16  | ramo == 17  | ramo == 18  | ramo == 20 ///
			| ramo == 21 | ramo == 27  | ramo == 31  | ramo == 36  | ramo == 37 | ramo == 38 ///
			| ramo == 45  | ramo == 46 | ramo == 47  | ramo == 48
		replace ramo_tipo = 6 if ramo == 24 | ramo == 28 | ramo == 30 | ramo == 34 
		replace ramo_tipo = 7 if (ramo == 52 | ramo == 53) & (capitulo == 9)

		label define tipos_ramo -1 "Cuotas al ISSSTE" 1 "Ramos autónomos" 2 "Ramos generales programables" ///
			3 "Entidades de control directo" 4 "Empresas Productivas del Estado" ///
			5 "Ramos administrativos" 7 "Gasto no programable de las empresas productivas del estado" ///
			6 "Gasto no programable del gobierno federal"
		label values ramo_tipo tipos_ramo

		** 2.6 Encode y agregar Cuotas ISSSTE **
		foreach k of varlist desc_* {

			if "`k'" == "desc_pp" {
				continue
			}
		
			rename `k' `k'2
			encode `k'2, g(`k')
			drop `k'2	

			//replace `k' = -1 if `k' == .
			label define `k' -1 "Cuotas ISSSTE", add
		}


		*********************************
		***                           ***
		*** 3. ESTADÍSTICAS OPORTUNAS ***
		***                           ***
		*********************************
		* CONGELADO (v8.1): el bloque completo de Estadisticas Oportunas       *
		* (3.1, 3.2 y 3.3) se comenta y revive junto. Los mapeos 3.1/3.2       *
		* dependian de los codigos del encode de desc_funcion, que cambian     *
		* con cada categoria nueva (deriva alfabetica); al revivirlo, anclar   *
		* a finalidad/funcion (CONAC) o a strings normalizados.                *
		/*
		** 3.1 Función **
		g serie_desc_funcion = "XKG0116" if desc_funcion == -1
		replace serie_desc_funcion = "XAC23" if desc_funcion == 1
		replace serie_desc_funcion = "XOA0424" if desc_funcion == 2
		replace serie_desc_funcion = "XOA0423" if desc_funcion == 3
		replace serie_desc_funcion = "XOA0410" if desc_funcion == 4
		replace serie_desc_funcion = "XOA0412" if desc_funcion == 5
		replace serie_desc_funcion = "XOA0430" if desc_funcion == 6
		replace serie_desc_funcion = "XOA0425" if desc_funcion == 7
		replace serie_desc_funcion = "XOA0428" if desc_funcion == 8
		replace serie_desc_funcion = "XOA0408" if desc_funcion == 9
		replace serie_desc_funcion = "XOA0419" if desc_funcion == 10
		replace serie_desc_funcion = "XOA0407" if desc_funcion == 11
		replace serie_desc_funcion = "XOA0402" if desc_funcion == 12
		replace serie_desc_funcion = "XOA0426" if desc_funcion == 13
		replace serie_desc_funcion = "XOA0431" if desc_funcion == 14
		replace serie_desc_funcion = "XOA0421" if desc_funcion == 15
		replace serie_desc_funcion = "XOA0413" if desc_funcion == 16
		replace serie_desc_funcion = "XOA0415" if desc_funcion == 17
		replace serie_desc_funcion = "XOA0420" if desc_funcion == 18
		replace serie_desc_funcion = "XOA0418" if desc_funcion == 19
		replace serie_desc_funcion = "XOA0409" if desc_funcion == 20
		replace serie_desc_funcion = "XOA0417" if desc_funcion == 21
		replace serie_desc_funcion = "XAC2120" if desc_funcion == 22
		replace serie_desc_funcion = "XOA0411" if desc_funcion == 23
		replace serie_desc_funcion = "XAC21" if desc_funcion == 24
		replace serie_desc_funcion = "XAC2800" if desc_funcion == 25
		replace serie_desc_funcion = "XOA0427" if desc_funcion == 26
		replace serie_desc_funcion = "XOA0429" if desc_funcion == 27
		replace serie_desc_funcion = "XOA0416" if desc_funcion == 28

		** 3.2 Ramo **
		g serie_ramo = "XKG0116" if ramo == -1
		replace serie_ramo = "XDB54" if ramo ==1
		replace serie_ramo = "XAC4210" if ramo == 2
		replace serie_ramo = "XDB55" if ramo == 3
		replace serie_ramo = "XAC4220" if ramo == 4
		replace serie_ramo = "XAC4230" if ramo == 5
		replace serie_ramo = "XAC4240" if ramo == 6
		replace serie_ramo = "XAC4250" if ramo == 7
		replace serie_ramo = "XAC4260" if ramo == 8
		replace serie_ramo = "XAC4270" if ramo == 9
		replace serie_ramo = "XAC4280" if ramo == 10
		replace serie_ramo = "XAC4290" if ramo == 11
		replace serie_ramo = "XAC4211" if ramo == 12
		replace serie_ramo = "XAC4212" if ramo == 13
		replace serie_ramo = "XAC4213" if ramo == 14
		replace serie_ramo = "XAC4214" if ramo == 15
		replace serie_ramo = "XAC4215" if ramo == 16
		replace serie_ramo = "XAC4216" if ramo == 17
		replace serie_ramo = "XAC4217" if ramo == 18
		replace serie_ramo = "XAC4218" if ramo == 19
		replace serie_ramo = "XAC4219" if ramo == 20
		replace serie_ramo = "XAC4310" if ramo == 21
		replace serie_ramo = "XDB56" if ramo == 22
		replace serie_ramo = "XAC4320" if ramo == 23
		replace serie_ramo = "XAC21" if ramo == 24
		replace serie_ramo = "XAC4330" if ramo == 25
		replace serie_ramo = "XAC4350" if ramo == 27
		replace serie_ramo = "XAC22" if ramo == 28
		replace serie_ramo = "XAC23" if ramo == 30
		replace serie_ramo = "XAC4370" if ramo == 31
		replace serie_ramo = "XAC4380" if ramo == 32
		replace serie_ramo = "XAC4390" if ramo == 33
		replace serie_ramo = "XAC2120" if ramo == 34
		replace serie_ramo = "XDB57" if ramo == 35
		replace serie_ramo = "XAC44" if ramo == 36
		replace serie_ramo = "XAC4410" if ramo == 37
		replace serie_ramo = "XAC4420" if ramo == 38
		replace serie_ramo = "XDB40" if ramo == 40
		replace serie_ramo = "XDB51" if ramo == 41
		replace serie_ramo = "XDB52" if ramo == 42
		replace serie_ramo = "XDB53" if ramo == 43
		replace serie_ramo = "XDB58" if ramo == 44
		replace serie_ramo = "XOA0832" if ramo == 45 | (ur == "C00" & ramo == 18)
		replace serie_ramo = "XOA0833" if ramo == 46 | (ur == "D00" & ramo == 18)
		replace serie_ramo = "XOA1013" if ramo == 47
		replace serie_ramo = "XOA1019" if ramo == 48
		replace serie_ramo = "XOA0145" if ramo == 50
		replace serie_ramo = "XOA0146" if ramo == 51
		replace serie_ramo = "XKC0131" if ramo == 52
		replace serie_ramo = "XOA0141" if ramo == 53
		*/

		compress
		save "${SIMROOT}/raw/temp/prePEF.dta", replace
	}

	/* 3.3 Datos Abiertos: PEFEstOpor.dta *
	levelsof serie_desc_funcion, local(serie)
	foreach k of local serie {
		noisily DatosAbiertos `k', nog

		rename clave_de_concepto serie
		keep anio serie nombre monto mes acum_prom

		tempfile `k'
		quietly save ``k''
	}

	** 2.1.1 Append **
	local j = 0
	foreach k of local serie {
		if `j' == 0 {
			use ``k'', clear
			local ++j
		}
		else {
			append using ``k''
		}
	}

	rename serie series
	encode series, generate(serie)
	drop series

	capture drop __*
	compress
	if `c(version)' > 13.1 {
		saveold "${SIMROOT}/master/GastoEstOpor.dta", replace version(13)
	}
	else {
		capture mkdir "${SIMROOT}/master/"
		save "${SIMROOT}/master/GastoEstOpor.dta", replace
	}*/

	***************************************/
	***                                  ***
	*** 4. Modulos SIMULADOR FISCAL CIEP ***
	***                                  ***
	****************************************
	use "${SIMROOT}/raw/temp/prePEF.dta", clear
	replace desc_funcion = -1 if ramo == -1


	**********************************************
	** 4.0 Verificador de deriva de catálogos   **
	**********************************************
	* Cinturon y tirantes (v8.1): las divisiones se anclan a los CODIGOS   *
	* oficiales (Clasificacion Funcional del Gasto del CONAC: pares        *
	* finalidad/funcion; y TIPOGASTO por prefijo de texto normalizado).    *
	* Por cada regla se verifica AQUI, año por año, que el texto publicado *
	* coincide con lo esperado. Un mismatch DETIENE el proceso con año y   *
	* texto encontrado: jamas clasificar en silencio con catalogo derivado.*
	tempvar vfun vtg
	decode desc_funcion, g(`vfun')
	replace `vfun' = strtrim(ustrlower(`vfun'))
	decode desc_tipogasto, g(`vtg')
	replace `vtg' = strtrim(ustrlower(`vtg'))

	* Toda observacion trae año (una hoja pivote importada por error no lo trae) *
	capture assert anio != .
	if _rc != 0 {
		noisily di as error "ALARMA UpdatePEF: observaciones sin anio (¿hoja pivote o archivo corrupto?)."
		error 459
	}

	levelsof anio, local(ANIOS)
	foreach a of local ANIOS {

		* CONAC finalidad 2 + funcion 3 = salud *
		capture assert `vfun' == "salud" if anio == `a' & finalidad == 2 & funcion == 3 & ramo != -1
		if _rc != 0 {
			noisily di as error "ALARMA UpdatePEF (`a'): finalidad 2 & funcion 3 deberia ser 'salud'. Encontrado:"
			noisily levelsof `vfun' if anio == `a' & finalidad == 2 & funcion == 3 & ramo != -1 & `vfun' != "salud"
			error 459
		}

		* CONAC finalidad 2 + funcion 5 = educación *
		capture assert `vfun' == "educación" if anio == `a' & finalidad == 2 & funcion == 5 & ramo != -1
		if _rc != 0 {
			noisily di as error "ALARMA UpdatePEF (`a'): finalidad 2 & funcion 5 deberia ser 'educación'. Encontrado:"
			noisily levelsof `vfun' if anio == `a' & finalidad == 2 & funcion == 5 & ramo != -1 & `vfun' != "educación"
			error 459
		}

		* CONAC finalidad 3 + funcion 3 = combustibles y energía *
		capture assert `vfun' == "combustibles y energía" if anio == `a' & finalidad == 3 & funcion == 3 & ramo != -1
		if _rc != 0 {
			noisily di as error "ALARMA UpdatePEF (`a'): finalidad 3 & funcion 3 deberia ser 'combustibles y energía'. Encontrado:"
			noisily levelsof `vfun' if anio == `a' & finalidad == 3 & funcion == 3 & ramo != -1 & `vfun' != "combustibles y energía"
			error 459
		}

		* TIPOGASTO: todo texto debe ser reconocido (corriente/capital/inversión/obra/part/pensiones) *
		capture assert strpos(`vtg',"gasto corriente") == 1 | strpos(`vtg',"gasto de capital") == 1 ///
			| strpos(`vtg',"gasto de inversión") == 1 | strpos(`vtg',"gasto de obra") == 1 ///
			| `vtg' == "participaciones" | `vtg' == "pensiones y jubilaciones" ///
			| `vtg' == "cuotas issste" | `vtg' == "" if anio == `a'
		if _rc != 0 {
			noisily di as error "ALARMA UpdatePEF (`a'): TIPOGASTO no reconocido (¿categoria nueva de SHCP?). Encontrado:"
			noisily levelsof `vtg' if anio == `a' & !(strpos(`vtg',"gasto corriente") == 1 ///
				| strpos(`vtg',"gasto de capital") == 1 | strpos(`vtg',"gasto de inversión") == 1 ///
				| strpos(`vtg',"gasto de obra") == 1 | `vtg' == "participaciones" ///
				| `vtg' == "pensiones y jubilaciones" | `vtg' == "cuotas issste" | `vtg' == "")
			error 459
		}
	}


	*******************
	** 4.1 Pensiones **
	// Pensiones contributivas
	g divCIEP = "Pensiones" if (substr(string(objeto),1,2) == "45" | substr(string(objeto),1,2) == "47")
	g divSIM = "Pensiones" if divCIEP == "Pensiones"

	// Pensión para adultos mayores
	replace divCIEP = "Pensión AM" if divCIEP == "" ///
		& (desc_pp == "Pensión para Adultos Mayores" ///
		| desc_pp == "Pensión para el Bienestar de las Personas Adultas Mayores" ///
		| desc_pp == "Pensión para el Bienestar de las Personas con Discapacidad Permanente")
	replace divSIM = "Pensiones" if divCIEP == "Pensión AM"


	***************
	** 4.2 Salud **
	* Salud = finalidad 2 & funcion 3 (Clasificacion Funcional del Gasto, CONAC) *
	replace divCIEP = "Salud" if divCIEP == "" ///
		& ((finalidad == 2 & funcion == 3) | ramo == 12 | ramo == 56)
	replace divCIEP = "Salud" if divCIEP == "" ///
		& (ramo == 50 | ramo == 51) & (pp == 4 | pp == 15 | pp == 8) & funcion == 8
	replace divCIEP = "Salud" if divCIEP == "" ///
		& ramo == 52 & ai == 231
	replace divCIEP = "Salud" if divCIEP == "" ///
		& ramo == 47 & ur == "Ayo"
	replace divCIEP = "Salud" if divCIEP == "" ///
		& ramo == 20 & pp == 317

	replace divSIM = "Salud" if divCIEP == "Salud"


	*****************
	** 4.3 Energía **
	* Combustibles y energía = finalidad 3 & funcion 3 (CONAC) *
	replace divCIEP = "Energía" if divCIEP == "" ///
		& (ramo == 18 | ramo == 45 | ramo == 46 | ramo == 52 | ramo == 53 ///
		| (ramo == 23 & finalidad == 3 & funcion == 3))

	replace divSIM = "Energía" if divCIEP == "Energía"


	***************************
	** 4.4 Costo de la deuda **
	replace divCIEP = "Costo de la deuda" if divCIEP == "" ///
		& capitulo == 9

	replace divSIM = "Costo de la deuda" ///
		if capitulo == 9


	*******************
	** 4.5 Educación **
	* Educación = finalidad 2 & funcion 5 (CONAC) *
	replace divCIEP = "Educación" if divCIEP == "" ///
		& ((finalidad == 2 & funcion == 5) | ramo == 11 | ramo == 48 | ramo == 38)

	replace divSIM = "Educación" if divCIEP == "Educación"


	*************************************
	** 4.6 Inversión e Infraestructura **
	* Inversión = TIPOGASTO de capital/inversión/obra, por prefijo del texto  *
	* normalizado (los codigos del encode derivan con cada categoria nueva;   *
	* todo texto no reconocido lo detiene el verificador 4.0)                 *
	replace divCIEP = "Otras inversiones" if divCIEP == "" ///
		& (strpos(`vtg',"gasto de capital") == 1 | strpos(`vtg',"gasto de inversión") == 1 | strpos(`vtg',"gasto de obra") == 1)

	replace divSIM = "Inversión" ///
		if (strpos(`vtg',"gasto de capital") == 1 | strpos(`vtg',"gasto de inversión") == 1 | strpos(`vtg',"gasto de obra") == 1)


	**********************
	** 4.7 Federalizado **
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (ramo == 28)                                        // Part
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (ramo == 33 | ramo == 25)                           // Aport
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (objeto == 43801)                                   // Convenios descentralizados
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (objeto == 85101)                                   // Convenios de reasignación
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (objeto == 43101 & ramo == 8 & pp == 263 & entidad != 34) // Convenios de reasignación
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (objeto == 46101 & ramo == 23 & pp == 80)           // FEIEF
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (ramo == 23 & pp == 4 & modalidad == "Y")           // FEIEF (Title Case: limpieza 1.4)
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (ramo == 23 & pp == 141)                            // FIES
	replace divCIEP = "Federalizado" if divCIEP == "" ///
		& (pp == 13 & (ramo == 12 | ramo == 47) & modalidad == "U") // INSABI/Seguro Popular/IMSS-Bienestar

	g divFEDE = "Participaciones" if (ramo == 28) // Part
	replace divFEDE = "Aportaciones" if (ramo == 33 | ramo == 25)    // Aport
	replace divFEDE = "Convenios" if (objeto == 43801 & ramo != 23)  // Convenios descentralizados
	replace divFEDE = "Convenios" if (objeto == 85101)               // Convenios de reasignación
	replace divFEDE = "Convenios" if (objeto == 43101 & ramo == 8 & pp == 263 & entidad != 34) // Convenios de reasignación
	replace divFEDE = "Subsidios" if (objeto == 46101 & ramo == 23 & pp == 80) // FEIEF
	replace divFEDE = "Subsidios" if (ramo == 23 & pp == 4 & modalidad == "Y") // FEIEF
	replace divFEDE = "Subsidios" if (ramo == 23 & pp == 141) // FIES
	replace divFEDE = "Subsidios" if (ramo == 23 & objeto == 43801)
	replace divFEDE = "Salud (federalizado)" if (pp == 13 & (ramo == 12 | ramo == 47) & modalidad == "U") // INSABI/Seguro Popular/IMSS-Bienestar


	**********************************
	** 4.8 Economía de los cuidados **
	replace divSIM = "Cuidados" if divSIM == "" & (ramo == 11 & pp == 312) | (ramo == 11 & pp == 31) ///
		| (ramo == 11 & pp == 66) ///
		| (ramo == 20 & pp == 174) | (ramo == 51 & pp == 48) | (ramo == 50 & pp == 7) ///
		| (ramo == 20 & pp == 241) ///
		| (ramo == 12 & pp == 41) | (ramo == 20 & pp == 3 & ur == "V3a") | (ramo == 33 & pp == 6) ///
		| (ramo == 4 & pp == 12  & ur == "V00") | (ramo == 51 & pp == 42) | (ramo == 12 & pp == 39) ///
		| (ramo == 12 & pp == 40) | (ramo == 11 & pp == 221) | (ramo == 25 & pp == 221) ///
		| (ramo == 51 & subfuncion == 3 & anio <= 2019) | (ramo == 20 & pp == 12 & anio >= 2019 & anio <= 2022)


	***************
	** 4.9 Otros **
	replace divCIEP = "Otros gastos" if divCIEP == ""
	replace divFEDE = "No federalizado" if divFEDE == ""
	replace divSIM = divCIEP if divSIM == ""


	************************
	** 4.10 Cuotas ISSSTE **
	foreach k in divCIEP divFEDE divSIM {
		replace `k' = "Cuotas ISSSTE" if ramo == -1
	}



	**************************
	***                    ***
	*** 5. NETEO DEL GASTO ***
	***                    ***
	**************************
	g byte transf_gf = (ramo == 19 & ur == "Gyn") | (ramo == 19 & ur == "Gyr")
	noisily _PEFaportaciones

	g double gasto = ejercido if ejercido != .
	replace gasto = aprobado if ejercido == . & aprobado != .
	replace gasto = proyecto if ejercido == . & aprobado == . & proyecto != .
	order transf_gf, after(gasto)

	g byte noprogramable = ramo == 28 | capitulo == 9
	replace noprogramable = 0 if ramo == -1
	label define noprogramable 1 "No programable" 0 "Programable" -1 "Cuotas ISSSTE"
	label values noprogramable noprogramable



	****************/
	***           ***
	*** 6. SAVING ***
	***           ***
	*****************
	format gasto ejercido aprobado %20.0fc
	capture order ejercido, last
	capture order aprobado modificado devengado pagado, last
	capture order proyecto, last
	capture drop __*
	compress
	capture mkdir "${SIMROOT}/master/"
	save "${SIMROOT}/master/PEF.dta", replace
end



****************************************************************
**** _PEFaportaciones: aportaciones al ISSSTE, por diferencia ****
****************************************************************
* Qué es: las «aportaciones al ISSSTE», como las llama Hacienda en la consolidación del gasto (Anexo 1 del decreto del PEF, renglón
*   «Neteo: Resta de: a) aportaciones ISSSTE; y, b) subsidios, transferencias y apoyos fiscales a las entidades de control directo y
*   empresas»). Las dependencias las pagan y el ISSSTE las vuelve a gastar: se restan para no contarlas dos veces. En el Simulador
*   aparecen como «Cuotas ISSSTE» (ramo -1); ese nombre y las llaves no cambian.
* Cómo se calcula, por año y momento (proyecto, aprobado, ejercido):
*   resta = gasto bruto del PEF, sin las transferencias del ramo 19 al IMSS y al ISSSTE (transf_gf), − gasto neto total.
*   El gasto neto total sale de 05_scripts/gasto-neto-total.csv, cada dato con su documento.
* Por qué así: no hay una serie oficial directa. Lo explicó Ricardo Cantú el 30-dic-2026. Antes se leía CuotasISSSTE.xlsx, una cifra
*   por año escrita a mano; 2025 ejercido repetía el aprobado.
* Tres renglones (30-dic-2026, decisión de Ricardo Cantú). La resta trae más que aportaciones, así que cada año lleva tres filas con
*   ramo -1, que la variable neteo distingue. Suman la resta: el gasto neto total no cambia.
*   1 Aportaciones al ISSSTE: partidas 14101, 14105, 16104, 16107, 83102, 83110, 83113 y 83116, sin las del propio ISSSTE (ramo 51).
*     Es lo que paga la dependencia, no la cuota que se retiene al trabajador. Traen cesantía y vejez; no traen el 2 % de retiro
*     (14301), ni vivienda (14201), ni ahorro solidario (14302).
*   2 Subsidio a las tarifas eléctricas: ramo 23, programa U129, desde 2016. La CFE lo recibe y lo vuelve a gastar; por eso Hacienda
*     lo resta (inciso b; Manual de Programación y Presupuesto 2025, Anexo 9). transf_gf no lo marca.
*   3 Diferencia sin identificar: lo que falta para llegar a la resta. En el proyecto y lo aprobado es cero, salvo 2014 aprobado; en lo
*     ejercido no: 13,026.7 millones en 2024. No se reparte ni se esconde.
*   Si los tres no suman la resta, a 1e-9, se detiene.
* Dónde se usa: PEF.ado (conciliación de bruto a neto; r(Cuotas_ISSSTE), el total; r(Neteo_aportaciones), r(Neteo_tarifas) y
*   r(Neteo_sin_identificar), los renglones), Households.do §1.3 y §6.1 (cuadro 3.2.1, solo las aportaciones), PerfilesSim.do §1.2 y §5
*   y FiscalGap.ado (gasto por divCIEP), estos dos con el total: divCIEP, divSIM y divFEDE dicen «Cuotas ISSSTE» en las tres filas.
* Si falta el gasto neto de un año con gasto bruto, avisa en rojo y deja vacío ese momento; gasto toma entonces el momento siguiente.
program define _PEFaportaciones

	* De una fila por año a tres. expand agrega las copias al final: el orden de las demás filas no cambia. *
	capture drop neteo
	tempvar copia
	quietly {
		g byte neteo = 1 if ramo == -1
		forvalues n = 2/3 {
			expand 2 if neteo == 1, generate(`copia')
			replace neteo = `n' if `copia' == 1
			drop `copia'
		}
	}
	capture label drop neteo
	label define neteo 1 "Aportaciones al ISSSTE" 2 "Subsidio a las tarifas eléctricas" 3 "Diferencia sin identificar"
	label values neteo neteo
	label var neteo "Renglones de «Cuotas ISSSTE» (ramo -1)"

	local csv "${SIMROOT}/05_scripts/gasto-neto-total.csv"
	capture confirm file "`csv'"
	if _rc != 0 {
		capture findfile gasto-neto-total.csv
		if _rc != 0 {
			noisily di as error "ALARMA UpdatePEF: falta 05_scripts/gasto-neto-total.csv; sin él no hay aportaciones al ISSSTE."
			error 601
		}
		local csv "`r(fn)'"
	}

	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Año") ancho(6)
	noisily _log cuadro col, titulo("Momento") flex
	noisily _log cuadro col, titulo("Gasto bruto") fmt(%12.1fc) escala(1e6)
	noisily _log cuadro col, titulo("Gasto neto") fmt(%12.1fc) escala(1e6)
	noisily _log cuadro col, titulo("Resta") fmt(%10.1fc) escala(1e6)
	noisily _log cuadro col, titulo("Al ISSSTE") fmt(%10.1fc) escala(1e6)
	noisily _log cuadro col, titulo("Tarifas") fmt(%10.1fc) escala(1e6)
	noisily _log cuadro col, titulo("Sin identificar") fmt(%10.1fc) escala(1e6)

	tempname bruto neto aport tarifas resto
	quietly levelsof anio if ramo != -1, local(anios)
	foreach a of local anios {
		foreach v in proyecto aprobado ejercido {
			quietly replace `v' = . if ramo == -1 & anio == `a'
			quietly summarize `v' if ramo != -1 & transf_gf == 0 & anio == `a', meanonly
			if r(N) == 0 | r(sum) == 0 {
				continue
			}
			scalar `bruto' = r(sum)
			mata: _pef_gasto_neto("`csv'", "`a'", "`v'", "`neto'")
			if `neto' >= . {
				noisily _log aviso, tipo(IMPORTANTE) texto("PEF `a' `v': falta el gasto neto total; aportaciones sin calcular") ref("gasto-neto-total.csv") rojo
				continue
			}
			if `bruto' <= `neto' {
				noisily di as error "ALARMA UpdatePEF (`a', `v'): el gasto neto total no es menor que el bruto; revisar gasto-neto-total.csv."
				error 459
			}
			quietly summarize `v' if inlist(objeto, 14101, 14105, 16104, 16107, 83102, 83110, 83113, 83116) & ramo != 51 & ramo != -1 & transf_gf == 0 & anio == `a', meanonly
			scalar `aport' = r(sum)
			quietly summarize `v' if ramo == 23 & modalidad == "U" & pp == 129 & transf_gf == 0 & anio == `a', meanonly
			scalar `tarifas' = r(sum)
			scalar `resto' = `bruto' - `neto' - `aport' - `tarifas'
			quietly replace `v' = cond(neteo == 1, `aport', cond(neteo == 2, `tarifas', `resto')) if ramo == -1 & anio == `a'
			quietly summarize `v' if ramo == -1 & anio == `a', meanonly
			if r(N) != 3 | reldif(r(sum), `bruto' - `neto') > 1e-9 {
				noisily di as error "ALARMA UpdatePEF (`a', `v'): los tres renglones de «Cuotas ISSSTE» no suman gasto bruto menos gasto neto."
				error 459
			}
			noisily _log cuadro fila "`a'" "`v'" "`bruto'" "`neto'" "`bruto'-`neto'" "`aport'" "`tarifas'" "`resto'"
		}
	}
	noisily _log cuadro nota "Gasto bruto sin las transferencias del ramo 19 al IMSS y al ISSSTE. Resta: gasto bruto menos gasto neto."
	noisily _log cuadro nota "Al ISSSTE: lo que pagan las dependencias. Tarifas: subsidio a las tarifas eléctricas, ramo 23, U129. Sin identificar: lo que falta para llegar a la resta."
	noisily _log cuadro print, titulo("«Cuotas ISSSTE»: la resta de Hacienda en tres renglones") unidad("millones de pesos") ref("gasto-neto-total.csv")
end

* _pef_gasto_neto: el gasto neto total de un año y momento, en el escalar destino; vacío si no hay renglón o dato. Dos renglones, error.
mata:
void _pef_gasto_neto(string scalar csv, string scalar anio, string scalar momento, string scalar destino)
{
	string colvector L
	L = cat(csv)
	L = select(L, strpos(L, anio + ";" + momento + ";") :== 1)
	if (rows(L) > 1) {
		errprintf("ALARMA UpdatePEF: gasto-neto-total.csv trae dos renglones de %s, %s.\n", anio, momento)
		exit(459)
	}
	st_numscalar(destino, rows(L) == 0 ? . : strtoreal(ustrsplit(L[1], ";")[3]))
}
end


****************************************************************
**** _PEFhomologa: nombres de columna SHCP -> layout canonico ****
****************************************************************
* Un solo diccionario para todos los layouts que ha publicado la SHCP:
*   CP 2013-2024  : ID_xxx / DESC_xxx, MONTO_xxx, EJERCICIO, ENTIDAD_FEDERATIVA (texto)
*   CP 2025       : sin prefijo ID_, "R" para ramo, ENTIDAD_FEDERATIVA (numerica)
*   PEF 2026      : ID_PARTIDA_ESPECIFICA en vez de OBJETO_DEL_GASTO, + capitulo/concepto
*   PPEF 2027     : RAMO_DESCRIPCION, UNIDAD, PROGR_PRES, TIPO_GASTO, FUENTE_FINAN,
*                   IMPORTE_PROYECTO, ..._DESCRIPCION
* Recibe la base con nombres en minusculas (case(lower)). Elimina columnas
* fantasma (100% vacias), renombra segun el diccionario y DETIENE con lista
* explicita si queda una columna desconocida o falta una canonica requerida.
program define _PEFhomologa

	syntax , ARCHivo(string)

	** 1. Columnas fantasma: headers vacios que import excel nombra con la     **
	** letra de la columna (CP 2019: 73, CP 2021: 1,024, CP 2022: 212). Se    **
	** detectan por CONTENIDO (100% vacias), no por nombre: CP 2025 trae      **
	** columnas legitimas de 1-2 letras (R, UR, AI, PP, FF).                  **
	local fantasma = 0
	foreach j of varlist _all {
		capture assert missing(`j')
		if _rc == 0 {
			drop `j'
			local ++fantasma
		}
	}
	if `fantasma' > 0 {
		noisily di in g "  columnas fantasma (vacias) eliminadas: " in y `fantasma'
	}

	** 2. ENTIDAD_FEDERATIVA es TEXTO cuando existe ID_ENTIDAD_FEDERATIVA      **
	** (CP 2013-2024) y NUMERICA cuando no (CP 2025, PPEF 2027).              **
	capture confirm variable id_entidad_federativa, exact
	if _rc == 0 {
		capture rename entidad_federativa desc_entidad
	}

	** 3. Diccionario origen -> canonico **
	local dic ///
		ciclo:anio ///
		id_ramo:ramo r:ramo ///
		desc_ramo:desc_ramo ramo_descripcion:desc_ramo ///
		id_ur:ur unidad:ur ///
		desc_ur:desc_ur unidad_descripcion:desc_ur ///
		gpo_funcional:finalidad grupo_funcional:finalidad ///
		desc_gpo_funcional:desc_finalidad grupo_fun_descripcion:desc_finalidad ///
		id_funcion:funcion ///
		desc_funcion:desc_funcion funcionl_descripcion:desc_funcion ///
		id_subfuncion:subfuncion ///
		desc_subfuncion:desc_subfuncion subfuncionl_descripcion:desc_subfuncion ///
		id_ai:ai actividad_inst:ai ///
		desc_ai:desc_ai actividad_inst_descripcion:desc_ai ///
		id_modalidad:modalidad ///
		desc_modalidad:desc_modalidad modalidad_descripcion:desc_modalidad ///
		id_pp:pp progr_pres:pp ///
		desc_pp:desc_pp progr_pres_descripcion:desc_pp ///
		id_capitulo:capitulo ///
		desc_capitulo:desc_capitulo capitulo_desc:desc_capitulo ///
		id_concepto:concepto ///
		desc_concepto:desc_concepto concepto_desc:desc_concepto ///
		id_partida_generica:partida_generica ///
		desc_partida_generica:desc_partida_generica partida_generica_desc:desc_partida_generica ///
		id_objeto_del_gasto:objeto objeto_del_gasto:objeto id_partida_especifica:objeto partida_especifica:objeto ///
		desc_objeto_del_gasto:desc_objeto desc_partida_especifica:desc_objeto partida_descripcion:desc_objeto ///
		id_tipogasto:tipogasto tipo_gasto:tipogasto ///
		desc_tipogasto:desc_tipogasto tipo_gasto_descripcion:desc_tipogasto ///
		id_ff:fuente ff:fuente fuente_finan:fuente ///
		desc_ff:desc_fuente fuente_finan_descripcion:desc_fuente ///
		id_entidad_federativa:entidad entidad_federativa:entidad ///
		desc_entidad_federativa:desc_entidad entidad_fed_descripcion:desc_entidad ///
		id_clave_cartera:clave_cartera ///
		monto_aprobado:aprobado ///
		monto_modificado:modificado ///
		monto_devengado:devengado ///
		monto_pagado:pagado ///
		monto_adefas:adefas ///
		monto_ejercicio:ejercido ejercicio:ejercido monto_ejercido:ejercido ///
		importe_proyecto:proyecto

	local canonicas anio ramo desc_ramo ur desc_ur finalidad desc_finalidad funcion desc_funcion ///
		subfuncion desc_subfuncion ai desc_ai modalidad desc_modalidad pp desc_pp ///
		capitulo desc_capitulo concepto desc_concepto partida_generica desc_partida_generica ///
		objeto desc_objeto tipogasto desc_tipogasto fuente desc_fuente entidad desc_entidad ///
		clave_cartera aprobado modificado devengado pagado adefas ejercido proyecto

	local desconocidas
	foreach j of varlist _all {
		local destino
		foreach par of local dic {
			gettoken origen destino2 : par, parse(":")
			local destino2 = subinstr("`destino2'", ":", "", 1)
			if "`j'" == "`origen'" {
				local destino `destino2'
			}
		}
		if "`destino'" != "" {
			if "`destino'" != "`j'" {
				capture confirm variable `destino', exact
				if _rc == 0 {
					noisily di as error "ALARMA UpdatePEF (`archivo'): `j' y `destino' mapean a la misma columna canonica `destino'."
					error 459
				}
				rename `j' `destino'
			}
		}
		else if !`: list j in canonicas' {
			local desconocidas `desconocidas' `j'
		}
	}
	if "`desconocidas'" != "" {
		noisily di as error "ALARMA UpdatePEF (`archivo'): columnas NO reconocidas (¿layout nuevo de SHCP?): " in y "`desconocidas'"
		noisily di as error "  Agregarlas al diccionario de _PEFhomologa en PEF.ado antes de continuar."
		error 459
	}

	** 4. Canonicas requeridas **
	local requeridas anio ramo desc_ramo ur desc_ur finalidad desc_finalidad funcion desc_funcion ///
		subfuncion desc_subfuncion ai desc_ai modalidad desc_modalidad pp desc_pp ///
		objeto desc_objeto tipogasto desc_tipogasto fuente desc_fuente entidad desc_entidad clave_cartera
	local faltantes
	foreach v of local requeridas {
		capture confirm variable `v', exact
		if _rc != 0 {
			local faltantes `faltantes' `v'
		}
	}
	if "`faltantes'" != "" {
		noisily di as error "ALARMA UpdatePEF (`archivo'): faltan columnas canonicas: " in y "`faltantes'"
		error 459
	}
	local montos = 0
	foreach v in aprobado ejercido proyecto {
		capture confirm variable `v', exact
		if _rc == 0 {
			local ++montos
		}
	}
	if `montos' == 0 {
		noisily di as error "ALARMA UpdatePEF (`archivo'): no trae ninguna columna de monto (aprobado/ejercido/proyecto)."
		error 459
	}
end


****************************************************************
**** _PEFlimpia: montos numericos, caracteres raros, codigos  ****
****************************************************************
* Recibe la base ya homologada (todo string, por allstring). Deja:
*   - montos numericos (coma de miles fuera), vacios = 0, formato %20.0fc
*   - textos sin NBSP / saltos de linea / tabs / mojibake (Ê, Â), sin comillas,
*     un solo espacio, trim, minusculas, acentos graves corregidos (ò -> ó:
*     CP 2013 trae "investigaciòn"), normalizados a NFC
*   - ramo STRING sin lower (codigos GYR/GYN/TZZ/TOQ se mapean en 2.2)
*   - codigos numericos forzados (anio finalidad funcion ... entidad): si no
*     convierten, DETIENE con los valores no numericos
*   - ur / modalidad / clave_cartera / desc_* forzados a string
program define _PEFlimpia

	syntax , ARCHivo(string)

	local montos aprobado modificado devengado pagado adefas ejercido proyecto
	local codigos anio finalidad funcion subfuncion ai pp capitulo concepto partida_generica ///
		objeto tipogasto fuente entidad
	local textos ur modalidad clave_cartera

	** 1. Montos **
	foreach j of local montos {
		capture confirm variable `j', exact
		if _rc == 0 {
			capture confirm string variable `j', exact
			if _rc == 0 {
				quietly replace `j' = subinstr(trim(`j'), ",", "", .)
				capture destring `j', replace
				if _rc != 0 {
					noisily di as error "ALARMA UpdatePEF (`archivo'): `j' trae valores no numericos:"
					noisily levelsof `j' if real(`j') == . & `j' != "", clean
					error 459
				}
			}
			format `j' %20.0fc
			quietly replace `j' = 0 if `j' == .
		}
	}

	** 2. Textos: todo lo que no es monto ni ramo **
	foreach j of varlist _all {
		if `: list j in montos' | "`j'" == "ramo" {
			continue
		}
		capture confirm string variable `j', exact
		if _rc != 0 {
			continue
		}
		quietly {
			replace `j' = ustrnormalize(`j', "nfc")
			replace `j' = subinstr(`j', char(160), " ", .)		// NBSP (todas las CPs)
			replace `j' = subinstr(`j', char(10), " ", .)		// salto de linea (PEF 2026, PPEF 2027)
			replace `j' = subinstr(`j', char(13), " ", .)
			replace `j' = subinstr(`j', char(9), " ", .)
			replace `j' = subinstr(`j', "Ê", " ", .)			// mojibake de algunas CPs
			replace `j' = subinstr(`j', "Â", "", .)
			replace `j' = subinstr(`j', `"""', "", .)
			replace `j' = ustrregexra(`j', " +", " ")
			replace `j' = trim(`j')
			replace `j' = ustrtitle(lower(`j'))
			* Corregir artículos y preposiciones en español (no deben ir en mayúscula):
			replace `j' = subinstr(`j', " De ", " de ", .)
			replace `j' = subinstr(`j', " Del ", " del ", .)
			replace `j' = subinstr(`j', " La ", " la ", .)
			replace `j' = subinstr(`j', " El ", " el ", .)
			replace `j' = subinstr(`j', " Los ", " los ", .)
			replace `j' = subinstr(`j', " Las ", " las ", .)
			replace `j' = subinstr(`j', " Y ", " y ", .)
			replace `j' = subinstr(`j', " A ", " a ", .)
			replace `j' = subinstr(`j', " En ", " en ", .)
			replace `j' = subinstr(`j', " Para ", " para ", .)
			replace `j' = subinstr(`j', " Con ", " con ", .)
			replace `j' = subinstr(`j', " Por ", " por ", .)
			replace `j' = subinstr(`j', " Al ", " al ", .)
			if substr("`j'", 1, 5) == "desc_" {
				replace `j' = subinstr(`j', "à", "á", .)		// acentos graves: no existen en español
				replace `j' = subinstr(`j', "è", "é", .)
				replace `j' = subinstr(`j', "ì", "í", .)
				replace `j' = subinstr(`j', "ò", "ó", .)
				replace `j' = subinstr(`j', "ù", "ú", .)
			}
			format `j' %30s
		}
	}

	** 3. Codigos numericos: forzados; un valor no numerico detiene **
	foreach j of local codigos {
		capture confirm string variable `j', exact
		if _rc == 0 {
			capture destring `j', replace
			if _rc != 0 {
				noisily di as error "ALARMA UpdatePEF (`archivo'): el codigo `j' trae valores no numericos:"
				noisily levelsof `j' if real(`j') == . & `j' != "", clean
				error 459
			}
		}
	}

	** 4. Strings forzados: aunque un año venga 100% numerico, siguen string **
	** (ur mezcla 100/GYR; clave_cartera mezcla 0/alfanumerico)               **
	foreach j of local textos {
		capture confirm numeric variable `j', exact
		if _rc == 0 {
			quietly tostring `j', replace
		}
	}
	quietly tostring ramo, replace
	quietly replace ramo = trim(ramo)

	** 5. Un archivo CP/PEF/PPEF = un año **
	quietly levelsof anio, local(anios)
	if `: word count `anios'' != 1 {
		noisily di as error "ALARMA UpdatePEF (`archivo'): el archivo trae mas de un CICLO: `anios'"
		error 459
	}
end


****************************************************************
**** _PEFtipos: diagnostico de tipos cuando falla un append   ****
****************************************************************
program define _PEFtipos

	syntax using/

	foreach v of varlist _all {
		local tm_`v' : type `v'
		local vmaster `vmaster' `v'
	}
	preserve
	use "`using'", clear
	foreach v of varlist _all {
		if `: list v in vmaster' {
			local tu : type `v'
			local tm `tm_`v''
			if (substr("`tm'",1,3) == "str") != (substr("`tu'",1,3) == "str") {
				noisily di as error "  {bf:`v'}: acumulado es " in y "`tm'" as err ", archivo es " in y "`tu'"
			}
		}
	}
	restore
end


****************************************************************
**** _PEFverifica: comparabilidad intertemporal tras el append ****
****************************************************************
* Año por año, sobre la base ya apilada (antes de la homologacion de terminos):
*   - cobertura de claves (ramo ur funcion objeto tipogasto entidad) >= 99.5%
*   - hay gasto: suma de aprobado, ejercido o proyecto > 0
*   - ramo: numerico 1-56 o codigo alfabetico conocido (GYR GYN TZZ TOQ), o -1
*   - modalidad: una letra; entidad: 1-34 o vacia; finalidad 1-4
*   - desc_tipogasto: solo categorias reconocidas por 4.6 (inversion) y 4.0
* Imprime una tabla resumen y DETIENE si alguna regla falla.
program define _PEFverifica

	tempvar okramo
	quietly g byte `okramo' = inrange(real(ramo), 1, 56) | inlist(ramo, "GYR", "GYN", "TZZ", "TOQ", "-1")

	noisily di _newline in g "{bf: Verificacion intertemporal PEF}"
	noisily di in g "  anio" _col(10) %9s "filas" _col(22) %7s "ramo" _col(31) %7s "ur" ///
		_col(40) %7s "funcion" _col(49) %7s "objeto" _col(58) %7s "tipogto" _col(67) %7s "entidad" ///
		_col(76) %10s "gasto(bn)"

	local fallas = 0
	quietly levelsof anio, local(ANIOS)
	foreach a of local ANIOS {
		quietly count if anio == `a'
		local ntot = r(N)
		quietly count if anio == `a' & ramo != "-1"
		local n = r(N)
		local cuotas = (`n' == 0)

		foreach v in ramo ur funcion objeto tipogasto entidad {
			capture confirm string variable `v', exact
			if _rc == 0 {
				quietly count if anio == `a' & ramo != "-1" & trim(`v') != ""
			}
			else {
				quietly count if anio == `a' & ramo != "-1" & `v' != .
			}
			local c_`v' = cond(`n' > 0, r(N)/`n'*100, 100)
		}
		quietly replace `okramo' = 1 if anio == `a' & ramo == "-1"
		quietly count if anio == `a' & `okramo' == 0
		local ramomal = r(N)

		local gasto = 0
		foreach v in aprobado ejercido proyecto {
			capture confirm variable `v', exact
			if _rc == 0 {
				quietly summarize `v' if anio == `a', meanonly
				local gasto = max(`gasto', r(sum))
			}
		}

		noisily di in g "  " in y `a' _col(10) %9.0fc `ntot' _col(22) %7.1f `c_ramo' _col(31) %7.1f `c_ur' ///
			_col(40) %7.1f `c_funcion' _col(49) %7.1f `c_objeto' _col(58) %7.1f `c_tipogasto' ///
			_col(67) %7.1f `c_entidad' _col(76) %10.2f `gasto'/1e12

		if `gasto' <= 0 {
			noisily di as error "    -> `a': sin gasto (aprobado/ejercido/proyecto suman 0)."
			local ++fallas
		}
		if `ramomal' > 0 {
			noisily di as error "    -> `a': `ramomal' filas con ramo no reconocido:"
			noisily levelsof ramo if anio == `a' & `okramo' == 0, clean
			local ++fallas
		}
		if `cuotas' {
			continue
		}
		foreach v in ramo ur funcion objeto tipogasto entidad {
			if `c_`v'' < 99.5 {
				noisily di as error "    -> `a': cobertura de `v' = `: di %5.1f `c_`v''' %."
				local ++fallas
			}
		}
		quietly count if anio == `a' & ramo != "-1" & !ustrregexm(modalidad, "^[A-Z]$")
		if r(N) > 0 {
			noisily di as error "    -> `a': `r(N)' filas con modalidad que no es una letra."
			local ++fallas
		}
		quietly count if anio == `a' & ramo != "-1" & !(inrange(entidad, 1, 34) | entidad == .)
		if r(N) > 0 {
			noisily di as error "    -> `a': `r(N)' filas con entidad fuera de 1-34."
			local ++fallas
		}
		quietly count if anio == `a' & ramo != "-1" & !inrange(finalidad, 1, 4)
		if r(N) > 0 {
			noisily di as error "    -> `a': `r(N)' filas con finalidad fuera de 1-4."
			local ++fallas
		}
		quietly count if anio == `a' & ramo != "-1" & !(strpos(desc_tipogasto, "Gasto Corriente") == 1 ///
			| strpos(desc_tipogasto, "Gasto de Capital") == 1 | strpos(desc_tipogasto, "Gasto de Inversión") == 1 ///
			| strpos(desc_tipogasto, "Gasto de Obra") == 1 | desc_tipogasto == "Participaciones" ///
			| desc_tipogasto == "Pensiones y Jubilaciones" | desc_tipogasto == "")
		if r(N) > 0 {
			noisily di as error "    -> `a': `r(N)' filas con desc_tipogasto no reconocido:"
			noisily levelsof desc_tipogasto if anio == `a' & ramo != "-1" & !(strpos(desc_tipogasto, "Gasto Corriente") == 1 ///
				| strpos(desc_tipogasto, "Gasto de Capital") == 1 | strpos(desc_tipogasto, "Gasto de Inversión") == 1 ///
				| strpos(desc_tipogasto, "Gasto de Obra") == 1 | desc_tipogasto == "Participaciones" ///
				| desc_tipogasto == "Pensiones y Jubilaciones" | desc_tipogasto == ""), clean
			local ++fallas
		}
	}
	if `fallas' > 0 {
		noisily di as error "ALARMA UpdatePEF: `fallas' regla(s) de comparabilidad intertemporal fallaron (ver arriba)."
		error 459
	}
	noisily di in g "  Comparabilidad intertemporal: " in y "OK" in g "."
end

* v8.12 fase 2a: clave del item de cache de PEF a partir de by() e if (misma para
* producir y consumir). "PEF_<by>_<if sin espacios, == -> eq, != -> ne, resto -> _>";
* sin if: PEF_<by>_all.
program define _PEF_cachekey, rclass
	version 17
	args by cond
	local c = trim(`"`cond'"')
	if `"`c'"' == "" local c "all"
	local c = subinstr(`"`c'"', " ", "", .)
	local c = subinstr(`"`c'"', "==", "eq", .)
	local c = subinstr(`"`c'"', "!=", "ne", .)
	local c = subinstr(`"`c'"', ">=", "ge", .)
	local c = subinstr(`"`c'"', "<=", "le", .)
	mata: st_local("c", ustrregexra(st_local("c"), "[^A-Za-z0-9_]", "_"))
	return local key "PEF_`by'_`c'"
end
