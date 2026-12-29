*******************************************
****                                   ****
****    LIBRO: RENUNCIAS RECAUDATORIAS ****
****                                   ****
*******************************************
** §1 Propósito: la gráfica Renuncias y los escalares del cuadro de renuncias recaudatorias del capítulo de Ingresos del libro. SIM.do no
**   lo llama. Sustituye a la parte de renuncias de legacy/Cap_Ingresos_30.do, que traía las cifras escritas a mano; los nombres de los
**   escalares son los de ese archivo, para no tocar el LaTeX.
** §2 Entradas: 01_modulos/libro/renuncias_recaudatorias_SHCP.csv (SHCP, un renglón por año, impuesto y tratamiento, con su documento).
** §3 Procedimiento: toma el año de anioPE; cada celda es la suma de sus renglones. Un tratamiento sin renglón ese año vale 0 (Hacienda no lo
**   reporta); un renglón sin monto en pesos (Hacienda solo publicó el % del PIB) deja el escalar en pesos vacío, no en 0.
** §6 Salidas, solo con $export: statalatex_renuncias.tex (macros \…ing) y Renuncias.png. Montos en millones de pesos corrientes.
** Uso: run 01_modulos/libro/Renuncias.do [<anioPE>]   (default: el escalar anioPE)
if "`1'" != "" local aniope = `1'
else local aniope = scalar(anioPE)

import delimited using "${SIMROOT}/01_modulos/libro/renuncias_recaudatorias_SHCP.csv", clear varnames(1) encoding("utf-8") case(preserve)
isid anio impuesto tratamiento
quietly count if anio == `aniope'
if r(N) == 0 {
	di as err "Renuncias.do: renuncias_recaudatorias_SHCP.csv no tiene renglones de `aniope'"
	exit 2000
}
quietly levelsof tipo if anio == `aniope', local(tipo) clean
quietly levelsof documento if anio == `aniope', local(documento) clean
noisily _log modulo "Libro  ·  renuncias recaudatorias `aniope' (`tipo', documento de `documento')" ref("SHCP")


*******************************
** 1 Celdas y total por impuesto
*******************************
* escalar | tratamiento, dentro de total | impuesto. El formato con dos decimales es el del cuadro del libro: por eso es custom *
local grupos `""totalRenunISRE|ISR empresas" "totalRenunISRPF|ISR personas físicas" "totalRenunIVA|IVA" "totalRenunIMPE|Impuestos especiales" "totalRenunESTI|Estímulos fiscales""'
local totalRenunISRE `""ISRERenunDedu|Deducciones" "ISRERenunExenc|Exenciones" "ISRERenunRegimEsp|Regímenes especiales o sectoriales" "ISRERenunDiferimentos|Diferimientos" "ISRERenunFacilAd|Facilidades administrativas" "ISRERenunSubEmpl|Subsidio para el empleo""'
local totalRenunISRPF `""ISRPFRenunDedu|Deducciones" "ISRPFRenunExenc|Exenciones" "ISRPFRenunRegimEsp|Regímenes especiales o sectoriales" "ISRPFRenunDiferimentos|Diferimientos""'
local totalRenunIVA `""IVARenunExenc|Exenciones" "IVARenunTasaRed|Tasas reducidas""'
local totalRenunIMPE `""IMPERenunExenc|Exenciones" "IMPERenunTasaRed|Tasas reducidas""'
local totalRenunESTI `""ESTIRenunEstiFisc|Estímulos fiscales""'

capture program drop _renuncia
program define _renuncia
	args nombre mdp pib
	escalar custom(%20.0fc) `nombre' = `mdp'
	escalar pctpib `nombre'PIB = `pib'
	escalar custom(%20.2fc) `nombre'STR = `mdp'
	escalar pctpib `nombre'PIBSTR = `pib'
end

