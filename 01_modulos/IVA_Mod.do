****************************
***                      ***
***    4.2 MODULO IVA    ***
***                      ***
****************************
** §1 Propósito (procedencia: SIM.do §4.5 «Submódulo IVA (web)» y el bloque `if "`cambioiva'" == "1"` (NUEVA ESTIMACIÓN IVA); runbook §9.6 «Regla de tres
**   del IVA (IVA_Mod.do)»): submódulo IVA (web): cuando el formulario del sitio cambia la matriz IVAT (tasa general, tratamiento por rubro:
**   tasa cero / exento / gravado, y evasión e informalidad), recalcula el IVA por persona sobre master/<anioenigh>/categ_iva.dta y escribe
**   users/<id>/iva_mod.dta, que SIM.do §7 funde en el ciclo de vida. El IVA simulado (el que da la ley sobre el consumo de la ENIGH, llevado al año
**   del Paquete, × (1 − informalidad)) se multiplica por el cociente de la regla de tres: sin cambios, da la cifra de la Ley de Ingresos. Con el
**   argumento calibrar (SIM.do §4.5b, en cada corrida nacional completa) no estima nada para el sitio: calcula ese cociente.
** §4 Decisiones (procedencia: SIM.do §4.5 matriz IVAT; runbook §9.6):
**   | Parámetro | Default | Alternativas | FLAG | Memo | Qué cambia si se mueve |
**   | IVAT[1] tasa general | 16 | la que fije el formulario | — | SIM.do §4.5 | base × tasa |
**   | IVAT[2..12] tratamiento por rubro (1 tasa cero, 2 exento, 3 gravado) | alimentos 1, alquiler 2, canasta básica 1, educación 2, consumo fuera del hogar 3, mascotas 3, medicinas 1, toallas sanitarias 1, otros 3, transporte local 2, transporte foráneo 3 | 1 / 2 / 3 por rubro | — | SIM.do §4.5 | qué rubros gravan |
**   | IVAT[13] evasión e informalidad (%) | la que mide Expenditure.do §5.3, a un decimal | input [0–100] | desde el 30-dic-2026 SIM.do §4.2 la lee de cada corrida completa; antes se copiaba a mano | runbook §9.6; Expenditure.do §5 «Informalidad %» | IVA potencial × (1 − informalidad) |
**   IVA por nombre (29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, «Cambia los errores de ley»): cada categoría busca su renglón de IVAT por
**   nombre, con IVACategorias.ado, la misma rutina de Expenditure.do §5.2. El orden de IVAT no cambia: es el contrato del formulario y de output.txt.
**   Antes el renglón 11, transporte local, se aplicaba al transporte foráneo, y el 12 al local.
**   IVA de los exentos (misma orden): en un bien exento queda en el precio el IVA de los insumos, (1 − prop) × gasto × t / (1 + t); se usaba prop,
**   el valor agregado del último eslabón entre su producción (Expenditure.do §2.7 y §2.8).
**   Juegos con apuestas y sorteos (31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026): exentos (LIVA, artículo 9, fracción V). No tienen renglón en
**   IVAT ni en el formulario; IVACategorias.ado fija el tratamiento y aquí nadie lo cambia. Antes iban en «Otros» y pagaban la tasa general.
**   Regla de tres (1-ene-2027; decisión de Ricardo Cantú del 28-dic-2026: que el sitio, sin cambios, dé la cifra de Hacienda).
**     Qué hace: cociente = cifra de la Ley de Ingresos / resultado del módulo con los parámetros por omisión; resultado = módulo con los parámetros de
**       la persona usuaria × cociente. Con cambios, la recaudación se mueve en la misma proporción que el módulo.
**     Qué significan los valores: la cifra es la de SIM.do §4.1 (IVAPIB), en % del PIB; el cociente dice cuántas veces cabe el módulo en ella.
**     Por qué: la informalidad se mide con lo recaudado el año de la encuesta, y la Ley de Ingresos espera más en el del Paquete. Hasta el
**       31-dic-2026 esa diferencia se declaraba como residuo: mover cualquier casilla del IVA bajaba la recaudación antes de medir el cambio.
**     Dónde se usa: lo escribe este archivo con calibrar en master/iva-cociente.do; lo lee este archivo sin argumento (Web.Stata.do §3.1.7 y la
**       palanca cambioiva de SIM.do §4.6). Si el archivo falta o es de otro Paquete, el módulo se detiene. No hay cociente de respaldo.
**   Personas y pesos del año del Paquete (1-ene-2027; corrección de código, con el criterio de Ricardo Cantú del 28-dic-2026 para el ISR).
**     Qué hace: cuenta a cada persona con el factor de master/perfiles<año>.dta, la población del Paquete, y lleva su gasto con precios (deflactor
**       del PIB) y productividad (lambda), los dos de PIBDeflactor.
**     Por qué: el PIB del denominador ya es el del Paquete. El módulo usaba la población de la encuesta y calculaba lambda sin aplicarla. Además, el
**       ciclo de vida suma IVA_Sim con la población del Paquete, así que sumaba más que lo que anunciaba el módulo.
**     Dónde se usa: IVA_Sim, abajo. La parte del IVA que paga cada persona no cambia: los precios y la productividad son iguales para todas.
** §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md fila 8):
**   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
**   | Legislación fiscal parametrizable | Tarifas, umbrales, tasas y exenciones en forma de parámetros (tabla por año), no texto | LISR tarifas y subsidio al empleo; LIVA tasas y exenciones por bien; cuotas IMSS/ISSSTE/INFONAVIT por rango salarial |
args modo
if !inlist("`modo'", "", "calibrar") {
	di as err `"IVA_Mod: argumento "`modo'" no reconocido. Va sin argumento (estima) o con calibrar (escribe el cociente)."'
	exit 198
}
timer on 93
if "`modo'" == "calibrar" noisily _log modulo "IVA_Mod  ·  cociente de la regla de tres, Paquete `=anioPE'", ref("runbook §9.6")
else noisily di _newline(2) in g "   MODULO: " in y "IVA"



