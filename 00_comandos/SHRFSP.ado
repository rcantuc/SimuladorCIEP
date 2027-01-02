*! version 8.0 CIEP 03jul2026
* §1 Propósito (procedencia: 00_comandos/SHRFSP.sthlp «Descripción»): `SHRFSP` descarga y analiza la deuda pública de México en su medida más amplia,
*   combinando las Estadísticas Oportunas de la SHCP (saldos de deuda, requerimientos financieros, balance fiscal y costo de la deuda) y el BIE (PIB y
*   deflactor). El Saldo Histórico de los Requerimientos Financieros del Sector Público incluye pasivos fuera del presupuesto; saldo y flujo se
*   relacionan por la identidad SHRFSP(t) = SHRFSP(t−1) + RFSP(t) + ajustes cambiarios(t).
* §2 Entradas (procedencia: 00_comandos/SHRFSP.sthlp «Descripción»; runbook §9):
*   | Base | Fuente / institución | Vintage usado | Variables clave | Llave única | Sello |
*   | Estadísticas Oportunas de Finanzas Públicas (saldos de deuda, RFSP, balance, costo financiero) | SHCP | en vivo (runbook §9) | SHRFSP, RFSP y componentes, costo de la deuda | anio mes | verde |
*   | BIE (PIB y deflactor) | INEGI vía PIBDeflactor | en vivo | PIB nominal, deflactor | anio | amarillo |
* §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md fila 13):
*   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
*   | Deuda y balance | Deuda, costo financiero y balance del gobierno general, y deuda subnacional por unidad | SHCP: SHRFSP, costo financiero, balance presupuestario; deuda estatal por entidad |
program define SHRFSP, return
quietly {
	capture mkdir `"${SIMROOT}/users/"'
	capture mkdir `"${SIMROOT}/users/$id/"'
	capture mkdir `"${SIMROOT}/users/$id/graphs/"'

	timer on 5

	capture confirm scalar aniovp
	if _rc == 0 {
		local aniovp = scalar(aniovp)
	}	
	else {
		local fecha : di %td_CY-N-D  date("$S_DATE", "DMY")
		local aniovp = substr(`"`=trim("`fecha'")'"',1,4)
	}



	***********************
	***                 ***
	**# 1 BASE DE DATOS ***
	***                 ***
	***********************
	capture confirm file `"${SIMROOT}/master/SHRFSP.dta"'
	if _rc != 0 {
		noisily UpdateSHRFSP
	}



	****************
	***          ***
	**# 2 SYNTAX ***
	***          ***
	****************
	use in 1 using `"${SIMROOT}/master/SHRFSP.dta"', clear
	syntax [if] [, ANIO(int `aniovp' ) ANIOVP(int `aniovp') DEPreciacion(int 5) ///
		NOGraphs UPDATE Base ///
		ULTAnio(int 2001) TEXTbook ANIOMAX(int -1)]
	if `aniomax' == -1 {
		local aniomax = `anio'+5				// default historico: horizonte anio+5
	}
	
	noisily _log modulo "SHRFSP  ·  deuda pública`=cond("$pais" != "", " $pais", "")', `anio'" ref("runbook §9")

	** 2.1 PIB + Deflactor (base de precios constantes = aniovp; horizonte de proyección = aniomax, default anio+5) **
	PIBDeflactor, aniovp(`aniovp') aniomax(`aniomax') nographs nooutput `update'
	local currency = currency[1]
	if `aniovp' != `anio' {
		noisily _log linea "Valores reales en `currency' constantes de `aniovp'"
	}
	g Poblacion_ajustada = Poblacion*lambda
	tempfile PIB
	save `PIB'

	** 2.2 Update SHRFSP **
	if "`update'" == "update" {
		noisily UpdateSHRFSP
	}

	** 2.3 Bases RAW **
	use `if' using `"${SIMROOT}/master/SHRFSP.dta"', clear
	if "`base'" == "base" {
		exit
	}
	local aniofin = anio[_N]
	local mesfin = mes[_N]



	***************
	***         ***
	**# 3 MERGE ***
	***         ***
	***************
	merge m:1 (anio) using `PIB', nogen keepus(pibY pibYR var_* Poblacion* deflator lambda currency) update replace
	sort anio mes
	capture keep `if'
	local aniofirst = anio[1]
	local aniolast = anio[_N]
	local meslast = mes[_N]

	* 3.1 Anio, mes y observaciones iniciales y finales de la serie *
	forvalues k=1(1)`=_N' {
		if anio[`k'] == `anio' {
			local obsvp = `k'		
		}
		if shrfsp[`k'] == . & shrfsp[`k'-1] != . {
			local lastexo = anio[`k'-1]
		}
	}
	local obsfin = _N



	*****************************
	***                       ***
	**# 4 PARÁMETROS EXÓGENOS ***
	***                       ***
	*****************************
	local obslastexo = _N
	tsset anio

	* Política fiscal *
	forvalues j = 1(1)`=_N' {
		foreach k of varlist shrfsp* ///
			rfspBalance rfspPIDIREGAS rfspIPAB rfspFONADIN rfspDeudores rfspBanca rfspAdecuaciones ///
			balprimario ingresos egresos {
			capture confirm existence ${`k'`=anio[`j']'}
			if _rc == 0 {
				replace `k' = ${`k'`=anio[`j']'}/100*pibY if anio == `=anio[`j']'
				local lastexo = `=anio[`j']'
				local obslastexo = `j'
			}
		}
	}

	replace porInterno = shrfspInterno/shrfsp*100 if porInterno == .
	replace porExterno = shrfspExterno/shrfsp*100 if porExterno == .

	* Costos financieros y tipo de cambio *
	forvalues j = 1(1)`=_N' {
		capture confirm existence ${costodeuda`=anio[`j']'}
		if _rc == 0 {
			replace costofinanciero = ${costodeuda`=anio[`j']'}/100*pibY if anio == `=anio[`j']'
			format costofinanciero %20.0fc
		}

		capture confirm existence ${tipoDeCambio`=anio[`j']'}
		if _rc == 0 {
			replace tipoDeCambio = ${tipoDeCambio`=anio[`j']'} if anio == `=anio[`j']'
			format tipoDeCambio %7.2fc
		}

		replace rfsp = rfspBalance + rfspPIDIREGAS + rfspIPAB + rfspFONADIN + rfspDeudores + rfspBanca + rfspAdecuaciones if anio == `=anio[`j']'
	}


	


	*****************
	***           ***
	**# 5 DISPLAY ***
	***           ***
	*****************
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("`currency' `aniovp'") fmt(%13.3fc) escala(1e9)
	noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
	noisily _log cuadro col, titulo("% total") fmt(%7.1f)
	noisily _log cuadro col, titulo("Per cápita") fmt(%10.0fc)

	egen rfspOtros = rowtotal(rfspPIDIREGAS rfspIPAB rfspFONADIN rfspDeudores rfspBanca rfspAdecuaciones)

	g shrfspGobFed = shrfspGobFedInterno + shrfspGobFedExterno*tipoDeCambio
	g shrfspOyE = shrfspOyEInterno + shrfspOyEExterno*tipoDeCambio
	g shrfspBanca = shrfspBancaInterno + shrfspBancaExterno*tipoDeCambio

	g shrfspLP = shrfspLargoPlazoInterno + shrfspLargoPlazoExterno*tipoDeCambio
	g shrfspCP = shrfspCortoPlazoInterno + shrfspCortoPlazoExterno*tipoDeCambio

	g deudabruta = shrfspLP + shrfspCP

	g shrfsp_lif = shrfsp/ingresos*100
	format shrfsp_lif %7.0fc

	** Escalares Balance presupuestario **
	escalar mxn rfspBalanceMonto = rfspBalance[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspBalancePIB = rfspBalance[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspBalancePorTot = rfspBalance[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspBalancePC = rfspBalance[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares PIDIREGAS **
	escalar mxn rfspPIDIREGASMonto = rfspPIDIREGAS[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspPIDIREGASPIB = rfspPIDIREGAS[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspPIDIREGASPorTot = rfspPIDIREGAS[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspPIDIREGASPC = rfspPIDIREGAS[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares IPAB **
	escalar mxn rfspIPABMonto = rfspIPAB[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspIPABPIB = rfspIPAB[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspIPABPorTot = rfspIPAB[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspIPABPC = rfspIPAB[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares FONADIN **
	escalar mxn rfspFONADINMonto = rfspFONADIN[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspFONADINPIB = rfspFONADIN[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspFONADINPorTot = rfspFONADIN[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspFONADINPC = rfspFONADIN[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Programa de Deudores **
	escalar mxn rfspDeudoresMonto = rfspDeudores[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspDeudoresPIB = rfspDeudores[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspDeudoresPorTot = rfspDeudores[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspDeudoresPC = rfspDeudores[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Banca de Desarrollo **
	escalar mxn rfspBancaMonto = rfspBanca[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspBancaPIB = rfspBanca[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspBancaPorTot = rfspBanca[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspBancaPC = rfspBanca[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Adecuaciones **
	escalar mxn rfspAdecuacionesMonto = rfspAdecuaciones[`obsvp']/deflator[`obsvp']
	escalar pctpib rfspAdecuacionesPIB = rfspAdecuaciones[`obsvp']/pibY[`obsvp']*100
	escalar pct rfspAdecuacionesPorTot = rfspAdecuaciones[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc rfspAdecuacionesPC = rfspAdecuaciones[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares RFSP **
	escalar mxn RFSPMonto = rfsp[`obsvp']/deflator[`obsvp']
	escalar pctpib RFSPPIB = rfsp[`obsvp']/pibY[`obsvp']*100
	escalar pct RFSPPorTot = rfsp[`obsvp']/rfsp[`obsvp']*100
	escalar mxnpc RFSPPC = rfsp[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares SHRFSP Interna **
	escalar mxn SHRFSPInternoMonto = shrfspInterno[`obsvp']/deflator[`obsvp']
	escalar pctpib SHRFSPInternoPIB = shrfspInterno[`obsvp']/pibY[`obsvp']*100
	escalar pct SHRFSPInternoPorTot = shrfspInterno[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc SHRFSPInternoPC = shrfspInterno[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares SHRFSP Externa **
	escalar mxn SHRFSPExternoMonto = shrfspExterno[`obsvp']/deflator[`obsvp']
	escalar pctpib SHRFSPExternoPIB = shrfspExterno[`obsvp']/pibY[`obsvp']*100
	escalar pct SHRFSPExternoPorTot = shrfspExterno[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc SHRFSPExternoPC = shrfspExterno[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares SHRFSP **
	escalar mxn SHRFSPMonto = shrfsp[`obsvp']/deflator[`obsvp']
	escalar pctpib SHRFSPPIB = shrfsp[`obsvp']/pibY[`obsvp']*100
	escalar pct SHRFSPPorTot = shrfsp[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc SHRFSPPC = shrfsp[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']
	escalar pct SHRFSPLIF = shrfsp_lif[`obsvp']
	

	** Escalares Deuda Gobierno federal **
	escalar mxn DeudaGobFedMonto = shrfspGobFed[`obsvp']/deflator[`obsvp']
	escalar pctpib DeudaGobFedPIB = shrfspGobFed[`obsvp']/pibY[`obsvp']*100
	escalar pct DeudaGobFedPorTot = shrfspGobFed[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc DeudaGobFedPC = shrfspGobFed[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Deuda OyE **
	escalar mxn DeudaOyEMonto = shrfspOyE[`obsvp']/deflator[`obsvp']
	escalar pctpib DeudaOyEPIB = shrfspOyE[`obsvp']/pibY[`obsvp']*100
	escalar pct DeudaOyEPorTot = shrfspOyE[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc DeudaOyEPC = shrfspOyE[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Deuda Banca de desarrollo **
	escalar mxn DeudaBancaMonto = shrfspBanca[`obsvp']/deflator[`obsvp']
	escalar pctpib DeudaBancaPIB = shrfspBanca[`obsvp']/pibY[`obsvp']*100
	escalar pct DeudaBancaPorTot = shrfspBanca[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc DeudaBancaPC = shrfspBanca[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Deuda bruta **
	escalar mxn DeudaBrutaMonto = deudabruta[`obsvp']/deflator[`obsvp']
	escalar pctpib DeudaBrutaPIB = deudabruta[`obsvp']/pibY[`obsvp']*100
	escalar pct DeudaBrutaPorTot = deudabruta[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc DeudaBrutaPC = deudabruta[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Deuda corto plazo **
	escalar mxn DeudaCPMonto = shrfspCP[`obsvp']/deflator[`obsvp']
	escalar pctpib DeudaCPPIB = shrfspCP[`obsvp']/pibY[`obsvp']*100
	escalar pct DeudaCPPorTot = shrfspCP[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc DeudaCPPC = shrfspCP[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	** Escalares Deuda largo plazo **
	escalar mxn DeudaLPMonto = shrfspLP[`obsvp']/deflator[`obsvp']
	escalar pctpib DeudaLPPIB = shrfspLP[`obsvp']/pibY[`obsvp']*100
	escalar pct DeudaLPPorTot = shrfspLP[`obsvp']/shrfsp[`obsvp']*100
	escalar mxnpc DeudaLPPC = shrfspLP[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	noisily _log cuadro fila "(+) Balance presupuestario" "rfspBalanceMonto" "rfspBalancePIB" "rfspBalancePorTot" "rfspBalancePC"
	noisily _log cuadro fila "(+) PIDIREGAS" "rfspPIDIREGASMonto" "rfspPIDIREGASPIB" "rfspPIDIREGASPorTot" "rfspPIDIREGASPC"
	noisily _log cuadro fila "(+) IPAB" "rfspIPABMonto" "rfspIPABPIB" "rfspIPABPorTot" "rfspIPABPC"
	noisily _log cuadro fila "(+) FONADIN" "rfspFONADINMonto" "rfspFONADINPIB" "rfspFONADINPorTot" "rfspFONADINPC"
	noisily _log cuadro fila "(+) Programa de Deudores" "rfspDeudoresMonto" "rfspDeudoresPIB" "rfspDeudoresPorTot" "rfspDeudoresPC"
	noisily _log cuadro fila "(+) Banca de Desarrollo" "rfspBancaMonto" "rfspBancaPIB" "rfspBancaPorTot" "rfspBancaPC"
	noisily _log cuadro fila "(+) Adecuaciones" "rfspAdecuacionesMonto" "rfspAdecuacionesPIB" "rfspAdecuacionesPorTot" "rfspAdecuacionesPC"
	noisily _log cuadro fila "(=) RFSP" "RFSPMonto" "RFSPPIB" "RFSPPorTot" "RFSPPC", sep negrita
	noisily _log cuadro fila "(+) SHRFSP Interna" "SHRFSPInternoMonto" "SHRFSPInternoPIB" "SHRFSPInternoPorTot" "SHRFSPInternoPC", sep
	noisily _log cuadro fila "(+) SHRFSP Externa" "SHRFSPExternoMonto" "SHRFSPExternoPIB" "SHRFSPExternoPorTot" "SHRFSPExternoPC"
	noisily _log cuadro fila "(=) SHRFSP" "SHRFSPMonto" "SHRFSPPIB" "SHRFSPPorTot" "SHRFSPPC", sep negrita
	noisily _log cuadro fila "(+) Deuda Gobierno federal" "DeudaGobFedMonto" "DeudaGobFedPIB" "DeudaGobFedPorTot" "DeudaGobFedPC", sep
	noisily _log cuadro fila "(+) Deuda OyE" "DeudaOyEMonto" "DeudaOyEPIB" "DeudaOyEPorTot" "DeudaOyEPC"
	noisily _log cuadro fila "(+) Deuda Banca de desarrollo" "DeudaBancaMonto" "DeudaBancaPIB" "DeudaBancaPorTot" "DeudaBancaPC"
	noisily _log cuadro fila "(=) Deuda bruta" "DeudaBrutaMonto" "DeudaBrutaPIB" "DeudaBrutaPorTot" "DeudaBrutaPC", sep negrita
	noisily _log cuadro fila "(+) Deuda corto plazo" "DeudaCPMonto" "DeudaCPPIB" "DeudaCPPorTot" "DeudaCPPC", sep
	noisily _log cuadro fila "(+) Deuda largo plazo" "DeudaLPMonto" "DeudaLPPIB" "DeudaLPPorTot" "DeudaLPPC"
	noisily _log cuadro fila "(=) Deuda bruta" "DeudaBrutaMonto" "DeudaBrutaPIB" "DeudaBrutaPorTot" "DeudaBrutaPC", sep negrita

	g costodeudaTot = costofinanciero
	g tasaEfectiva = costodeudaTot/shrfsp*100

	g depreciacion = tipoDeCambio-L.tipoDeCambio
	g Depreciacion = (tipoDeCambio/L.tipoDeCambio-1)*100

	format tasa* depreciacion Depreciacion %7.1fc

	** Generar variables definitivas _pib, _real, _pc **
	foreach k of varlist rfsp* shrfsp* balprimario costofinanciero tipoDeCambio nopresupuestario {
		g `k'_pib = `k'/pibY*100
		g `k'_real = `k'/deflator
		g `k'_pc = `k'_real/Poblacion_ajustada
		format `k'_pib `k'_pc %10.1fc
	}

	** 4.2.1 Gráfica generales **
	if "`nographs'" != "nographs" & "$nographs" == "" {

		** Variables adicionales para gráficas **
		tempvar shrfsp_pc_miles
		g `shrfsp_pc_miles' = shrfsp_pc/1000
		format `shrfsp_pc_miles' %7.0fc

		tempvar shrfsp_bill
		g `shrfsp_bill' = shrfsp_real/1000000000000
		format `shrfsp_bill' %7.1fc

		tempvar rfsp_bill
		g `rfsp_bill' = rfsp_real/1000000000000
		format `rfsp_bill' %5.1fc

		tempvar rfspshrfsp
		g `rfspshrfsp' = (1+tasaEfectiva/100)/((1+var_indiceY/100)*(1+var_pibY/100))
		format `rfspshrfsp' %5.2fc

		tempvar lifpib
		g `lifpib' = ingresos/pibY*100
		format `lifpib' %5.1fc

		tempvar pobmill
		g `pobmill' = Poblacion_ajustada/1000000
		format `pobmill' %7.0fc

		tempvar costo_bill
		g `costo_bill' = costofinanciero_real/1000000000000
		format `costo_bill' %5.1fc

		if `"$textbook"' == "" {
			local graphtitle "{bf:Deuda pública}"
			local graphfuente "{bf:Fuente}: Elaborado por el CIEP, con informaci{c o'}n de la SHCP/EOFP, INEGI/BIE y $paqueteEconomico."
		}
		else {
			local graphtitle ""
			local graphfuente ""
		}

		tempvar pibY_bill
		g `pibY_bill' = pibY/1000000000000/deflator
		format `pibY_bill' %7.1fc

		tabstat `rfsp_bill' shrfsp_pib `shrfsp_bill', stat(min max) by(anio) save
		tempname rango
		matrix `rango' = r(StatTotal)

		** Calcular el mínimo de shrfsp_pib en los 5 años centrales **
		local anioCentral = (`ultanio' + 1 + `lastexo') / 2
		local anioIniCentral = floor(`anioCentral' - 2)
		local anioFinCentral = floor(`anioCentral' + 2)
		summarize shrfsp_pib if anio >= `anioIniCentral' & anio <= `anioFinCentral' & shrfsp_pib != .
		local minval = r(min)
		summarize anio if round(shrfsp_pib,0.001) == round(`minval',0.001) & anio >= `anioIniCentral' & anio <= `anioFinCentral'
		local minanio = r(mean)

		** Valor de la línea shrfsp_pib en el primer año del paquete económico **
		summarize shrfsp_pib if anio == `anio'
		local valanioPE = r(mean)

		twoway  (bar `shrfsp_bill' anio if anio <= `aniofin', barwidth(.5) yaxis(3) ///
				pstyle(p2) lwidth(none)) ///
			(bar `shrfsp_bill' anio if anio > `aniofin', barwidth(.5) yaxis(3) ///
				pstyle(p2) lwidth(none) fintensity(50)) ///
			(bar `rfsp_bill' anio if anio > 2000 & anio <= `aniofin', barwidth(.15) ///
				pstyle(p1)) ///
			(bar `rfsp_bill' anio if anio > `aniofin' & anio <= `lastexo', barwidth(.15) ///
				pstyle(p1) lcolor(none) fintensity(50)) ///
			(connected shrfsp_pib anio if anio > 2000 & anio <= `aniofin', ///
				yaxis(2) mlabel(shrfsp_pib) mlabposition(12) mlabcolor(black) pstyle(p3) ///
				lpattern(solid) lwidth(thick) msize(medium) mlabsize(small)) ///
			(connected shrfsp_pib anio if anio > `aniofin' & anio <= `lastexo', ///
				yaxis(2) mlabel(shrfsp_pib) mlabposition(12) mlabcolor(black) pstyle(p3) ///
				lpattern(solid) lwidth(thick) msize(medium) mlabsize(small) fintensity(40)) ///
			(scatter `rfsp_bill' anio if anio > 2000 & anio <= `lastexo', ///
				mlabel(`rfsp_bill') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
			(scatter `shrfsp_bill' anio if anio > 2000 & anio <= `lastexo', ///
				mlabel(`shrfsp_bill') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small) yaxis(3)) ///
			if shrfsp_pib != . & anio > 2007, ///
			title(`graphtitle') ///
			caption("`graphfuente'") ///
			ytitle("") ///
			ytitle("", axis(2)) ///
			ytitle("", axis(3)) ///
			ylabel(none) ///
			ylabel(none, axis(2)) ///
			ylabel(none, axis(3)) ///
			yscale(range(0 `=`rango'[2,1]*3.5') axis(1) noline) ///
			yscale(range(`=`rango'[1,2]-30' `=`rango'[2,2]*1.05') axis(2) noline) ///
			yscale(range(0 `=`rango'[2,3]*1.5') axis(3) noline) ///
			xtitle("") ///
			xline(`=anioPE-.5', lpattern(dash) lcolor(gs10)) ///
			xlabel(2008(1)`lastexo', noticks) ///	
			legend(on order(4 1) label(4 "RFSP (endeudamiento)") label(1 "SHRFSP (deuda)") ///
				symxsize(6) symysize(4)) ///
			text(0 2008 "{bf:billones `currency' `aniovp'}", ///
				size(medium) place(1) justification(right) bcolor(white) box) ///
			text(0 `=`anio'' "{bf:$paqueteEconomico}", ///
				size(medium) place(1) justification(right) bcolor(white) box) ///
			text(`=`valanioPE'' `=`anio'+.75' "{bf:% PIB}", ///
				yaxis(2) size(medium) place(6) justification(center) bcolor(white) box) ///
			name(shrfsp, replace)

		graph save shrfsp `"${SIMROOT}/users/$id/graphs/shrfsp.gph"', replace
		capture confirm existence $export
		if _rc == 0 {
			graph export "$export/shrfsp.png", replace name(shrfsp)
		}

		tabstat `shrfsp_bill' `shrfsp_pc_miles' `pobmill', stat(min max) by(anio) save
		tempname rango
		matrix `rango' = r(StatTotal)

		** Calcular el mínimo de shrfsp_pc en los 5 años centrales **
		summarize `shrfsp_pc_miles' if anio >= `anioIniCentral' & anio <= `anioFinCentral' & `shrfsp_pc_miles' != .
		local minval2 = r(min)
		summarize anio if round(`shrfsp_pc_miles',0.001) == round(`minval2',0.001) & anio >= `anioIniCentral' & anio <= `anioFinCentral'
		local minanio2 = r(mean)

		twoway  (bar `shrfsp_bill' anio if anio > 2000 & anio <= `aniofin', barwidth(.75)) ///
			(bar `shrfsp_bill' anio if anio > `aniofin' & anio <= `lastexo', barwidth(.75) ///
				pstyle(p1) lcolor(none) fintensity(40)) ///
			(bar `pobmill' anio if anio <= `aniofin', barwidth(.35) yaxis(3) ///
				pstyle(p2) lwidth(none)) ///
			(bar `pobmill' anio if anio > `aniofin', barwidth(.35) yaxis(3) ///
				pstyle(p2) lwidth(none) fintensity(40)) ///
			(connected `shrfsp_pc_miles' anio if anio > 2000 & anio <= `aniofin', ///
				yaxis(2) mlabel(`shrfsp_pc_miles') mlabposition(12) mlabcolor(black) pstyle(p3) ///
				lpattern(dot) msize(small) mlabsize(small)) ///
			(connected `shrfsp_pc_miles' anio if anio > `aniofin' & anio <= `lastexo', ///
				yaxis(2) mlabel(`shrfsp_pc_miles') mlabposition(12) mlabcolor(black) pstyle(p3) ///
				lpattern(dot) msize(small) mlabsize(small) fintensity(40)) ///
			(scatter `shrfsp_bill' anio if anio > 2000 & anio <= `lastexo', ///
				mlabel(`shrfsp_bill') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
			(scatter `pobmill' anio if anio > 2000 & anio <= `lastexo', ///
				mlabel(`pobmill') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small) yaxis(3)) ///
			if `shrfsp_bill' != . & anio > `ultanio', ///
			title(`graphtitle') ///
			caption("`graphfuente'") ///
			ytitle("") ///
			ytitle("", axis(2)) ///
			ytitle("", axis(3)) ///
			ylabel(none) ///
			ylabel(none, axis(2)) ///
			ylabel(none, axis(3)) ///
			yscale(range(0 `=`rango'[2,1]*1.5') axis(1) noline) ///
			yscale(range(-30 `=`rango'[2,2]*1.15') axis(2) noline) ///
			yscale(range(0 `=`rango'[2,3]*3.25') axis(3) noline) ///
			xtitle("") ///
			xlabel(`=`ultanio'+1'(1)`lastexo', noticks) ///	
			legend(on order(1 4) label(1 "SHRFSP (billones `currency' `aniovp')") label(4 "Población (millones)")) ///
			text(0 `=`ultanio'+2' "{bf:Observado}", ///
				yaxis(3) size(medium) place(1) justification(right) bcolor(white) box) ///
			text(0 `=`anio'' "{bf:$paqueteEconomico}", ///
				yaxis(3) size(medium) place(1) justification(right) bcolor(white) box) ///
			text(`=`minval2'-5' `=`minanio2'' "{bf:miles `currency' `aniovp' por persona}", ///
				yaxis(2) size(medium) place(6) justification(center) bcolor(white) box) ///
			name(shrfsppc, replace)

		graph save shrfsppc `"${SIMROOT}/users/$id/graphs/shrfsppc.gph"', replace
		capture confirm existence $export
		if _rc == 0 {
			graph export "$export/shrfsppc.png", replace name(shrfsppc)
		}
	}

	*************************
	***                   ***
	**# 6 TASAS EFECTIVAS ***
	***                   ***
	*************************

	** Escalares Costo financiero **
	escalar mxn CostoFinancieroMonto = costodeudaTot[`obsvp']/deflator[`obsvp']
	escalar pctpib CostoFinancieroPIB = costodeudaTot[`obsvp']/pibY[`obsvp']*100
	escalar pct CostoFinancieroPorTot = costodeudaTot[`obsvp']/costodeudaTot[`obsvp']*100
	escalar mxnpc CostoFinancieroPC = costodeudaTot[`obsvp']/deflator[`obsvp']/Poblacion_ajustada[`obsvp']

	noisily _log cuadro fila "(*) Costo financiero" "CostoFinancieroMonto" "CostoFinancieroPIB" "CostoFinancieroPorTot" "CostoFinancieroPC", sep negrita
	noisily _log cuadro print, titulo("Requerimientos financieros, saldo histórico y deuda bruta, `anio'") unidad("`currency' `aniovp', miles de millones; per cápita en `currency'") ref("runbook §9")


	** 6.1 Gráfica tasas de interés **
	if "`nographs'" != "nographs" & "$nographs" == "" {
		** Variables en miles de pesos reales por persona **
		tempvar rfsp_pcm costo_pcm ing_pcm
		g `rfsp_pcm' = rfsp/pibY*100
		g `costo_pcm' = costofinanciero/pibY*100
		g `ing_pcm' = ingresos/pibY*100
		format `rfsp_pcm' `costo_pcm' `ing_pcm' %5.1fc
		
		if `"$textbook"' == "" {
			local graphtitle "{bf:Costo de la deuda}"
			local graphfuente "{bf:Fuente}: Elaborado por el CIEP, con informaci{c o'}n de la SHCP/EOFP, INEGI/BIE y $paqueteEconomico."
		}
		else {
			local graphtitle ""
			local graphfuente ""
		}

		tabstat `rfsp_pcm' `costo_pcm' `ing_pcm', stat(min max) by(anio) save
		tempname rango
		matrix `rango' = r(StatTotal)

		** Calcular el mínimo de ingresos per cápita en los 5 años centrales **
		summarize `ing_pcm' if anio >= `anioIniCentral' & anio <= `anioFinCentral' & `ing_pcm' != .
		local minval5 = r(min)
		summarize anio if round(`ing_pcm',0.001) == round(`minval5',0.001) & anio >= `anioIniCentral' & anio <= `anioFinCentral'
		local minanio5 = r(mean)

		** Posiciones desplazadas y espaciadas en x para que las barras queden lado a lado con más aire entre años **
		local anioIni = 2008
		local xgap = 1.25
		tempvar xpos anioL anioR
		g `xpos' = `anioIni' + (anio - `anioIni') * `xgap'
		g `anioL' = `xpos' - .2
		g `anioR' = `xpos' + .2

		local xlabellist ""
		forvalues y = `anioIni'/`lastexo' {
			local xp = `anioIni' + (`y' - `anioIni') * `xgap'
			local xlabellist `"`xlabellist' `xp' "`y'""'
		}
	
		twoway (bar `costo_pcm' `anioR' if anio > `=`anioIni'-1' & anio <= `aniofin', barwidth(.35) yaxis(3) ///
				pstyle(p2) lwidth(none)) ///
			(bar `costo_pcm' `anioR' if anio > `aniofin', barwidth(.35) yaxis(3) ///
				pstyle(p2) lwidth(none) fintensity(40)) ///
			(bar `rfsp_pcm' `anioL' if anio > `=`anioIni'-1' & anio <= `aniofin', barwidth(.35) ///
				pstyle(p1)) ///
			(bar `rfsp_pcm' `anioL' if anio > `aniofin' & anio <= `lastexo', barwidth(.35) ///
				pstyle(p1) lcolor(none) fintensity(40)) ///
			(connected `ing_pcm' `xpos' if anio > `=`anioIni'-1' & anio <= `aniofin', ///
				yaxis(2) mlabel(`ing_pcm') mlabposition(12) mlabcolor(black) pstyle(p3) lpattern(solid) lwidth(thick) ///
				msize(small) mlabsize(small)) ///
			(connected `ing_pcm' `xpos' if anio > `aniofin' & anio <= `lastexo', ///
				yaxis(2) mlabel(`ing_pcm') mlabposition(12) mlabcolor(black) pstyle(p3) lpattern(solid) lwidth(thick) ///
				msize(small) mlabsize(small) fintensity(40)) ///
			(scatter `rfsp_pcm' `anioL' if anio > `=`anioIni'-1' & anio <= `lastexo', ///
				yaxis(1) mlabel(`rfsp_pcm') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
			(scatter `costo_pcm' `anioR' if anio > `=`anioIni'-1' & anio <= `lastexo', ///
				yaxis(3) mlabel(`costo_pcm') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
			if `ing_pcm' != . & anio > `ultanio', ///
			title("`graphtitle'") ///
			caption("`graphfuente'") ///
			text(0 `anioIni' "{bf:% PIB}", ///
				size(medium) place(1) justification(right) bcolor(white) box) ///
			text(0 `=`anioIni'+(`anio'-`anioIni')*`xgap'' "{bf:$paqueteEconomico}", ///
				size(medium) place(1) justification(right) bcolor(white) box) ///
			ylabel(none) ///
			ylabel(none, axis(2)) ///
			ylabel(none, axis(3)) ///
			yscale(range(0 `=`rango'[2,1]*1.5') axis(1) noline) ///
			yscale(range(`=-`rango'[2,3]*.7' `=`rango'[2,3]*1.15') axis(2) noline) ///
			yscale(range(0 `=`rango'[2,1]*1.5') axis(3) noline) ///
			ytitle("") ///
			ytitle("", axis(2)) ///
			ytitle("", axis(3)) ///
			legend(on order(3 1 5) label(3 "Recaudación") label(1 "Costo financiero") label(5 "Endeudamiento")) ///
			xline(`=`anioIni'+(anioPE-.5-`anioIni')*`xgap'', lpattern(dash) lcolor(gs10)) ///
			xlabel(`xlabellist', noticks) xtitle("") ///
			name(tasasdeinteres, replace)
				
		graph save tasasdeinteres `"${SIMROOT}/users/$id/graphs/tasasdeinteres.gph"', replace
		capture confirm existence $export
		if _rc == 0 {
			graph export "$export/tasasdeinteres.png", replace name(tasasdeinteres)
		}

	}


	*********************************
	***                           ***
	**# 7 Efectos indicador deuda ***
	***                           ***
	*********************************
	*replace balprimario = balprimario + rfspOtros

	sort rfsp_pib
	scalar RFSPmaxPIB = rfsp_pib[1]
	scalar aniorfspmax = anio[1]
	scalar RFSPmax = rfsp[1]/deflator[1]
	scalar anioLP = `lastexo'
	sort anio

	escalar pctpib SHRFSPlastPIB = shrfsp_pib[`obslastexo']
	escalar mxnpc SHRFSPlastPC = shrfsp_pc[`obslastexo']
	escalar mxnpc SHRFSPlastLIF = shrfsp_lif[`obslastexo']

	** 7.1 Escalares para las frases del capítulo de deuda del libro **
	* Qué hace: guarda mínimos, máximos, promedios y años de la serie que ya está en memoria. No cambia ninguna variable ni ningún escalar anterior.
	* Qué significan los valores: la serie va del año siguiente a ultanio() al último de la proyección. Las parejas <nombre> y <nombre>Anio son el
	*   valor y su año; si el valor se repite, el primero. Todo va en % del PIB, salvo SHRFSPPCmin (pesos por persona, como SHRFSPPC), SHRFSPLIFmin
	*   (% de la recaudación) y SHRFSPExt* (% de la deuda). Suponen los parámetros de SIM.do §6: sin ellos no hay proyección, el año en curso trae
	*   solo los meses publicados y los escalares del último año salen vacíos, como SHRFSPlastPIB.
	* Por qué: esas cifras estaban escritas a mano en el libro. Así se actualizan con los archivos de Hacienda y una corrida.
	* Cuándo cambió y quién lo aprobó: 2-ene-2027; decisión de Ricardo Cantú del 28-dic-2026, ninguna cifra publicada se escribe a mano.
	* Dónde se usa: el capítulo de deuda del libro, desde statalatex_shrfsp.tex (scalarlatex, al final de este programa). La macro lleva el sufijo
	*   shrfsp y letras en lugar de dígitos: RFSPprom0916 es \RFSPpromAJBGshrfsp.
	local serie "anio > `ultanio' & anio <= `lastexo'"

	* Mínimos de la deuda: en % del PIB, por persona y en % de la recaudación *
	summarize shrfsp_pib if `serie'
	escalar pctpib SHRFSPPIBmin = r(min)
	summarize anio if `serie' & shrfsp_pib < . & shrfsp_pib == r(min)
	escalar anio SHRFSPPIBminAnio = r(min)
	summarize costofinanciero_pib if anio == scalar(SHRFSPPIBminAnio)
	escalar pctpib CostoFinancieroPIBmin = r(mean)			// costo financiero en el año del mínimo de la deuda, no el mínimo del costo

	summarize shrfsp_pc if `serie'
	escalar mxnpc SHRFSPPCmin = r(min)
	summarize anio if `serie' & shrfsp_pc < . & shrfsp_pc == r(min)
	escalar anio SHRFSPPCminAnio = r(min)

	summarize shrfsp_lif if `serie'
	escalar pct SHRFSPLIFmin = r(min)
	summarize anio if `serie' & shrfsp_lif < . & shrfsp_lif == r(min)
	escalar anio SHRFSPLIFminAnio = r(min)

	* Parte externa de la deuda. El mínimo y el repunte son el principio y el final de la mayor alza de la serie: el valor más bajo previo y el más
	*   alto que le sigue. No es el mínimo de toda la serie, porque la parte externa vuelve a bajar después del repunte. Se calcula con shrfspExterno:
	*   porExterno viene en proporción en los años observados y en por ciento en los proyectados *
	tempvar ext
	g double `ext' = shrfspExterno/shrfsp*100 if `serie'
	local kini = 0
	local kbajo = 0
	local kmin = 0
	local krep = 0
	forvalues k = 1(1)`=_N' {
		if `ext'[`k'] < . {
			if `kini' == 0 {
				foreach j in kini kbajo kmin krep {
					local `j' = `k'
				}
			}
			if `ext'[`k'] < `ext'[`kbajo'] {
				local kbajo = `k'
			}
			if `ext'[`k'] - `ext'[`kbajo'] > `ext'[`krep'] - `ext'[`kmin'] {
				local kmin = `kbajo'
				local krep = `k'
			}
		}
	}
	escalar pct SHRFSPExtIni = `ext'[`kini']
	escalar pct SHRFSPExtMin = `ext'[`kmin']
	escalar anio SHRFSPExtMinAnio = anio[`kmin']
	escalar pct SHRFSPExtRep = `ext'[`krep']
	escalar anio SHRFSPExtRepAnio = anio[`krep']
	escalar pct SHRFSPExtLast = `ext'[`obslastexo']

	* Recaudación desde 2004, con la proyección *
	tempvar lif
	g double `lif' = ingresos/pibY*100
	summarize `lif' if anio >= 2004 & anio <= `lastexo'
	escalar pctpib LIFPIBmin = r(min)
	escalar pctpib LIFPIBmax = r(max)

	* Proyección. El costo financiero va de un año después del Paquete al último; el año del Paquete ya está en CostoFinancieroPIB *
	summarize costofinanciero_pib if anio > `anio' & anio <= `lastexo'
	escalar pctpib CostoFinPIBminLP = r(min)
	escalar pctpib CostoFinPIBmaxLP = r(max)
	escalar pctpib RFSPlastPIB = rfsp_pib[`obslastexo']
	escalar pct rfspBalancePorTotLast = rfspBalance[`obslastexo']/rfsp[`obslastexo']*100

	* Balance primario: positivo es superávit. La variable balprimario lleva el signo contrario, porque suma a la deuda. El primer año de la
	*   proyección es el del Paquete *
	escalar pctpib PrimarioIniPIB = -balprimario_pib[`obsvp']
	escalar pctpib PrimarioLastPIB = -balprimario_pib[`obslastexo']

	* Efecto del déficit primario sobre la deuda, 2009 a 2014: positivo la aumenta, como en la gráfica efectoDeuda *
	summarize balprimario_pib if anio >= 2009 & anio <= 2014
	escalar pctpib EfectoPrimarioMin = r(min)
	escalar pctpib EfectoPrimarioMax = r(max)

	* Déficit (RFSP) por periodo. El último va de 2020 al último año con los doce meses publicados: no entran ni el año en curso ni la proyección *
	summarize anio if mes == 12 & rfsp_pib < .
	local aniocierre = r(max)
	summarize rfsp_pib if anio >= 2009 & anio <= 2016
	escalar pctpib RFSPprom0916 = r(mean)
	summarize rfsp_pib if anio >= 2017 & anio <= 2019
	escalar pctpib RFSPmin1719 = r(min)
	escalar pctpib RFSPmax1719 = r(max)
	summarize rfsp_pib if anio >= 2020 & anio <= `aniocierre'
	escalar pctpib RFSPmin20 = r(min)
	escalar pctpib RFSPmax20 = r(max)

	* Déficits continuos: el año más antiguo desde el que todos, hasta el último con doce meses, cierran con RFSP positivos. Si es el primero con dato,
	*   la serie no dice si antes también los hubo *
	summarize anio if rfsp_pib <= 0 & anio <= `aniocierre'
	local aniosuperavit = cond(r(N) > 0, r(max), 0)
	summarize anio if rfsp_pib < . & anio > `aniosuperavit' & anio <= `aniocierre'
	escalar anio RFSPcontinuoAnio = r(min)

	*replace balprimario_pib = -balprimario_pib + rfspOtros_pib

	g shrfspExternoUSD = shrfspExterno/tipoDeCambio
	g dif_shrfsp_pib = D.shrfsp_pib
	format dif_* %10.1fc

	// 1. Inflación e ingreso real
	gen crecimientoRealY = (pibYR / L.pibYR - 1) * 100

	// 2. Efecto crecimiento real sobre deuda
	gen efectoCrecimientoReal = - (var_pibY / 100 + (var_pibY/100*var_inflY/100)) * (L.shrfsp / pibY) * 100

	// 3. Efecto inflación sobre deuda
	gen efectoInflacion = - (var_indiceY / 100) * (L.shrfsp / pibY) * 100

	// 4. Efecto intereses internos
	gen efectoIntereses = (costofinanciero / pibY) * 100

	// 5. Efecto tipo de cambio
	gen efectoTipoCambio = (D.tipoDeCambio * L.shrfspExternoUSD / pibY) * 100

	// 6. Balance primario (ya como % del PIB)
	* asumimos que ya tienes `balprimario_pib`

	// 7. Total explicado
	gen efectoTotal = balprimario_pib + efectoCrecimientoReal + efectoInflacion + ///
			efectoIntereses + efectoTipoCambio

	// 8. Cambio observado en SHRFSP/PIB
	//gen dif_shrfsp_pib = (shrfsp / pibY - L.shrfsp / L.pibY) * 100

	// 9. Otros factores (ajustes contables, errores, etc.)
	gen efectoOtros = dif_shrfsp_pib - efectoTotal

	// 10. Efecto residual
	gen efectoResidual = efectoTotal + efectoOtros - dif_shrfsp_pib

	if "`nographs'" != "nographs" & "$nographs" == "" {
		local j = 100/(2023-`ultanio'+1)/2
		local i = 100/(`lastexo'-2023)/2

		** Gráfica por PIB **
		if `"$textbook"' == "" {
			local graphtitle "{bf:Efectos sobre el indicador de deuda pública}"
			local graphfuente "{bf:Fuente}: Elaborado por el CIEP, con informaci{c o'}n de la SHCP/EOFP, INEGI/BIE y $paqueteEconomico."
		}
		else {
			local graphtitle ""
			local graphfuente ""
		}

		graph bar balprimario_pib efectoCrecimientoReal efectoIntereses efectoTipoCambio efectoInflacion efectoOtros ///
			if balprimario_pib != . & anio > 2000, ///
			over(anio) stack ///
			blabel(, format(%5.1fc) color(black) size(small)) outergap(0) ///
			text(`textDeuda1', color(red) size(small)) ///
			text(`textDeuda2', color(green) size(small)) ///
			ytitle("% PIB") ///
			title("`graphtitle'") ///
			caption("`graphfuente'") ///
			legend(on position(6) rows(1) label(3 "Tasas de inter{c e'}s") ///
			label(6 "Inflaci{c o'}n") label(2 "Crec. Econ{c o'}mico") ///
			label(1 "Déficit Primario") label(5 "Inflación") label(6 "No presupuestario") ///
			label(4 "Tipo de cambio") region(margin(zero))) ///
			name(efectoDeuda, replace) ///
			///note("{bf:{c U'}ltimo dato}: `aniofin'm`mesfin'")
		
		capture confirm existence $export
		if _rc == 0 {
			graph export "$export/efectoDeuda.png", replace name(efectoDeuda)
		}
	}



	**********/
	*** END ***
	***********
	if "$output" == "output" {
		capture which scalarlatex
		if _rc {
			noisily _log aviso, tipo(Nota) texto("la opción output es solo-repo; no viaja al endpoint público")
		}
		else {
			noisily scalarlatex, log(shrfsp) alt(shrfsp)
		}

		* Nodo de deuda -> JSON. Misma clausura que scalarlatex (leccion
		* v8.0.11): este .ado esta PUBLICADO y corre en el VPS, asi que la
		* invocacion nunca es incondicional. Tres guards en serie:
		* $output (solo-repo) + scalarjson presente + driver presente.
		* Sin cualquiera de los tres, degradacion silenciosa. *
		capture which scalarjson
		if _rc {
			noisily _log aviso, tipo(Nota) texto("la opción output es solo-repo; no viaja al endpoint público")
		}
		else {
			capture confirm file `"${SIMROOT}/01_modulos/nodos/nodo-deuda.do"'
			if _rc == 0 {
				noisily run `"${SIMROOT}/01_modulos/nodos/nodo-deuda.do"'	// log legible: run, no do (el eco del driver no es log)
			}
		}
	}
	capture drop __*
	timer off 5
	timer list 5
	noisily _log tiempo, timer(5) texto("SHRFSP")

}
end



program define UpdateSHRFSP
	**********************************
	***                            ***
	**#     1 SHRFSP (acervos)     ***
	***                            ***
	**********************************
	noisily DatosAbiertos SHRF5000, $nographs
	drop clave_de_concepto nombre 
	rename monto shrfsp
	tempfile shrfsp
	save "`shrfsp'"

	** Interno **
	noisily DatosAbiertos SHRF5100, $nographs
	rename monto shrfspInterno
	tempfile shrfspinterno
	save "`shrfspinterno'"

	** Externo **
	noisily DatosAbiertos SHRF5200, $nographs
	rename monto shrfspExterno
	tempfile shrfspexterno
	save "`shrfspexterno'"


	** Deuda bruta **
	** OyE Interno **
	noisily DatosAbiertos XED110, $nographs
	rename monto shrfspOyEInterno
	tempfile shrfspOyEInterno
	save "`shrfspOyEInterno'"

	** OyE Externo **
	noisily DatosAbiertos XEB4020, $nographs
	rename monto shrfspOyEExterno
	tempfile shrfspOyEExterno
	save "`shrfspOyEExterno'"

	** Gobierno Federal Intero **
	noisily DatosAbiertos XED80, $nographs
	rename monto shrfspGobFedInterno
	tempfile shrfspGobFedInterno
	save "`shrfspGobFedInterno'"

	** Gobierno Federal Externo **
	noisily DatosAbiertos XEB4010, $nographs
	rename monto shrfspGobFedExterno
	tempfile shrfspGobFedExterno
	save "`shrfspGobFedExterno'"

	** Banca de desarrollo Intero **
	noisily DatosAbiertos XED140, $nographs
	rename monto shrfspBancaInterno
	tempfile shrfspBancaInterno
	save "`shrfspBancaInterno'"

	** Banca de desarrollo Externo **
	noisily DatosAbiertos XEB4030, $nographs
	rename monto shrfspBancaExterno
	tempfile shrfspBancaExterno
	save "`shrfspBancaExterno'"

	** Largo plazo interno **
	noisily DatosAbiertos XED50, $nographs
	rename monto shrfspLargoPlazoInterno
	tempfile shrfspLargoPlazoInterno
	save "`shrfspLargoPlazoInterno'"

	** Corto plazo interno **
	noisily DatosAbiertos XED60, $nographs
	rename monto shrfspCortoPlazoInterno
	tempfile shrfspCortoPlazoInterno
	save "`shrfspCortoPlazoInterno'"

	** Largo plazo externo **
	noisily DatosAbiertos XEB3010, $nographs
	rename monto shrfspLargoPlazoExterno
	tempfile shrfspLargoPlazoExterno
	save "`shrfspLargoPlazoExterno'"

	** Corto plazo externo **
	noisily DatosAbiertos XEB3020, $nographs
	rename monto shrfspCortoPlazoExterno
	tempfile shrfspCortoPlazoExterno
	save "`shrfspCortoPlazoExterno'"



	*******************************
	***                         ***
	***     2 RFSP (flujos)     ***
	***                         ***
	*******************************
	noisily DatosAbiertos RF000000SPFCS, $nographs reverse desde(2009)
	rename monto rfsp
	tempfile rfsp
	save "`rfsp'"

	** Endeudamiento presupuestario y no presupuestario **
	noisily DatosAbiertos RF000001SPFCS, $nographs reverse desde(2009)
	rename monto rfspBalance
	tempfile Balance
	save "`Balance'"

	** PIDIREGAS **
	noisily DatosAbiertos RF000002SPFCS, $nographs reverse desde(2009)
	rename monto rfspPIDIREGAS
	tempfile PIDIREGAS
	save "`PIDIREGAS'"

	** IPAB **
	noisily DatosAbiertos RF000003SPFCS, $nographs reverse desde(2009)
	rename monto rfspIPAB
	tempfile IPAB
	save "`IPAB'"

	** FONADIN **
	noisily DatosAbiertos RF000004SPFCS, $nographs reverse desde(2009)
	rename monto rfspFONADIN
	tempfile FONADIN
	save "`FONADIN'"

	** PROGRAMA DE DEUDORES **
	noisily DatosAbiertos RF000005SPFCS, $nographs reverse desde(2009)
	rename monto rfspDeudores
	tempfile Deudores
	save "`Deudores'"

	** BANCA DE DESARROLLO **
	noisily DatosAbiertos RF000006SPFCS, $nographs reverse desde(2009)
	rename monto rfspBanca
	tempfile Banca
	save "`Banca'"

	** ADECUACIONES PRESUPUESTARIAS **
	noisily DatosAbiertos RF000007SPFCS, $nographs reverse desde(2009)
	rename monto rfspAdecuaciones
	tempfile Adecuaciones
	save "`Adecuaciones'"



	************************************************
	***                                          ***
	***     3 Ajustes (RFSP vs. DIF. SHRFSP)     ***
	***                                          ***
	************************************************

	** Activos financieros internos del SP **
	noisily DatosAbiertos XED20, $nographs desde(2009)
	rename monto activosInt
	tempfile activosInt
	save "`activosInt'"

	** Activos financieros externos del SP **
	noisily DatosAbiertos XEB10, $nographs desde(2009)
	rename monto activosExt
	tempfile activosExt
	save "`activosExt'"

	** Diferimientos **
	noisily DatosAbiertos XOA0108, $nographs desde(2009)
	rename monto diferimientos
	tempfile diferimientos
	save "`diferimientos'"

	** Amortización **
	noisily DatosAbiertos IF03230, $nographs desde(2009)
	rename monto amortizacion
	tempfile amortizacion
	save "`amortizacion'"



	*************************************************
	***                                           ***
	***     4 Balance público (Endeudamiento)     ***
	***                                           ***
	*************************************************

	** Balance público **
	noisily _log seccion "UpdateSHRFSP" "Endeudamiento público, millones de pesos"
	noisily DatosAbiertos XAA, $nographs reverse
	rename monto balancepublico
	tempfile balancepublico
	save "`balancepublico'"
	
	noisily DatosAbiertos XAB, $nographs
	rename monto ingresos
	tempfile ingresos
	save "`ingresos'"
	
	noisily DatosAbiertos XAC, $nographs
	rename monto egresos
	tempfile egresos
	save "`egresos'"


	** Endeudamiento presupuestario **
	noisily DatosAbiertos XAA10, $nographs reverse
	rename monto presupuestario
	tempfile presupuestario
	save "`presupuestario'"

	** Endeudamiento no presupuestario **
	noisily DatosAbiertos XAA20, $nographs reverse
	rename monto nopresupuestario
	tempfile nopresupuestario
	save "`nopresupuestario'"


	****************************************
	* 4.1 Balance presupuestario (detalle) *

	** Gobierno Federal **
	noisily DatosAbiertos XAA11, $nographs
	rename monto gobiernofederal
	tempfile gobiernofederal
	save "`gobiernofederal'"

	** Pemex **
	noisily DatosAbiertos XAA1210, $nographs
	rename monto pemex
	tempfile pemex
	save "`pemex'"

	** CFE **
	noisily DatosAbiertos XOA0101, $nographs
	rename monto cfe
	tempfile cfe
	save "`cfe'"

	** IMSS **
	noisily DatosAbiertos XOA0105, $nographs
	rename monto imss
	tempfile imss
	save "`imss'"

	** ISSSTE **
	noisily DatosAbiertos XOA0106, $nographs
	rename monto issste
	tempfile issste
	save "`issste'"



	**********************************************
	***                                        ***
	***     5 Costo financiero de la deuda     ***
	***                                        ***
	**********************************************
	noisily _log seccion "UpdateSHRFSP" "Costo financiero de la deuda, millones de pesos"
	noisily DatosAbiertos XAC21, $nographs desde(2009)
	rename monto costofinanciero
	tempfile costofinanciero
	save "`costofinanciero'"

	** Gobierno Federal **
	noisily DatosAbiertos XBC21, $nographs desde(2009)
	rename monto costogobiernofederal
	tempfile costogobiernofederal
	save "`costogobiernofederal'"

	** Pemex **
	noisily DatosAbiertos XOA0160, $nographs
	rename monto costopemex
	tempfile costopemex
	save "`costopemex'"

	** CFE **
	noisily DatosAbiertos XOA0162, $nographs
	rename monto costocfe
	tempfile costocfe
	save "`costocfe'"

	** Costo de la deuda interna **
	noisily DatosAbiertos XOA0155, $nographs desde(2009)
	rename monto costodeudaInterno
	tempfile costodeudaII
	save "`costodeudaII'"

	** Costo de la deuda externa **
	noisily DatosAbiertos XOA0156, $nographs desde(2009)
	rename monto costodeudaExterno
	tempfile costodeudaEE
	save "`costodeudaEE'"



	********************************
	***                          ***
	***     6 Tipo de cambio     ***
	***                          ***
	********************************

	* Deuda en pesos *
	noisily DatosAbiertos XET30, $nographs
	rename monto deudaMXN		
	tempfile MXN
	save "`MXN'"

	* Deuda en dólares *
	noisily DatosAbiertos XET40, $nographs
	rename monto deudaUSD
	tempfile USD
	save "`USD'"



	**********************/
	***                 ***
	***     7 Merge     ***
	***                 ***
	***********************

	* Acervos *
	use `shrfsp', clear
	merge 1:1 (anio) using "`shrfspinterno'", nogen
	merge 1:1 (anio) using "`shrfspexterno'", nogen
	merge 1:1 (anio) using "`shrfspOyEInterno'", nogen
	merge 1:1 (anio) using "`shrfspOyEExterno'", nogen
	merge 1:1 (anio) using "`shrfspGobFedInterno'", nogen
	merge 1:1 (anio) using "`shrfspGobFedExterno'", nogen
	merge 1:1 (anio) using "`shrfspBancaInterno'", nogen
	merge 1:1 (anio) using "`shrfspBancaExterno'", nogen
	merge 1:1 (anio) using "`shrfspLargoPlazoInterno'", nogen
	merge 1:1 (anio) using "`shrfspCortoPlazoInterno'", nogen
	merge 1:1 (anio) using "`shrfspLargoPlazoExterno'", nogen
	merge 1:1 (anio) using "`shrfspCortoPlazoExterno'", nogen

	* Flujos *
	merge 1:1 (anio) using "`rfsp'", nogen
	merge 1:1 (anio) using "`Balance'", nogen
	merge 1:1 (anio) using "`PIDIREGAS'", nogen
	merge 1:1 (anio) using "`IPAB'", nogen
	merge 1:1 (anio) using "`FONADIN'", nogen
	merge 1:1 (anio) using "`Deudores'", nogen
	merge 1:1 (anio) using "`Banca'", nogen
	merge 1:1 (anio) using "`Adecuaciones'", nogen

	* Adecuaciones *
	merge 1:1 (anio) using "`balancepublico'", nogen
	merge 1:1 (anio) using "`ingresos'", nogen
	merge 1:1 (anio) using "`egresos'", nogen
	merge 1:1 (anio) using "`presupuestario'", nogen
	merge 1:1 (anio) using "`nopresupuestario'", nogen
	merge 1:1 (anio) using "`activosInt'", nogen
	merge 1:1 (anio) using "`activosExt'", nogen
	merge 1:1 (anio) using "`diferimientos'", nogen
	merge 1:1 (anio) using "`amortizacion'", nogen

	* Tipo de cambio *
	merge 1:1 (anio) using "`MXN'", nogen
	merge 1:1 (anio) using "`USD'", nogen

	* Costos financieros *
	merge 1:1 (anio) using "`costodeudaII'", nogen update
	merge 1:1 (anio) using "`costodeudaEE'", nogen update
	merge 1:1 (anio) using "`costopemex'", nogen update
	merge 1:1 (anio) using "`costocfe'", nogen update
	merge 1:1 (anio) using "`costofinanciero'", nogen update
	tsset anio

	* Tipo de cambio *
	g double tipoDeCambio = deudaMXN/deudaUSD
	format tipoDeCambio %7.2fc

	* Porcentaje interna y externa *
	g porInterno = shrfspInterno/shrfsp
	g porExterno = shrfspExterno/shrfsp

	* Balance primario *
	g balprimario = rfsp - costofinanciero
	format balprimario %20.0fc

	* Guardar *
	compress
	capture mkdir `"${SIMROOT}/master/"'
	if `c(version)' > 13.1 {
		saveold `"${SIMROOT}/master/SHRFSP.dta"', replace version(13)
	}
	else {
		save `"${SIMROOT}/master/SHRFSP.dta"', replace
	}
end
