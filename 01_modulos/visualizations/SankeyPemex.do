********************************
***                          ***
*** LINGO, Sankey's de Pemex ***
***                          ***
********************************
** §1 Propósito: un diagrama de flujos por año con las cuentas de Pemex y lo que da y recibe de la Federación. Ninguna cifra se escribe aquí.
** §2 Entradas:
**   Energia.do: ventas, otros ingresos, derechos, gasto, apoyos patrimoniales (PEF) y los dos balances. La regla de cada uno vive allá.
**   DatosAbiertos, destinos de lo que recibe el FMP: XOA0807 (total de transferencias ordinarias; igual a FMP_Derechos desde 2016) y, dentro de
**   él, lo que va a la Tesorería: XOA0814 (fiscalización), XOA0815 (municipios), XOA0816 (anticipo) y XOA0817 (presupuesto). El resto se
**   queda en fondos: estabilización, entidades productoras e investigación.
** §3 Definiciones:
**   Años: los observados completos en Energia.do que además tienen destinos del FMP.
**   Derechos que pasan por el FMP = los de Pemex, sin exceder lo que el FMP repartió; el sobrante va directo a la Federación. El FMP también recibe
**   lo que pagan los contratos: por eso su total puede superar los derechos de Pemex. Esa parte no es de Pemex y no entra al diagrama.
**   Lo que se queda en fondos del FMP = esos derechos por la proporción de XOA0807 que no va a la Tesorería. Supuesto aceptado por Ricardo Cantú
**   el 29-dic-2026, que cada archivo de salida lleva en su nota: Hacienda no separa qué parte de los fondos del FMP viene de Pemex; se supone la
**   misma proporción que en el total.
**   Balance fiscal del diagrama = el de Energia.do menos lo que se queda en los fondos del FMP: ese dinero no llega a la Tesorería.
**   Un balance negativo se dibuja al revés y se llama déficit; la nota de la gráfica (let nota<año>, en el mismo .js) da su monto.
** §4 Comprobaciones, siempre y a un peso: ingresos - gastos = balance financiero; balance fiscal = el de Energia.do menos los fondos; y en cada
**   nodo intermedio entra lo mismo que sale. El .js redondea cada flujo a miles de millones: ahí el cierre es salvo redondeo.
** §6 Salidas: users/$id/SankeyPemex/sankey-<año>.js. Queda en memoria la serie anual, en pesos corrientes.
if `"${SIMROOT}"' == "" {
	di as err "SankeyPemex.do: falta la global SIMROOT (la raíz del repo). Corre antes profile.do o SIM.do §0, o define: global SIMROOT \"<carpeta del repo>\""
	exit 198
}
if "$id" == "" {
	di as err "SankeyPemex.do: falta la global id (la carpeta users/<id>/ donde SankeySumLoop escribe SankeyPemex/). Corre antes profile.do o SIM.do §0, o define: global id \"<usuario>\""
	exit 198
}
foreach s in anioPE aniovp {
	capture confirm scalar `s'
	if _rc {
		di as err "SankeyPemex.do: falta el escalar `s', que lee Energia.do. Corre antes profile.do o SIM.do §0"
		exit 198
	}
}
capture mkdir "${SIMROOT}/users/$id"
capture mkdir "${SIMROOT}/users/$id/SankeyPemex"
cd "${SIMROOT}"