**********************************
** Cociente de la regla de tres **
**********************************
* civa es el cociente y riva, el resultado en % del PIB. Al calibrar, el cociente vale 1 y el resultado es el del módulo solo. Al estimar, se lee de
* master/iva-cociente.do antes de calcular nada, para detenerse pronto si falta. Mismo mecanismo que ISR_Mod.do. 1-ene-2027; decisión de Ricardo
* Cantú del 28-dic-2026.
local fcoc "${SIMROOT}/master/iva-cociente.do"
tempname civa riva
if "`modo'" == "calibrar" scalar `civa' = 1
else {
	capture confirm file "`fcoc'"
	if _rc != 0 {
		di as err "IVA_Mod: sin archivo de cociente."
		di as err `"  No existe `fcoc'."'
		di as err "  Lo escribe SIM.do §4.5b en la corrida completa que prepara la versión."
		di as err "  No hay cociente de respaldo: el módulo se detiene."
		exit 601
	}
	foreach k in IVACoc IVACocHacienda IVACocModulo IVACocAnio IVACocFecha {
		capture scalar drop `k'
	}
	run "`fcoc'"
	foreach k in IVACoc IVACocHacienda IVACocAnio {
		capture confirm scalar `k'
		if _rc != 0 scalar `k' = .
	}
	if scalar(IVACocAnio) != scalar(anioPE) {
		di as err "IVA_Mod: cociente de otro Paquete."
		di as err "  El archivo dice " scalar(IVACocAnio) " y esta corrida es del Paquete " scalar(anioPE) "."
		di as err `"  Archivo: `fcoc'."'
		di as err "  Lo escribe SIM.do §4.5b en la corrida completa que prepara la versión."
		di as err "  No hay cociente de respaldo: el módulo se detiene."
		exit 459
	}
	if !(scalar(IVACoc) > 0 & scalar(IVACoc) < .) | !(scalar(IVACocHacienda) > 0 & scalar(IVACocHacienda) < .) {
		di as err "IVA_Mod: archivo de cociente incompleto."
		di as err "  Falta IVACoc o IVACocHacienda, o no es un número mayor que cero."
		di as err `"  Archivo: `fcoc'."'
		di as err "  No hay cociente de respaldo: el módulo se detiene."
		exit 459
	}
	scalar `civa' = scalar(IVACoc)
}



*********************
** Microsimulacion **
*********************
* Precios y productividad de la ENIGH vigente (anioenigh) llevados al año del Paquete: hasta v8.7.2
* el año base estaba fijo en 2022 (ENIGH 2022), heredado del Paquete 2022 (v8.8.0). *
PIBDeflactor, nog nooutput
keep if anio == scalar(anioenigh) | anio == scalar(anioPE)
local lambda = lambda[1]
local deflator = deflator[1]
if !(`lambda' > 0 & `lambda' < .) | !(`deflator' > 0 & `deflator' < .) {
	di as err "IVA_Mod: sin deflactor o productividad de " scalar(anioenigh) " para llevar el gasto de la encuesta al año del Paquete."
	exit 459
}



