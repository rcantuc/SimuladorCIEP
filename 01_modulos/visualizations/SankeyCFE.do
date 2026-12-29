********************************
***                          ***
*** LINGO, Sankey's de CFE   ***
***                          ***
********************************
** §1 Propósito: un diagrama de flujos por año con las cuentas de CFE y lo que da y recibe de la Federación. Ninguna cifra se escribe aquí.
** §2 Entradas: Energia.do (ventas, otros ingresos, subsidios, derechos, gasto y los dos balances). La regla de cada uno vive allá.
** §3 Definiciones:
**   Años: los observados completos en Energia.do.
**   Balance fiscal = balance financiero menos los subsidios, más los derechos y enteros. Hacienda reporta esos derechos en cero todos los años y
**   Energia.do no los suma: si un año dejan de ser cero, la comprobación del balance fiscal detiene la corrida.
**   Un balance negativo se dibuja al revés y se llama déficit; la inversión negativa también se dibuja al revés, como entrada. La nota de la
**   gráfica (let nota<año>, en el mismo .js) da los montos.
** §4 Comprobaciones, siempre y a un peso: ingresos - gastos = balance financiero de Energia.do; balance fiscal = el de Energia.do; y en cada
**   nodo intermedio entra lo mismo que sale. El .js redondea cada flujo a miles de millones: ahí el cierre es salvo redondeo.
** §6 Salidas: users/$id/SankeyCFE/sankey-<año>.js. Queda en memoria la serie anual, en pesos corrientes.
if `"${SIMROOT}"' == "" {
	di as err "SankeyCFE.do: falta la global SIMROOT (la raíz del repo). Corre antes profile.do o SIM.do §0, o define: global SIMROOT \"<carpeta del repo>\""
	exit 198
}
if "$id" == "" {
	di as err "SankeyCFE.do: falta la global id (la carpeta users/<id>/ donde SankeySumLoop escribe SankeyCFE/). Corre antes profile.do o SIM.do §0, o define: global id \"<usuario>\""
	exit 198
}
foreach s in anioPE aniovp {
	capture confirm scalar `s'
	if _rc {
		di as err "SankeyCFE.do: falta el escalar `s', que lee Energia.do. Corre antes profile.do o SIM.do §0"
		exit 198
	}
}
capture mkdir "${SIMROOT}/users/$id"
capture mkdir "${SIMROOT}/users/$id/SankeyCFE"
cd "${SIMROOT}"


*************************
***                   ***
*** 1. Bases de datos ***
***                   ***
*************************
** Cuentas de CFE: la serie de Energia.do, sin sus gráficas ni sus archivos **
local nographs "$nographs"
local export `"$export"'
global nographs "nographs"
global export ""
capture noisily quietly run "${SIMROOT}/01_modulos/libro/Energia.do"
local rc = _rc
global nographs "`nographs'"
global export `"`export'"'
if `rc' exit `rc'

quietly keep if !presupuesto
sort anio


*************************
***                   ***
*** 2. Cuentas        ***
***                   ***
*************************
g double operativosC = progC - pensC - invC
g double financiero = (ventasC + otrosC + apoyoC) - (derechosC + operativosC + pensC + invC + deudaC)
g double fiscal = derechosC + financiero - apoyoC
format operativosC-fiscal %20.0fc

noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") flex
foreach t in Ventas Otros Subsidios Gasto Financiero Fiscal {
	noisily _log cuadro col, titulo("`t'") fmt(%11.0fc) escala(1e6)
}
forvalues i = 1/`=_N' {
	noisily _log cuadro fila "`=anio[`i']'" "ventasC[`i']" "otrosC[`i']" "apoyoC[`i']" "totalC[`i']" "financiero[`i']" "fiscal[`i']"
}
noisily _log cuadro print, titulo("CFE: lo que dibuja cada diagrama") unidad("pesos corrientes, millones") ref("SHCP")
assert abs(financiero - balconC) < 1
assert abs(fiscal - balsinC) < 1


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
	local intermedios = 2 + (apoyoC[`i'] != 0) + (derechosC[`i'] != 0)

	** 3.1. Flujos: origen, destino y monto **
	tempname flujos
	tempfile eje
	postfile `flujos' str20(de a) double pesos using `eje'
	foreach f in "_Ventas CFE ventasC" "Otros_Ingresos CFE otrosC" "Subsidios CFE apoyoC" "CFE Derechos_y_Enteros derechosC" ///
		"CFE _Gastos_Operativos operativosC" "CFE _Gastos_Financieros deudaC" "CFE _Pensiones pensC" ///
		"Derechos_y_Enteros Federación derechosC" "Federación Subsidios apoyoC" {
		tokenize "`f'"
		post `flujos' ("`1'") ("`2'") (`3'[`i'])
	}
	local nota "Balance fiscal: es el balance financiero menos los subsidios de la Federación."
	if invC[`i'] >= 0 post `flujos' ("CFE") ("_Inversión") (invC[`i'])
	else {
		post `flujos' ("_Inversión") ("CFE") (-invC[`i'])
		local nota "`nota' Hacienda reporta una inversión negativa, `=trim(string(invC[`i']/1e6, "%12.0fc"))' millones: se dibuja al revés, como entrada."
	}
	if financiero[`i'] >= 0 {
		post `flujos' ("CFE") ("__BALANCE_FINANCIERO") (financiero[`i'])
		post `flujos' ("__BALANCE_FINANCIERO") ("Federación") (financiero[`i'])
	}
	else {
		post `flujos' ("Federación") ("DÉFICIT_FINANCIERO") (-financiero[`i'])
		post `flujos' ("DÉFICIT_FINANCIERO") ("CFE") (-financiero[`i'])
		local nota "`nota' El balance financiero de CFE es negativo, `=trim(string(financiero[`i']/1e6, "%12.0fc"))' millones: se dibuja al revés, como lo que falta para cubrir su gasto, y se resta del balance fiscal. No es una transferencia de la Federación."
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
		count if inlist(nodo, "CFE", "Federación", "Subsidios", "Derechos_y_Enteros")
		assert r(N) == `intermedios'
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
	noisily SankeySumLoop, anio(`anio') name(`anio') folder(SankeyCFE) a(`eje')
	tempname js
	file open `js' using "${SIMROOT}/users/$id/SankeyCFE/sankey-`anio'.js", write text append
	file write `js' `"let nota`anio' = "`nota'";"' _n
	file close `js'
}
quietly use `serie', clear
