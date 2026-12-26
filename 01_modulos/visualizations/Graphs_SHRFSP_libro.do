****
**** Tres gráficas de la deuda pública para el libro: shrfspIntExt, rfsp y rfspBalOtros
****
* Las generaba SHRFSP.ado hasta v8.2 (commit 2d7c2f4, v8.3.0, las retiró); el libro las sigue usando (4_Balance/costofinanciero*.tex).
* Las gráficas son las de 2d7c2f4^:SHRFSP.ado. Aquí solo cambia de dónde salen sus insumos: los datos que SHRFSP.ado deja en memoria.
*
* Uso: después de SHRFSP, sin tocar los datos en memoria, y con $export definido (la carpeta de imágenes del libro):
*   noisily SHRFSP, anio(`=anioPE') ultanio(2002) $textbook
*   noisily run "${SIMROOT}/01_modulos/visualizations/Graphs_SHRFSP_libro.do" `=anioPE' 2002
* Sin $export no hace nada. SIM.do y el sitio no lo llaman. Con $textbook las gráficas salen sin título ni fuente, como las demás de SHRFSP.ado.
* Los datos en memoria quedan como estaban.
if "$export" == "" {
	noisily _log aviso, tipo(Nota) texto("Graphs_SHRFSP_libro: sin la global export no se generan las gráficas del libro")
	exit
}
local anio = cond("`1'" == "", scalar(anioPE), real("`1'"))
local ultanio = cond("`2'" == "", 2002, real("`2'"))
capture confirm variable anio shrfsp_pib rfsp_pib rfsp_real shrfspInterno_pib shrfspExterno_pib deflator currency
if _rc != 0 {
	noisily _log aviso, tipo(IMPORTANTE) texto("Graphs_SHRFSP_libro: corre SHRFSP justo antes; faltan sus variables en memoria") rojo
	exit 111
}
preserve
quietly {

** Insumos que SHRFSP.ado tenía como locales **
sort anio
levelsof currency if anio == `anio', local(currency) clean
local aniovp = scalar(aniovp)
summarize anio if shrfsp_pib != .
local lastexo = r(max)			// último año con parámetros exógenos (SIM.do §6)
local obsvp = .
forvalues k = 1/`=_N' {
	if anio[`k'] == `anio' local obsvp = `k'
}
tempfile memoria
save `memoria'
use anio using `"${SIMROOT}/master/SHRFSP.dta"', clear
local aniofin = anio[_N]		// último año con observación de la SHCP
use `memoria', clear
tempvar rfsp_bill
g `rfsp_bill' = rfsp_real/1000000000000
format `rfsp_bill' %5.1fc
local anioCentral = (`ultanio' + 1 + `lastexo') / 2
local anioIniCentral = floor(`anioCentral' - 2)
local anioFinCentral = floor(`anioCentral' + 2)
local graphfuente = cond("$textbook" == "", "{bf:Fuente}: Elaborado por el CIEP, con informaci{c o'}n de la SHCP/EOFP, INEGI/BIE y $paqueteEconomico.", "")

local graphtitle = cond("$textbook" == "", "{bf:Deuda pública}", "")
** Gráfica de deuda interna y externa **
tempvar porcentajeExterno
g `porcentajeExterno' = shrfspExterno/(shrfspInterno+shrfspExterno)*100
format `porcentajeExterno' %5.1fc

tabstat shrfspInterno_pib shrfspExterno_pib `porcentajeExterno', stat(min max) by(anio) save
tempname rango
matrix `rango' = r(StatTotal)

** Calcular el mínimo de porcentajeExterno en los 5 años centrales **
summarize `porcentajeExterno' if anio >= `anioIniCentral' & anio <= `anioFinCentral' & `porcentajeExterno' != .
local minval4 = r(min)
summarize anio if round(`porcentajeExterno',0.001) == round(`minval4',0.001) & anio >= `anioIniCentral' & anio <= `anioFinCentral'
local minanio4 = r(mean)

twoway (bar shrfspInterno_pib anio if anio > 2000 & anio <= `aniofin', barwidth(.75)) ///
	(bar shrfspInterno_pib anio if anio > `aniofin' & anio <= `lastexo', barwidth(.75) ///
		pstyle(p1) lcolor(none) fintensity(50)) ///
	(bar shrfspExterno_pib anio if anio <= `aniofin', barwidth(.75) yaxis(1) ///
		pstyle(p2) lwidth(none)) ///
	(bar shrfspExterno_pib anio if anio > `aniofin', barwidth(.75) yaxis(1) ///
		pstyle(p2) lwidth(none) fintensity(50)) ///
	(connected `porcentajeExterno' anio if anio > 2000 & anio <= `aniofin', ///
		yaxis(2) mlabel(`porcentajeExterno') mlabposition(12) mlabcolor(black) pstyle(p3) ///
		lpattern(dot) msize(small) mlabsize(small)) ///
	(connected `porcentajeExterno' anio if anio > `aniofin' & anio <= `lastexo', ///
		yaxis(2) mlabel(`porcentajeExterno') mlabposition(12) mlabcolor(black) pstyle(p3) ///
		lpattern(dot) msize(small) mlabsize(small) fintensity(40)) ///
	(scatter shrfspInterno_pib anio if anio > 2000 & anio <= `lastexo', ///
		mlabel(shrfspInterno_pib) mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
	(scatter shrfspExterno_pib anio if anio > 2000 & anio <= `lastexo', ///
		mlabel(shrfspExterno_pib) mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
	if shrfsp_pib != . & anio > `ultanio', ///
	title(`graphtitle') ///
	caption("`graphfuente'") ///
	ytitle("") ///
	ytitle("", axis(2)) ///
	ylabel(none) ///
	ylabel(none, axis(2)) ///
	yscale(range(0 `=`rango'[2,1]*1.75') axis(1) noline) ///
	yscale(range(-40 `=`rango'[2,3]*1.15') axis(2) noline) ///
	xtitle("") ///
	xlabel(`=`ultanio'+1'(1)`lastexo', noticks) ///	
	legend(on order(1 3) label(1 "SHRFSP Interna (% PIB)") label(3 "SHRFSP Externa (% PIB)")) ///
	text(0 `=`ultanio'+2' "{bf:Observado}", ///
		yaxis(1) size(medium) place(1) justification(right) bcolor(white) box) ///
	text(0 `=`anio'' "{bf:$paqueteEconomico}", ///
		yaxis(1) size(medium) place(1) justification(right) bcolor(white) box) ///
	text(`=`minval4'-1' `=`minanio4'' "{bf:% Externa del total}", ///
		yaxis(2) size(medium) place(6) justification(center) bcolor(white) box) ///
	name(shrfspIntExt, replace)

graph save shrfspIntExt `"${SIMROOT}/users/$id/graphs/shrfspIntExt.gph"', replace
graph export "$export/shrfspIntExt.png", replace name(shrfspIntExt)

local graphtitle = cond("$textbook" == "", "{bf:RFSP}", "")
** Gráfica de RFSP vs PIB **
tempvar pibY_bill_rfsp
g `pibY_bill_rfsp' = pibY/1000000000000/deflator
format `pibY_bill_rfsp' %7.1fc

tabstat `pibY_bill_rfsp' rfsp_pib `rfsp_bill', stat(min max) by(anio) save
tempname rango
matrix `rango' = r(StatTotal)

** Calcular el mínimo de rfsppib en los 5 años centrales **
summarize rfsp_pib if anio >= `anioIniCentral' & anio <= `anioFinCentral' & rfsp_pib != .
local minval6 = r(min)
summarize anio if round(rfsp_pib,0.001) == round(`minval6',0.001) & anio >= `anioIniCentral' & anio <= `anioFinCentral'
local minanio6 = r(mean)

twoway (bar `pibY_bill_rfsp' anio if anio > 2007 & anio <= `aniofin', barwidth(.75)) ///
	(bar `pibY_bill_rfsp' anio if anio > `aniofin' & anio <= `lastexo', barwidth(.75) ///
		pstyle(p1) lcolor(none) fintensity(50)) ///
	(bar `rfsp_bill' anio if anio <= `aniofin', barwidth(.35) yaxis(3) ///
		pstyle(p2) lwidth(none)) ///
	(bar `rfsp_bill' anio if anio > `aniofin', barwidth(.35) yaxis(3) ///
		pstyle(p2) lwidth(none) fintensity(50)) ///
	(connected rfsp_pib anio if anio > 2007 & anio <= `aniofin', ///
		yaxis(2) mlabel(rfsp_pib) mlabposition(12) mlabcolor(black) pstyle(p3) ///
		lpattern(dot) msize(small) mlabsize(small)) ///
	(connected rfsp_pib anio if anio > `aniofin' & anio <= `lastexo', ///
		yaxis(2) mlabel(rfsp_pib) mlabposition(12) mlabcolor(black) pstyle(p3) ///
		lpattern(dot) msize(small) mlabsize(small) fintensity(40)) ///
	(scatter `pibY_bill_rfsp' anio if anio > 2007 & anio <= `lastexo', ///
		mlabel(`pibY_bill_rfsp') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
	(scatter `rfsp_bill' anio if anio > 2007 & anio <= `lastexo', ///
		mlabel(`rfsp_bill') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small) yaxis(3)) ///
	if rfsp_pib != . & anio > `ultanio', ///
	title(`graphtitle') ///
	note("{bf:Nota}: No se publican cifras de los RFSP previos al 2008.") ///
	caption("`graphfuente'") ///
	ytitle("") ///
	ytitle("", axis(2)) ///
	ytitle("", axis(3)) ///
	ylabel(none) ///
	ylabel(none, axis(2)) ///
	ylabel(none, axis(3)) ///
	yscale(range(0 `=`rango'[2,1]*1.8') axis(1) noline) ///
	yscale(range(-10 `=`rango'[2,2]*1.15') axis(2) noline) ///
	yscale(range(0 `=`rango'[2,3]*2.5') axis(3) noline) ///
	xtitle("") ///
	yline(`=rfsp_pib[`=`obsvp'-1']', axis(2) lpattern(dash) lcolor(gray)) ///
	xlabel(2008(1)`lastexo', noticks) ///
	legend(on order(1 4) label(1 "PIB (billones `currency' `aniovp')") label(4 "RFSP (billones `currency' `aniovp')")) ///
	text(0 2009 "{bf:Observado}", ///
		yaxis(3) size(medium) place(1) justification(right) bcolor(white) box) ///
	text(0 `=`anio'' "{bf:$paqueteEconomico}", ///
		yaxis(3) size(medium) place(1) justification(right) bcolor(white) box) ///
	text(`=`minval6'-1' `=`minanio6'-1' "{bf:RFSP como % PIB}", ///
		yaxis(2) size(medium) place(6) justification(center) bcolor(white) box) ///
	name(rfsp, replace)

graph save rfsp `"${SIMROOT}/users/$id/graphs/rfsp.gph"', replace
graph export "$export/rfsp.png", replace name(rfsp)

local graphtitle = cond("$textbook" == "", "{bf:RFSP}", "")
** Gráfica de RFSP desagregado: Balance presupuestario vs Otros **
tempvar rfspBalance_pib rfspOtros_pib porcentajeBalance
g `rfspBalance_pib' = rfspBalance/pibY*100
g `rfspOtros_pib' = (rfspPIDIREGAS + rfspIPAB + rfspFONADIN + rfspDeudores + rfspBanca + rfspAdecuaciones)/pibY*100
g `porcentajeBalance' = rfspBalance/(rfspBalance + rfspPIDIREGAS + rfspIPAB + rfspFONADIN + rfspDeudores + rfspBanca + rfspAdecuaciones)*100
format `rfspBalance_pib' `rfspOtros_pib' %7.1fc
format `porcentajeBalance' %5.1fc

tabstat `rfspBalance_pib' `rfspOtros_pib' `porcentajeBalance', stat(min max) by(anio) save
tempname rango
matrix `rango' = r(StatTotal)

** Calcular el mínimo de porcentajeBalance en los 5 años centrales **
summarize `porcentajeBalance' if anio >= `anioIniCentral' & anio <= `anioFinCentral' & `porcentajeBalance' != .
local minval7 = r(min)
summarize anio if round(`porcentajeBalance',0.001) == round(`minval7',0.001) & anio >= `anioIniCentral' & anio <= `anioFinCentral'
local minanio7 = r(mean)
twoway (bar `rfspBalance_pib' anio if anio > 2007 & anio <= `aniofin', barwidth(.75)) ///
	(bar `rfspBalance_pib' anio if anio > `aniofin' & anio <= `lastexo', barwidth(.75) ///
		pstyle(p1) lcolor(none) fintensity(50)) ///
	(bar `rfspOtros_pib' anio if anio <= `aniofin', barwidth(.75) yaxis(1) ///
		pstyle(p2) lwidth(none)) ///
	(bar `rfspOtros_pib' anio if anio > `aniofin', barwidth(.75) yaxis(1) ///
		pstyle(p2) lwidth(none) fintensity(50)) ///
	(connected `porcentajeBalance' anio if anio > 2007 & anio <= `aniofin', ///
		yaxis(2) mlabel(`porcentajeBalance') mlabposition(12) mlabcolor(black) pstyle(p3) ///
		lpattern(dot) msize(small) mlabsize(small)) ///
	(connected `porcentajeBalance' anio if anio > `aniofin' & anio <= `lastexo', ///
		yaxis(2) mlabel(`porcentajeBalance') mlabposition(12) mlabcolor(black) pstyle(p3) ///
		lpattern(dot) msize(small) mlabsize(small) fintensity(40)) ///
	(scatter `rfspBalance_pib' anio if anio > 2007 & anio <= `lastexo', ///
		mlabel(`rfspBalance_pib') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
	(scatter `rfspOtros_pib' anio if anio > 2007 & anio <= `lastexo', ///
		mlabel(`rfspOtros_pib') mlabposition(12) mlabcolor(black) msize(zero) mlabsize(small)) ///
	if rfsp_pib != . & anio > `ultanio', ///
	title(`graphtitle') ///
	note("{bf:Nota}: No se publican cifras de los RFSP previos al 2008.") ///
	caption("`graphfuente'") ///
	ytitle("") ///
	ytitle("", axis(2)) ///
	ylabel(none) ///
	ylabel(none, axis(2)) ///
	yscale(range(0 `=`rango'[2,1]*1.75') axis(1) noline) ///
	yscale(range(-40 `=`rango'[2,3]*1.15') axis(2) noline) ///
	xtitle("") ///
	xlabel(2008(1)`lastexo', noticks) ///
	legend(on order(1 3) label(1 "Balance presupuestario (% PIB)") label(3 "Otros RFSP (% PIB)")) ///
	text(0 2009 "{bf:Observado}", ///
		yaxis(1) size(medium) place(1) justification(right) bcolor(white) box) ///
	text(0 `=`anio'' "{bf:$paqueteEconomico}", ///
		yaxis(1) size(medium) place(1) justification(right) bcolor(white) box) ///
	text(`=`minval7'-1' `=`minanio7'' "{bf:% Balance del total}", ///
		yaxis(2) size(medium) place(6) justification(center) bcolor(white) box) ///
	name(rfspBalOtros, replace)

graph save rfspBalOtros `"${SIMROOT}/users/$id/graphs/rfspBalOtros.gph"', replace
graph export "$export/rfspBalOtros.png", replace name(rfspBalOtros)

}
restore
noisily _log aviso, tipo(Salida) texto("gráficas del libro: shrfspIntExt, rfsp y rfspBalOtros en $export") ref("SHRFSP")
