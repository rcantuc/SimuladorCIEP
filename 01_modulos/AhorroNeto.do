******************************************
****                                  ****
****    AHORRO NETO DE LOS HOGARES    ****
****                                  ****
******************************************
** §1 Propósito (procedencia: sesión libro27-cinco-cambios, entregable 4a): publica el ahorro neto de los hogares de la cuenta NTA (S_hh, anclado a
**   B.8n de S.14, ≈ 5.6 % del PIB) por decil, sexo y edad, en lugar del «Ahorro» de Households.do (ingbrutotot − gastoanualTOT), que no suma
**   pensiones ni resta impuestos. Households.do conserva la variable Ahorro (la lee visualizations/Sankey.do) pero ya no la publica.
** §2 Entradas: users/<id>/NTA/nta-persona.dta (NTA.do §6: S_hh, decil, sexo, edad, factor) y master/<anioenigh>/households.dta (escol,
**   rural, ingconpension: el ingreso del «% del ingreso», Households.do §12).
** §3 Procedimiento: AhorroNeto = S_hh; PerfilDeVida AhorroNeto (deciles de households.dta, reparto puntual por sexo y grupos de deciles).
** §6 Salidas: escalares AhorroNeto* (con textbook: statalatex_nta.tex, macros \AhorroNeto…nta) y la gráfica Usos (gasto anual y ahorro neto
**   por decil: $export/Usos.png o users/<id>/graphs/Usos.png).
** Uso: run 01_modulos/AhorroNeto.do [<anioenigh>]   (default: el escalar anioenigh, si no 2024). SIM.do §3.2c lo llama tras NTA.do.
if "`1'" != "" local anio = `1'
else {
	capture confirm scalar anioenigh
	if _rc == 0 local anio = scalar(anioenigh)
	else local anio = 2024
}
noisily _log modulo "AhorroNeto  ·  ahorro neto de los hogares (B.8n S.14, cuenta NTA), `anio'" ref("libro27, entregable 4a")

** 1 Gasto anual por decil (la mitad izquierda de Usos), si no quedó en memoria de Households.do **
if "$nographs" == "" {
	capture graph describe gastoanual_dec
	if _rc != 0 {
		use "${SIMROOT}/master/`anio'/households.dta", clear
		noisily PerfilDeVida gastoanualTOT [fw=factor], aniope(`anio') aniovp(`anio') title("Gasto total (anual)") reboot boot($bootstrap)
	}
}

** 2 Ahorro neto por persona (NTA) con los deciles y el ingreso de households.dta **
use "${SIMROOT}/users/$id/NTA/nta-persona.dta", clear
capture drop AhorroNeto
g double AhorroNeto = S_hh
label var AhorroNeto "Ahorro neto de los hogares"
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anio'/households.dta", ///
	keepus(escol rural ingconpension) keep(master match) nogen nolabel
* Reserva del ahorro por decil, sexo y edad.
*   Qué hace: mide qué parte del ahorro de los hogares viene del registro más alto de la encuesta (ahorro × factor) y lo dice junto al cuadro.
*   Por qué: el total está anclado a cuentas nacionales; su reparto depende de muy pocos registros. Con altimir_elasticidad = 1.75 depende más.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; la pidió Ricardo Cantú.
*   Dónde se usa: solo el aviso. Es la misma medida que MetHAhorroPctRegistro de NTA.do §5.1. *
tempvar ahorropond
quietly g double `ahorropond' = AhorroNeto*factor
summarize `ahorropond', meanonly
local pctuno = strtrim(string(r(max)/r(sum)*100, "%5.1f"))
drop `ahorropond'
noisily PerfilDeVida AhorroNeto [fw=factor], aniope(`anio') aniovp(`anio') title("Ahorro neto") reboot boot($bootstrap)
noisily _log aviso, tipo(Nota) texto("El ahorro por decil, sexo y edad depende de muy pocos registros de la encuesta.")
noisily _log aviso, tipo(Nota) texto("Uno solo explica `pctuno' % del ahorro de los hogares. El total no depende de él.") ref("NTA.do §5.1")

** 3 Salidas **
if "$textbook" == "textbook" {
	noisily scalarlatex, log(nta) alt(nta)
}
if "$nographs" == "" {
	graph combine gastoanual_dec AhorroNeto_dec, name(Usos, replace) ycommon xcommon
	if "$export" != "" graph export `"$export/Usos.png"', replace name(Usos)
	else graph export `"${SIMROOT}/users/$id/graphs/Usos.png"', replace name(Usos)
}