* Households *
use "${SIMROOT}/master/`=anioenigh'/categ_iva.dta", clear
* factor: la población del año del Paquete, la misma con la que el ciclo de vida suma IVA_Sim (encabezado). Antes, la de la encuesta. Si alguien
* con consumo no está en los perfiles, los dos archivos son de corridas distintas y el módulo se detiene. 1-ene-2027. *
drop factor
merge m:1 folioviv foliohog numren using "${SIMROOT}/master/perfiles`=anioPE'.dta", keepusing(factor) keep(master match)
quietly count if _merge == 1 & gas_pc_ != 0 & gas_pc_ < .
if r(N) > 0 {
	di as err "IVA_Mod: " r(N) " registros de consumo sin su persona en master/perfiles" scalar(anioPE) ".dta: es de otra corrida."
	di as err "  Lo escribe PerfilesSim.do: corre SIM.do completo."
	exit 459
}
keep if _merge == 3
drop _merge


** 5.2. Cálculo del IVA **
** Cada categoría busca su renglón de IVAT por nombre, con la misma rutina que Expenditure.do §5.2 (IVACategorias.ado; orden de Ricardo
** Cantú, 28-dic-2026). Antes la lista iba en orden alfabético, con el transporte foráneo antes que el local, y el formulario los trae al
** revés: quien cambiaba el transporte local movía el foráneo. Sin ley(): el tratamiento de cada categoría es el que la persona escribió.
* El deflactor va sobre el gasto, que es lo que lee IVACategorias v1.1 (30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026); iba sobre el
* precio, que queda vacío donde la encuesta no trae cantidad. La productividad (lambda) se aplica desde el 1-ene-2027; antes se calculaba y no
* se usaba (encabezado). *
replace gas_pc_ = gas_pc_/`deflator'/`lambda'
noisily IVACategorias, generate(IVA) unidad("miles de millones de pesos de `=anioPE'") ref("IVA_Mod.do")
collapse (sum) IVA_Sim=IVA (max) factor, by(folioviv foliohog numren)