*************************
***                   ***
*** 1. Bases de datos ***
***                   ***
*************************
** 1.1. Destinos del FMP **
tempfile destinos
local primera = 1
foreach clave in XOA0807 XOA0814 XOA0815 XOA0816 XOA0817 {
	quietly {
		DatosAbiertos `clave', nog
		keep if mes == 12
		keep anio monto
		rename monto `clave'
		if !`primera' merge 1:1 anio using `destinos', nogen
		save `destinos', replace
	}
	local primera = 0
}

** 1.2. Cuentas de Pemex: la serie de Energia.do, sin sus gráficas ni sus archivos **
local nographs "$nographs"
local export `"$export"'
global nographs "nographs"
global export ""
capture noisily quietly run "${SIMROOT}/01_modulos/libro/Energia.do"
local rc = _rc
global nographs "`nographs'"
global export `"`export'"'
if `rc' exit `rc'

quietly {
	keep if !presupuesto
	merge 1:1 anio using `destinos', nogen keep(match)
	g double aTesoreria = XOA0814 + XOA0815 + XOA0816 + XOA0817
	keep if XOA0807 > 0 & XOA0807 < . & aTesoreria < .
	sort anio
}


*************************
***                   ***
*** 2. Cuentas        ***
***                   ***
*************************
g double externosP = otrosP - apoyoP
g double operativosP = progP - pensP - invP
g double porFMP = min(derechosP, XOA0807)
g double directo = derechosP - porFMP
g double tesoreria = porFMP*aTesoreria/XOA0807
g double fondos = porFMP - tesoreria
g double financiero = (ventasP + externosP + apoyoP) - (derechosP + operativosP + pensP + invP + deudaP)
g double fiscal = directo + tesoreria + financiero - apoyoP
format externosP-fiscal %20.0fc

noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") flex
foreach t in Apoyos FMP Derechos "Por FMP" Fondos Financiero Fiscal "Fiscal Energia" {
	noisily _log cuadro col, titulo("`t'") fmt(%11.0fc) escala(1e6)
}
forvalues i = 1/`=_N' {
	noisily _log cuadro fila "`=anio[`i']'" "apoyoP[`i']" "XOA0807[`i']" "derechosP[`i']" "porFMP[`i']" "fondos[`i']" "financiero[`i']" "fiscal[`i']" "balsinP[`i']"
}
noisily _log cuadro nota "Fiscal = Fiscal Energia - Fondos, lo que se queda en los fondos del FMP."
noisily _log cuadro print, titulo("Pemex: lo que dibuja cada diagrama") unidad("pesos corrientes, millones") ref("SHCP")
assert abs(financiero - balconP) < 1
assert abs(fiscal - (balsinP - fondos)) < 1


*************************
***                   ***
*** 3. Diagramas      ***
***                   ***
*************************
tempfile serie
quietly save `serie'
forvalues i = 1/`=_N' {
	quietly use `serie', clear
	local anio = anio[`i']

	** 3.1. Flujos: origen, destino y monto **
	tempname flujos
	tempfile eje
	postfile `flujos' str20(de a) double pesos using `eje'
	foreach f in "_Ventas Pemex ventasP" "Otros_Ingresos Pemex externosP" "Apoyos_Patrimoniales Pemex apoyoP" ///
		"Pemex Derechos_y_Enteros derechosP" "Pemex _Gastos_Operativos operativosP" "Pemex _Gastos_Financieros deudaP" ///
		"Pemex _Pensiones pensP" "Pemex _Inversión invP" "Derechos_y_Enteros FMP porFMP" "Derechos_y_Enteros Federación directo" ///
		"FMP Federación tesoreria" "FMP Fondos_del_FMP fondos" "Federación Apoyos_Patrimoniales apoyoP" {
		tokenize "`f'"
		post `flujos' ("`1'") ("`2'") (`3'[`i'])
	}
	local nota "Balance fiscal: descuenta `=trim(string(fondos[`i']/1e6, "%12.0fc"))' millones de pesos de derechos que se quedan en los fondos del FMP. Hacienda no separa qué parte de los fondos del FMP viene de Pemex; se supone la misma proporción que en el total."
	if financiero[`i'] >= 0 {
		post `flujos' ("Pemex") ("__BALANCE_FINANCIERO") (financiero[`i'])
		post `flujos' ("__BALANCE_FINANCIERO") ("Federación") (financiero[`i'])
	}
	else {
		post `flujos' ("Federación") ("DÉFICIT_FINANCIERO") (-financiero[`i'])
		post `flujos' ("DÉFICIT_FINANCIERO") ("Pemex") (-financiero[`i'])
		local nota "`nota' El balance financiero de Pemex es negativo, `=trim(string(financiero[`i']/1e6, "%12.0fc"))' millones: se dibuja al revés, como lo que falta para cubrir su gasto, y se resta del balance fiscal. No es una transferencia de la Federación."
	}
	if fiscal[`i'] >= 0 post `flujos' ("Federación") ("BALANCE_FISCAL") (fiscal[`i'])
	else {
		post `flujos' ("DÉFICIT_FISCAL") ("Federación") (-fiscal[`i'])
		local nota "`nota' El balance fiscal es negativo, `=trim(string(fiscal[`i']/1e6, "%12.0fc"))' millones: se dibuja al revés."
	}
	postclose `flujos'

	** 3.2. Cierre: en cada nodo con entradas y salidas, entra lo mismo que sale **
	quietly {
		use `eje', clear
		assert pesos >= 0 & pesos < .
		drop if pesos == 0
		save `eje', replace
		collapse (sum) entra=pesos, by(a)
		rename a nodo
		tempfile entradas
		save `entradas'
		use `eje', clear
		collapse (sum) sale=pesos, by(de)
		rename de nodo
		merge 1:1 nodo using `entradas', keep(match) nogen
		count if inlist(nodo, "Pemex", "Derechos_y_Enteros", "FMP", "Federación")
		assert r(N) == 4
	}
	assert abs(entra - sale) < 1

	** 3.3. Archivo **
	quietly {
		use `eje', clear
		g anio = `anio'
		encode de, g(from)
		encode a, g(to)
		g double profile = pesos/1e9
		save `eje', replace
	}
	noisily SankeySumLoop, anio(`anio') name(`anio') folder(SankeyPemex) a(`eje')
	tempname js
	file open `js' using "${SIMROOT}/users/$id/SankeyPemex/sankey-`anio'.js", write text append
	file write `js' `"let nota`anio' = "`nota'";"' _n
	file close `js'
}
quietly use `serie', clear
