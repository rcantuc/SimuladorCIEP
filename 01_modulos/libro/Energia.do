******************************************
****                                  ****
****    LIBRO: PEMEX, CFE Y FMP       ****
****                                  ****
******************************************
** §1 Propósito: las cifras y las gráficas del capítulo de Energía del libro (balances de Pemex y de CFE, ingresos del FMP). SIM.do no
**   lo llama. Ninguna cifra se escribe aquí: todas salen de las series de Hacienda, con las mismas claves que SankeyPemex.do y SankeyCFE.do.
** §2 Entradas:
**   Observado: DatosAbiertos (XKC* de Pemex, XKD* de CFE, FMP_Derechos), solo años con los doce meses.
**   Presupuesto, para los años siguientes hasta anioPE: LIF (ingresos propios y FMP) y PEF (ramos 52 y 53). Aprobado si ya hay; si no, proyecto.
**   Apoyos patrimoniales a Pemex: PEF, ramo 18, partida 73903, programas de hidrocarburos (P003 hasta 2025, P038 desde 2026).
**   Subsidio a CFE en años de presupuesto: PEF, ramo 23, programa 129, Subsidios a las Tarifas Eléctricas (XKD0122 en lo observado).
**   Derechos que paga Pemex: XKC0113, la serie que ya se resta de las ventas; solo en lo observado. El presupuesto no los publica, y las
**   transferencias del FMP no los sustituyen porque incluyen lo que pagan los contratos: sin derechos, esos años no tienen balance fiscal de Pemex.
** §3 Definiciones:
**   Ingresos propios = ventas - derechos y enteros. Gasto total = gasto programable + costo de la deuda.
**   Otros ingresos de Pemex = XKC0179, que incluye los apoyos patrimoniales. La LIF también los trae dentro de los ingresos propios de Pemex:
**   en los años de presupuesto se separan con el PEF, y otros ingresos es solo el apoyo.
**   Balance financiero = ingresos propios + otros ingresos (+ subsidio, en CFE) - gasto total.
**   Balance fiscal de Pemex = balance financiero, menos los apoyos patrimoniales, más los derechos que paga (la regla de SankeyPemex.do).
**   Los derechos no se suman dos veces: los ingresos propios ya los restan y aquí se devuelven; un assert lo comprueba contra las ventas.
**   PemexDerechos, PemexBalanceSin y la gráfica Balance_Pemex_sin llegan al último año con derechos observados (EneObservado), no a anioPE.
**   Balance fiscal de CFE = el financiero sin el subsidio.
** §6 Salidas, solo con $export: statalatex_energia.tex (macros \…ene) y Balance_Pemex_con, Balance_Pemex_sin, Balance_CFE_con,
**   Balance_CFE_sin y evolucion_FMP (.png). Queda en memoria la serie anual, en pesos corrientes; de ahí la toma SankeyPemex.do.
** Uso: run 01_modulos/libro/Energia.do [<anioPE>]   (default: el escalar anioPE; los pesos constantes son del escalar aniovp)
if "`1'" != "" local aniope = `1'
else local aniope = scalar(anioPE)
local aniovp = scalar(aniovp)
local desde = 2014				// primer año de la serie: apertura del sector y creación del FMP
local desdeFMP = 2018			// año contra el que el libro mide la caída del FMP
noisily _log modulo "Libro  ·  Pemex, CFE y FMP, `desde'-`aniope', pesos de `aniovp'" ref("SHCP")


*********************
** 1 Base de datos **
*********************
** 1.1 Observado **
tempfile serie
local primera = 1
foreach par in "XKC0106 ventasP" "XKC0113 derechosP" "XKC0179 otrosP" "XKC0131 progP" "XKC0139 pensP" "XKC0145 invP" "XKC0157 deudaP" ///
	"XKD0106 ventasC" "XKD0113 derechosC" "XKD0179 otrosC" "XKD0122 apoyoC" "XKD0131 progC" "XKD0139 pensC" "XKD0145 invC" "XKD0157 deudaC" ///
	"FMP_Derechos fmp" {
	gettoken clave var : par
	local var = trim("`var'")
	quietly {
		DatosAbiertos `clave', nog
		keep if anio >= `desde'
		rename (monto mes) (`var' mes_`var')
		keep anio `var' mes_`var'
		if !`primera' merge 1:1 anio using `serie', nogen assert(match)
		save `serie', replace
	}
	local primera = 0
}
egen mes = rowmin(mes_*)
drop mes_*
quietly summarize anio if mes == 12, meanonly
local ultimo = r(max)
quietly summarize mes if anio > `ultimo', meanonly
if r(N) > 0 noisily _log aviso, tipo(Nota) texto("`=`ultimo'+1' solo tiene `r(min)' meses observados: no entra a la serie; se usa el presupuesto")
quietly keep if anio <= `ultimo'
g propiosP = ventasP - derechosP
g propiosC = ventasC - derechosC
g presupuesto = 0
quietly save `serie', replace

** 1.2 Apoyos patrimoniales a Pemex y presupuesto de los años siguientes **
quietly {
	PEF if anio >= `desde' & (inlist(ramo, 52, 53) | (ramo == 18 & objeto == 73903 & strpos(lower(desc_pp), "hidrocarburos")) ///
		| (ramo == 23 & modalidad == "U" & pp == 129)), base
	g apoyoP = gasto if ramo == 18
	g apoyoC = gasto if ramo == 23
	g progP = gasto if ramo == 52 & ramo_tipo == 4
	g deudaP = gasto if ramo == 52 & ramo_tipo == 7
	g progC = gasto if ramo == 53 & ramo_tipo == 4
	g deudaC = gasto if ramo == 53 & ramo_tipo == 7
	collapse (sum) apoyoP apoyoC prog? deuda? aprobado, by(anio)
	g gastoAprobado = aprobado > 0
	drop aprobado
	tempfile pef
	save `pef'

	LIF if anio > `ultimo' & anio <= `aniope', base
	replace LIF = ILIF if LIF == 0 | LIF == .
	g propiosP = LIF if strpos(nombre, "Ingresos Propios de Petróleos Mexicanos")
	g propiosC = LIF if strpos(nombre, "Ingreso Propio de la Comisión Federal de Electricidad")
	g fmp = LIF if strpos(nombre, "Transferencias ordinarias del Fondo Mexicano del Petróleo")
	collapse (sum) propiosP propiosC fmp, by(anio)
	merge 1:1 anio using `pef', nogen keep(match)
	replace propiosP = propiosP - apoyoP
	g otrosP = apoyoP
	g otrosC = 0
	g presupuesto = 1
	append using `serie'
	merge 1:1 anio using `pef', nogen keep(1 3 4 5) keepus(apoyoP gastoAprobado) update
	sort anio
}
assert propiosP != . & propiosC != . & fmp != . & apoyoP != . & apoyoC != . & progP != . & progC != .
assert otrosP >= apoyoP
assert (derechosP == .) == presupuesto
quietly summarize anio if derechosP != ., meanonly
local ultimoDer = r(max)

** 1.3 Balances y deflactor **
foreach e in P C {
	g total`e' = prog`e' + deuda`e'
}
g balconP = propiosP + otrosP - totalP
g balsinP = balconP - apoyoP + derechosP
assert abs(balsinP - (ventasP + otrosP - apoyoP - totalP)) < 1 if !presupuesto		// los derechos entran una sola vez
g balconC = propiosC + otrosC + apoyoC - totalC
g balsinC = balconC - apoyoC
g otrosnetoP = otrosP - apoyoP
g otrosnetoC = otrosC
quietly {
	preserve
	PIBDeflactor, nographs nooutput
	keep anio deflator
	tempfile deflactor
	save `deflactor'
	restore
	merge 1:1 anio using `deflactor', nogen keep(match)
	sort anio
}
foreach k in propios otros total prog deuda apoyo balcon balsin otrosneto {
	foreach e in P C {
		g `k'`e'R = `k'`e'/deflator
	}
}
g derechosPR = derechosP/deflator
g fmpR = fmp/deflator
format propios* derechos* otros* total* prog* deuda* apoyo* bal* fmp* %20.0fc


*****************
** 2 Escalares **
*****************
* custom: el libro cita los promedios en miles de millones y los montos en millones, ambos sin decimales; mxn los daría con uno *
escalar anio EneDesde = `desde'
escalar anio EneObservado = `ultimo'
escalar anio EnePresupuesto = `aniope'
escalar anio EneFMPDesde = `desdeFMP'
foreach par in "P Pemex" "C CFE" {
	gettoken e empresa : par
	local empresa = trim("`empresa'")
	foreach con in "propios Propios" "derechos Derechos" "otros Otros" "apoyo Apoyo" "total Total" "prog Prog" "deuda Deuda" "balcon Balance" "balsin BalanceSin" {
		gettoken k concepto : con
		if "`k'`e'" == "derechosC" continue
		local concepto = trim("`concepto'")
		quietly summarize `k'`e'R if !presupuesto, meanonly
		escalar custom(%12.0fc) `empresa'`concepto'Prom = r(mean)/1e9
		quietly summarize `k'`e' if !presupuesto, meanonly
		escalar custom(%12.0fc) `empresa'`concepto'PromNom = r(mean)/1e9
		quietly summarize `k'`e' if anio == `ultimo', meanonly
		escalar custom(%12.0fc) `empresa'`concepto'Obs = r(mean)/1e6
		quietly summarize `k'`e' if anio == `=cond(inlist("`k'`e'", "derechosP", "balsinP"), `ultimoDer', `aniope')', meanonly
		escalar custom(%12.0fc) `empresa'`concepto' = r(mean)/1e6
	}
}
escalar pct PemexPropiosPct = scalar(PemexPropios)/(scalar(PemexPropios)+scalar(PemexOtros))*100
escalar pct CFEPropiosPct = scalar(CFEPropios)/(scalar(CFEPropios)+scalar(CFEOtros)+scalar(CFEApoyo))*100
foreach par in "fmpR FMPCaida" "fmp FMPCaidaNom" {
	gettoken k nombre : par
	quietly summarize `k' if anio == `desdeFMP', meanonly
	local inicial = r(mean)
	quietly summarize `k' if anio == `aniope', meanonly
	escalar pct `=trim("`nombre'")' = (1-r(mean)/`inicial')*100
}
quietly summarize fmp if anio == `aniope', meanonly
escalar custom(%12.0fc) FMPIngresos = r(mean)/1e6
quietly summarize fmp if anio == `ultimo', meanonly
escalar custom(%12.0fc) FMPIngresosObs = r(mean)/1e6

foreach par in "P Pemex" "C CFE" {
	gettoken e empresa : par
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Año") flex
	foreach t in Propios Otros Apoyo Programable Deuda Financiero `=cond("`e'" == "P", "Derechos", "")' Fiscal {
		noisily _log cuadro col, titulo("`t'") fmt(%11.0fc) escala(1e6)
	}
	forvalues i = 1/`=_N' {
		local derechos ""
		if "`e'" == "P" local derechos `""derechosP[`i']""'
		noisily _log cuadro fila "`=anio[`i']' `=cond(presupuesto[`i'], cond(gastoAprobado[`i'], "aprobado", "proyecto"), "")'" ///
			"propios`e'[`i']" "otros`e'[`i']" "apoyo`e'[`i']" "prog`e'[`i']" "deuda`e'[`i']" "balcon`e'[`i']" `derechos' "balsin`e'[`i']"
	}
	if "`e'" == "P" noisily _log cuadro nota "El presupuesto no publica los derechos que paga Pemex: esos años no tienen balance fiscal."
	noisily _log cuadro print, titulo("`=trim("`empresa'")': ingresos, gasto y balances") unidad("pesos corrientes, millones") ref("SHCP")
}
noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") flex
noisily _log cuadro col, titulo("Corrientes") fmt(%12.0fc) escala(1e6)
noisily _log cuadro col, titulo("De `aniovp'") fmt(%12.0fc) escala(1e6)
forvalues i = 1/`=_N' {
	noisily _log cuadro fila "`=anio[`i']' `=cond(presupuesto[`i'], cond(gastoAprobado[`i'], "aprobado", "proyecto"), "")'" "fmp[`i']" "fmpR[`i']"
}
noisily _log cuadro print, titulo("Ingresos del FMP") unidad("pesos, millones") ref("SHCP")
if "$export" != "" noisily scalarlatex, log(energia) alt(ene)


*****************
** 3 Gráficas  **
*****************
if "$nographs" == "" {
	preserve
	quietly levelsof anio if presupuesto & gastoAprobado, local(aprobados) clean separate(", ")
	quietly levelsof anio if presupuesto & !gastoAprobado, local(proyectos) clean separate(", ")
	local notaObs "Miles de millones de pesos de `aniovp'. Observado hasta `ultimo'."
	local nota "`notaObs'"
	if "`aprobados'" != "" local nota "`nota' Presupuesto aprobado: `aprobados'."
	if "`proyectos'" != "" local nota "`nota' Proyecto de presupuesto: `proyectos'."
	local ejes `"xtitle("") ylabel(, format(%7.0fc)) ytitle("") yline(0, lcolor(black) lpattern(solid))"'
	local formula "Balance fiscal = balance financiero, menos los apoyos patrimoniales, más los derechos que paga Pemex."
	if "`aprobados'`proyectos'" != "" local formula "`formula' El presupuesto no publica esos derechos."
	if "$export" == "" local fuente "{bf:Fuente}: Elaborado por el CIEP, con información de la SHCP."

	foreach v of varlist *R {
		quietly replace `v' = `v'/1e9
	}
	g xi = anio - .2
	g xg = anio + .2
	g cero = 0
	foreach graf in "Balance_Pemex_con P con Pemex: balance financiero" "Balance_Pemex_sin P sin Pemex: balance fiscal" ///
		"Balance_CFE_con C con CFE: balance financiero" "Balance_CFE_sin C sin CFE: balance fiscal" {
		gettoken nombre graf : graf
		gettoken e graf : graf
		gettoken tipo titulo : graf
		if "$export" != "" local titulo ""
		else local titulo "{bf:`=trim("`titulo'")'}"
		capture drop s1 s2 s3 bal
		g s1 = propios`e'R
		g s2 = s1 + otrosneto`e'R
		g s3 = s2 + `=cond("`nombre'" == "Balance_Pemex_sin", "derechos", "apoyo")'`e'R
		g bal = bal`tipo'`e'R
		format bal %7.0fc
		local apoyo ""
		local orden "1 2 3 4 5"
		local cifras "mlabel(bal) mlabposition(12) mlabcolor(black) mlabsize(small)"
		local balance "Balance"
		local notas `""`nota'""'
		local hasta = anio[_N]
		if "`tipo'" == "con" {
			local apoyo `"(rbar s2 s3 xi, barwidth(.36) color("255 189 0"))"'
			local orden "1 2 6 3 4 5"
		}
		if "`nombre'" == "Balance_Pemex_sin" {
			capture drop tope
			local hasta = `ultimoDer'
			egen tope = rowmax(s3 totalPR) if anio <= `hasta'
			quietly summarize tope, meanonly
			quietly replace tope = r(max)*1.08
			local apoyo `"(rbar s2 s3 xi, barwidth(.36) color("255 128 0")) (scatter tope anio, msymbol(none) `=subinstr("`cifras'", "(12)", "(0)", 1)')"'
			local orden "1 2 6 3 4 5"
			local cifras ""
			local balance "Balance (cifras arriba)"
			local notas `""`formula'" "`notaObs'""'
		}
		twoway (bar s1 xi, barwidth(.36) color("0 78 198")) ///
			(rbar s1 s2 xi, barwidth(.36) color("57 198 184")) ///
			(bar prog`e'R xg, barwidth(.36) color("150 6 92")) ///
			(rbar prog`e'R total`e'R xg, barwidth(.36) color("254 118 109")) ///
			(connected bal anio, lcolor(black) lpattern(solid) mcolor(black) msize(medium) `cifras') ///
			`apoyo' if anio <= `hasta', xlabel(`desde'(1)`hasta') `ejes' note(`notas') title("`titulo'") caption("`fuente'") name(`nombre', replace) ///
			legend(on position(6) rows(1) size(small) order(`orden') label(1 "Ingresos propios") label(2 "Otros ingresos") label(3 "Gasto programable") ///
				label(4 "Costo de la deuda") label(5 "`balance'") ///
				label(6 "`=cond("`e'" == "C", "Subsidios", cond("`tipo'" == "con", "Apoyos patrimoniales", "Derechos"))'"))
		if "$export" != "" graph export "$export/`nombre'.png", replace name(`nombre')
	}

	format fmpR %7.0fc
	twoway (bar fmpR anio if !presupuesto, barwidth(.75) color("0 78 198")) ///
		(bar fmpR anio if presupuesto, barwidth(.75) color("153 184 232")) ///
		(scatter fmpR anio, msymbol(none) mlabel(fmpR) mlabposition(12) mlabcolor(black) mlabsize(medium)), ///
		xlabel(`desde'(1)`=anio[_N]') `ejes' note("`nota'") title("`=cond("$export" == "", "{bf:Ingresos del Fondo Mexicano del Petróleo}", "")'") caption("`fuente'") ///
		legend(on position(6) rows(1) size(small) order(1 2) label(1 "Observado") label(2 "Presupuesto")) name(evolucion_FMP, replace)
	if "$export" != "" graph export "$export/evolucion_FMP.png", replace name(evolucion_FMP)
	restore
}