replace IVA_Sim = IVA_Sim*(1-IVAT[13,1]/100)*scalar(`civa')		// cociente de la regla de tres (1 al calibrar)

* RESULTS IVA *
tabstat IVA_Sim [fw=factor], stat(sum) f(%20.0fc) save
tempname IVA_Sim
matrix `IVA_Sim' = r(StatTotal)
scalar `riva' = `IVA_Sim'[1,1]/scalar(pibY)*100



********************************************************
** Calibrar: escribir el cociente de la regla de tres **
********************************************************
* Qué hace: con el cociente en 1, el resultado de arriba es el del módulo solo, con los parámetros por omisión que SIM.do §4.5 tiene en memoria.
*   Aquí se divide la cifra de la Ley de Ingresos entre él y se escribe master/iva-cociente.do. No guarda iva_mod.dta ni define IVA_Mod: la
*   corrida de SIM.do sigue igual que sin este bloque.
* Qué significan los valores del archivo: IVACocHacienda, la cifra de la Ley de Ingresos (IVAPIB de SIM.do §4.1, % del PIB); IVACocModulo, el
*   resultado del módulo, % del PIB; IVACoc, el cociente de los dos; IVACocAnio, el año del Paquete; IVACocFecha, el día en que se escribió.
*   Los números van en hexadecimal (%21x): el double exacto, sin redondeo.
* Por qué un archivo aparte del ISR: ISR_Mod.do vuelve a escribir el suyo completo, y así cada módulo exige solo lo que usa.
* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú del 28-dic-2026.
* Dónde se usa: lo lee este archivo, arriba, cuando corre sin argumento. publicar-vps.sh lo sube al servidor y lo exige antes de activar, y
*   prueba-web-batch.sh --regla-de-tres lo comprueba en cada ritual.
if "`modo'" == "calibrar" {
	capture confirm scalar IVAPIB
	if _rc != 0 {
		di as err "IVA_Mod calibrar: no existe el escalar IVAPIB (la cifra de la Ley de Ingresos, SIM.do §4.1)."
		exit 111
	}
	if !(scalar(`riva') > 0 & scalar(`riva') < .) | !(scalar(IVAPIB) > 0 & scalar(IVAPIB) < .) {
		di as err "IVA_Mod calibrar: no hay cociente."
		di as err "  Ley de Ingresos: " scalar(IVAPIB) "; resultado del módulo: " scalar(`riva') ". Los dos deben ser mayores que cero."
		exit 459
	}
	scalar `civa' = scalar(IVAPIB)/scalar(`riva')
	tempname fh
	file open `fh' using "`fcoc'", write text replace
	file write `fh' "* iva-cociente.do — cociente de la regla de tres del submódulo IVA del sitio. Producto de master/: no se edita a mano." _n
	file write `fh' "* Lo escribe IVA_Mod.do con el argumento calibrar (SIM.do §4.5b), una vez por corrida nacional completa, y lo lee IVA_Mod.do" _n
	file write `fh' "* cuando alguien cambia el IVA en el sitio: resultado = módulo con los parámetros de la persona × cociente." _n
	file write `fh' "* IVACoc = IVACocHacienda / IVACocModulo. Hacienda: cifra de SIM.do §4.1. Módulo: resultado de IVA_Mod.do con los parámetros" _n
	file write `fh' "* por omisión, sin cociente. Las dos, en % del PIB. Valores en hexadecimal (%21x): el double exacto; el decimal del comentario" _n
	file write `fh' "* es solo para leer. Si este archivo falta o su año no es el del Paquete, el módulo se detiene." _n
	file write `fh' "scalar IVACocAnio = " %4.0f (scalar(anioPE)) _n
	file write `fh' `"scalar IVACocFecha = "`c(current_date)'""' _n
	file write `fh' "scalar IVACocHacienda = " %21x (scalar(IVAPIB)) "   // " %12.6f (scalar(IVAPIB)) " % del PIB" _n
	file write `fh' "scalar IVACocModulo = " %21x (scalar(`riva')) "   // " %12.6f (scalar(`riva')) " % del PIB" _n
	file write `fh' "scalar IVACoc = " %21x (scalar(`civa')) "   // " %12.9f (scalar(`civa')) _n
	file close `fh'

	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("Hacienda") fmt(%10.3f)
	noisily _log cuadro col, titulo("Módulo") fmt(%10.3f)
	noisily _log cuadro col, titulo("Cociente") fmt(%10.6f)
	noisily _log cuadro fila "IVA" "scalar(IVAPIB)" "scalar(`riva')" "scalar(`civa')"
	noisily _log cuadro nota "Hacienda: cifra de SIM.do §4.1. Módulo: IVA_Mod.do con los parámetros por omisión, sin cociente. Cociente: Hacienda / Módulo."
	noisily _log cuadro print, titulo("Cociente de la regla de tres del submódulo IVA") unidad("% del PIB `=anioPE'") ref("runbook §9.6")
	noisily _log aviso, tipo(Salida) texto("master/iva-cociente.do: cociente del Paquete `=anioPE' para IVA_Mod.do en el sitio") ref("runbook §12")
	timer off 93
	noisily _log tiempo, timer(93) texto("IVA_Mod, cociente")
	exit
}



**********************************
** Estimar: resultado del sitio **
**********************************
scalar IVA_Mod = scalar(`riva')
* Línea IVAMOD: el resultado con cociente y el del módulo solo, en hexadecimal (%21x), para que prueba-web-batch.sh --regla-de-tres los lea sin
* redondeo. Menos de 80 columnas: el log no la parte. 1-ene-2027.
noisily di "IVAMOD|IVA|" %21x (scalar(`riva')) "|" %21x (scalar(`riva')/scalar(`civa'))
noisily di _newline in g "   RESULTADOS IVA: " _col(33) in y %10.3fc IVA_Mod
noisily di in g "   Ley de Ingresos: " _col(33) in y %10.3fc scalar(IVACocHacienda) in g "   cambio: " in y %6.3f IVA_Mod-scalar(IVACocHacienda) in g " pp"


/* RESULTS GASTO *
tabstat GastoTOT GastoTOTC GastoTOTE GastoTOTG GastoTOTEG [fw=factor], stat(sum) f(%20.0fc) save
tempname IVA2
matrix `IVA2' = r(StatTotal)

noisily di _newline in g " GASTO ANUAL: " _col(29) in y %10.3fc `IVA2'[1,1]/`pibY'*100
noisily di in g " GASTO 0%: " _col(29)  in y %10.3fc `IVA2'[1,2]/`pibY'*100
noisily di in g " GASTO EXENTO: " _col(29)  in y %10.3fc `IVA2'[1,3]/`pibY'*100
noisily di in g " GASTO EXENTO GRAVADO: " _col(29)  in y %10.3fc `IVA2'[1,5]/`pibY'*100
noisily di in g " GASTO GRAVADO: " _col(29)  in y %10.3fc `IVA2'[1,4]/`pibY'*100*/

keep folioviv foliohog numren IVA_Sim
save `"${SIMROOT}/users/$pais/$id/iva_mod.dta"', replace



************************/
**** Touchdown!!! :) ****
*************************
timer off 93
timer list 93
noisily di _newline(2) in g _dup(20) "." "  " in y round(`=r(t93)/r(nt93)',.1) in g " segs  " _dup(20) "."
