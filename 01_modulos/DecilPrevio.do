******************************************
****                                  ****
****   DECIL PREVIO (INGRESO + PENSIÓN) ****
****                                  ****
******************************************
** §1 Propósito (procedencia: sesión libro27-cinco-cambios, entregable 1; decisión de Ricardo 2026-12-24): Expenditure.do corre ANTES que
**   Households.do y lee el decil de master/<anioenigh>/households.dta. Este módulo pone en esa base el decil con el criterio vigente: el ingreso
**   bruto más las pensiones contributivas y la Pensión del Bienestar ajustadas a cuentas nacionales (ingconpension; PensionNTA.ado, la regla de
**   NTA.do §4.7), con el mismo xtile de Households.do §12. Households.do lo recalcula con el ingreso de la corrida y avisa cuántas personas cambian.
** §2 Entradas: master/<anioenigh>/households.dta de la corrida anterior (si no existe, no hace nada: Expenditure.do corre sin decil, como hoy);
**   PEF y SCN del año ENIGH y raw/ENIGH/<anioenigh>/ingresos.dta (vía PensionNTA.ado).
** §6 Salidas: master/<anioenigh>/households.dta con ingconpension, ing_decil_hog, ing_decil_pc, decil, quintil y percentil recalculados.
**   Los datos en memoria, los escalares y los globals de la sesión no cambian (preserve; PensionNTA restaura lo suyo).
** Uso: run 01_modulos/DecilPrevio.do [<anioenigh>]   (default: el escalar anioenigh, si no 2024). SIM.do §3.1 lo llama antes de Expenditure.do.
if "`1'" != "" local anio = `1'
else {
	capture confirm scalar anioenigh
	if _rc == 0 local anio = scalar(anioenigh)
	else local anio = 2024
}
capture confirm file "${SIMROOT}/master/`anio'/households.dta"
if _rc != 0 {
	noisily _log aviso, tipo(Nota) texto("DecilPrevio: no hay master/`anio'/households.dta; Expenditure.do corre sin decil y Households.do lo crea") ref("libro27, entregable 1")
	exit
}
preserve
quietly {
	use "${SIMROOT}/master/`anio'/households.dta", clear
	capture drop ingconpension
	tempvar decil0
	capture confirm variable decil
	if _rc == 0 g `decil0' = decil
	else g `decil0' = .
	PensionNTA, anio(`anio')
	egen double ingconpension = rsum(ingbrutotot TpubPens TpubPAM)
	label var ingconpension "Ingreso bruto más pensiones"
	drop TpubPens TpubPAM TpubProg
	foreach v in decil quintil percentil ing_decil_hog ing_decil_pc {
		capture drop `v'
	}
	tempvar tot_integ
	egen `tot_integ' = count(edad), by(folioviv foliohog)
	egen double ing_decil_hog = sum(ingconpension), by(folioviv foliohog)
	g double ing_decil_pc = ing_decil_hog/`tot_integ'
	xtile decil = ing_decil_pc [pw=factor/`tot_integ'], n(10)
	xtile quintil = ing_decil_pc [pw=factor/`tot_integ'], n(5)
	xtile percentil = ing_decil_pc [pw=factor/`tot_integ'], n(100)
	label define decil 1 "I" 2 "II" 3 "III" 4 "IV" 5 "V" 6 "VI" 7 "VII" 8 "VIII" 9 "IX" 10 "X", modify
	label values decil decil
	label define quintil 1 "I" 2 "II" 3 "III" 4 "IV" 5 "V", modify
	label values quintil quintil
	count if decil != `decil0'
	local ncambio = r(N)
	drop `tot_integ' `decil0'
	save "${SIMROOT}/master/`anio'/households.dta", replace
}
restore
noisily _log linea "DecilPrevio: decil por ingreso + pensiones (PensionNTA); `=strtrim(string(`ncambio', "%12.0fc"))' personas cambian de decil"