noisily _log cuadro clear
noisily _log cuadro col, titulo("Concepto") flex
noisily _log cuadro col, titulo("Millones") fmt(%12.0fc)
noisily _log cuadro col, titulo("% PIB") fmt(%8.4f)
local mdpGlobal = 0
local pibGlobal = 0
foreach g of local grupos {
	gettoken total impuesto : g, parse("|")
	local impuesto = substr("`impuesto'", 2, .)
	local mdpTotal = 0
	local pibTotal = 0
	foreach c of local `total' {
		gettoken nombre tratamiento : c, parse("|")
		local tratamiento = substr("`tratamiento'", 2, .)
		quietly count if anio == `aniope' & impuesto == "`impuesto'" & tratamiento == "`tratamiento'"
		local renglones = r(N)
		foreach v in mdp pct_pib {
			quietly summarize `v' if anio == `aniope' & impuesto == "`impuesto'" & tratamiento == "`tratamiento'", meanonly
			local `v' = cond(r(N) < `renglones', ., r(sum))
		}
		_renuncia `nombre' `mdp' `pct_pib'
		local mdpTotal = `mdpTotal' + `mdp'
		local pibTotal = `pibTotal' + `pct_pib'
		noisily _log cuadro fila "`impuesto': `=lower("`tratamiento'")'`=cond(`renglones' == 0, ", sin renglón", "")'" "`mdp'" "`pct_pib'"
	}
	if "`total'" != "totalRenunESTI" _renuncia `total' `mdpTotal' `pibTotal'
	if "`total'" == "totalRenunISRPF" _renuncia totalRenunISRTOT scalar(totalRenunISRE)+scalar(totalRenunISRPF) scalar(totalRenunISREPIB)+scalar(totalRenunISRPFPIB)
	local mdpGlobal = `mdpGlobal' + `mdpTotal'
	local pibGlobal = `pibGlobal' + `pibTotal'
}
escalar custom(%20.0fc) totalRenunciasGlobal = `mdpGlobal'
escalar pctpib totalRenunciasGlobalPIB = `pibGlobal'
escalar custom(%20.2fc) STRtotalRenunciasGlobal = `mdpGlobal'
escalar pctpib STRtotalRenunciasGlobalPIB = `pibGlobal'
noisily _log cuadro fila "Total" "`mdpGlobal'" "`pibGlobal'", sep negrita
quietly summarize pct_pib if anio == `aniope', meanonly
local pibArchivo = r(sum)
noisily _log cuadro gate, texto("Σ celdas = Σ renglones del archivo, % PIB") a(`pibGlobal') b(`pibArchivo') unidad(factor)
noisily _log cuadro print, titulo("Renuncias recaudatorias `aniope'") unidad("pesos corrientes, millones; % del PIB") ref("SHCP")
if "$LOG_GATES_OK" == "0" {
	di as err "Renuncias.do: hay renglones de `aniope' que el cuadro no recoge"
	exit 459
}
if "$export" != "" noisily scalarlatex, log(renuncias) alt(ing)


*****************
** 2 Gráfica
*****************
if "$nographs" == "" {
	quietly levelsof anio if tipo == "proyección", local(proyecciones)
	local k = 0
	g byte orden = .
	foreach g of local grupos {
		gettoken total impuesto : g, parse("|")
		local ++k
		quietly replace orden = `k' if impuesto == substr("`impuesto'", 2, .)
		local leyenda `"`leyenda' label(`k' "`=substr("`impuesto'", 2, .)'")"'
	}
	assert orden != .
	collapse (sum) pct_pib, by(anio orden)
	quietly reshape wide pct_pib, i(anio) j(orden)
	foreach a of numlist `=anio[1]'/`=anio[_N]' {
		label define anioRenun `a' "`a'`=cond(strpos(" `proyecciones' ", " `a' "), "*", "")'", modify
	}
	label values anio anioRenun

	if "$export" == "" {
		local graphtitle "{bf:Renuncias recaudatorias}"
		local graphfuente "{bf:Fuente}: Elaborado por el CIEP, con información de la SHCP."
	}
	graph hbar (asis) pct_pib*, over(anio) stack ///
		blabel(bar, position(center) format(%5.2f) size(small) color(white)) ///
		ytitle("% PIB") ylabel(, format(%5.1f)) ///
		legend(on position(6) rows(1) size(small) `leyenda') ///
		title("`graphtitle'") caption("`graphfuente'") ///
		note("* Proyección de la SHCP.") ///
		name(Renuncias, replace)
	if "$export" != "" graph export "$export/Renuncias.png", replace name(Renuncias)
}
