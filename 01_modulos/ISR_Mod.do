*****************************
***                       ***
***    4.1 ISR PF + PM    ***
***                       ***
*****************************
**
** 9. Especifico de Mexico (plantilla de capitulo §9; alimenta cap0; texto de CUAD-1 §9, 2026-11-07; sin cambio de codigo):
**   | Elemento                        | Que requiere genericamente                                  | Por que Mexico lo resuelve asi                                          |
**   | Tarifa LISR anual y subsidio   | Tarifa progresiva del impuesto al ingreso de personas y el  | LISR art. 96/152 (matrices ISR y SE de ISR_Tarifa.do); UMA 2024 108.57; |
**   | al empleo                       | credito al salario del anio                                 | el subsidio al empleo cambio de mecanica el 1-may-2024 (DRR 2024 §III.1)|
**   | Cuotas por regimen (IMSS,       | Tablas de contribucion por ramo, tope salarial y quien paga | Informe IMSS 2021-2022 Anexo A.4 e IFA ISSSTE 2021 (CSS_IMSS,           |
**   | ISSSTE, Infonavit, cuota social)| (patron, trabajador, gobierno)                              | CSS_ISSSTE); la cuota social la paga el gobierno federal: no es D.61    |
**   |                                 |                                                             | de personas (CUAD-1 Tabla 1b)                                           |
**   | Formalidad para el corte        | Conteo oficial de contribuyentes o cotizantes del anio       | SAT ITG 4T 2024: 51,858,257 activos en sueldos y salarios; IMSS+ISSSTE  |
**   |                                 |                                                             | 25,500,447 cotizantes; ENOE 23.5 M asalariados con acceso a salud; el   |
**   |                                 |                                                             | corte actual cierra la LIF (ancla_formales = ninguna, CUAD-1 §4)        |
**   | Declaraciones anuales por rango | Base gravable e ISR causado por rango de ingreso del anio   | La SHCP publica la RECAUDACION por rango de ingreso declarado (ITAN     |
**   | (SHCP, ITAN)                    |                                                             | 4T, 2019-1+): Households.do §11.2 ancla la obligacion de PF por rango   |
**   |                                 |                                                             | (obligacion_isrpf_ancla = itan_rangos, 8.16b); el web sigue con factores|
**   | Factores de empalme             | Cociente LIF / micro por impuesto, leido de la corrida       | Regla de tres (29-dic-2026): cociente = cifra de Hacienda / modulo con  |
**   |                                 |                                                             | los parametros por omision; master/isr-cocientes.do (CUAD-1 FLAG 29)    |
**
** §1 Propósito (procedencia: SIM.do §4.2 «Submódulo ISR (web)» y el bloque `if "`cambioisrpf'" == "1"` (NUEVA ESTIMACIÓN ISR ASALARIADOS / P. FÍSICAS /
**   P. MORALES / CUOTAS IMSS); SIM.do §7 merge de users/<id>/isr_mod.dta; runbook §12 inventario «ISR_Mod, IVA_Mod, output → Web.Stata.do, web»):
**   submódulo ISR (web): cuando el formulario del sitio cambia la tarifa (cambioisrpf = 1), recalcula sobre la base armonizada la nueva estimación
**   de ISR asalariados, ISR personas físicas, ISR personas morales y cuotas IMSS con las matrices ISR y SE de ISR_Tarifa.do y DED, PM, CSS_IMSS y
**   CSS_ISSSTE de SIM.do §4.2–§4.4, multiplica cada una por su cociente de la regla de tres y escribe users/<id>/isr_mod.dta, que SIM.do §7 funde en
**   el ciclo de vida. Con el argumento calibrar (SIM.do §4.4b, en cada corrida nacional completa) no estima nada para el sitio: calcula esos cocientes.
** §2 Entradas (procedencia: secciones «INFORMACIÓN PIB» e «INFORMACIÓN HOUSEHOLDS» de este archivo; SIM.do §4.2–§4.4):
**   | Base | Fuente / institución | Vintage usado | Variables clave | Llave única | Sello |
**   | master/<anioenigh>/households.dta (base armonizada de Households.do) y escalares de PIBDeflactor | motor | corrida vigente | ing_bruto_tax, exenciones, deducciones, cuotas, formalidad | folioviv foliohog numren | según Households §2 |
**   | Matrices ISR, SE, DED, PM, CSS_IMSS, CSS_ISSSTE del formulario | ISR_Tarifa.do y SIM.do §4.2–§4.4 (LISR art. 96/152, Anexo 8 RMF; IMSS Informe 2021-2022 Anexo A.4; IFA ISSSTE 2021) | cableadas | tarifa, subsidio al empleo, deducciones, tasa PM, cuotas por ramo | — | amarillo (vintage 2021 para 2024, CUAD-1 §2) |
**   | master/isr-cocientes.do (cocientes de la regla de tres) | motor: SIM.do §4.4b, este archivo con el argumento calibrar | corrida completa vigente; año del Paquete y fecha dentro del archivo | ISRCoc<concepto>, ISRCocHacienda<concepto>, ISRCocModulo<concepto>, ISRCocAnio, ISRCocFecha | — | sin el archivo o con otro año, el módulo se detiene |
**
** Regla de tres (FLAG 29 de CUAD-1, cerrado).
**   Qué hace: para ISR de salarios, ISR de personas físicas, ISR de personas morales y cuotas del IMSS,
**       cociente  = cifra de Hacienda / resultado del módulo con los parámetros por omisión
**       resultado = módulo con los parámetros de la persona usuaria × cociente
**     Así, sin cambios, el sitio da la cifra de Hacienda; con cambios, da el cambio relativo que calcula el módulo sobre esa cifra.
**   Qué significan los valores: la cifra de Hacienda es la de SIM.do §4.1, en % del PIB; el resultado del módulo es lo que este
**     archivo calcula con la tarifa y la base de hogares antes de multiplicar; el cociente dice cuántas veces cabe uno en la otra.
**   Por qué se eligió: el módulo solo no reproduce la recaudación y el sitio debe arrancar de la cifra de Hacienda. Los cocientes
**     absorben esa distancia; no la explican. Antes había cuatro cocientes escritos a mano (3.793/3.255, 0.241/0.553,
**     4.176/2.781 y 1.675/1.525), de algún año anterior: caducaron y el sitio dejó de dar la cifra de Hacienda sin cambios.
**   Cuándo cambió y quién lo aprobó: 29-dic-2026; método aprobado por Ricardo Cantú el 28-dic-2026.
**   Dónde se usa: los escribe este archivo con el argumento calibrar (SIM.do §4.4b), una vez por corrida completa, en
**     master/isr-cocientes.do; los lee este archivo sin argumento (Web.Stata.do §3.1.6 y la palanca cambioisrpf de SIM.do §4.4).
**     Si el archivo falta o es de otro Paquete, el módulo se detiene. No hay cociente de respaldo.
args modo
if !inlist("`modo'", "", "calibrar") {
	di as err `"ISR_Mod: argumento "`modo'" no reconocido. Va sin argumento (estima) o con calibrar (escribe los cocientes)."'
	exit 198
}
timer on 94
if "`modo'" == "calibrar" noisily _log modulo "ISR_Mod  ·  cocientes de la regla de tres, Paquete `=anioPE'", ref("CUAD-1 §8")
else noisily di _newline(2) in g "  MODULO: " in y "ISR " aniovp



***********************************
** Cocientes de la regla de tres **
***********************************
* Dos escalares temporales por concepto: el cociente (locales cISRAS, cISRPF, cISRPM y cCUOTAS) y el resultado en % del PIB (rISRAS,
* rISRPF, rISRPM y rCUOTAS). Al calibrar, el cociente vale 1 y el resultado es el del módulo solo. Al estimar, el cociente se lee
* de master/isr-cocientes.do antes de calcular nada, para detenerse pronto si falta.
local fcoc "${SIMROOT}/master/isr-cocientes.do"
local conceptos "ISRAS ISRPF ISRPM CUOTAS"
tempname cISRAS cISRPF cISRPM cCUOTAS rISRAS rISRPF rISRPM rCUOTAS
if "`modo'" == "calibrar" {
	foreach k of local conceptos {
		scalar `c`k'' = 1
	}
}
else {
	capture confirm file "`fcoc'"
	if _rc != 0 {
		di as err "ISR_Mod: sin archivo de cocientes."
		di as err `"  No existe `fcoc'."'
		di as err "  Lo escribe SIM.do §4.4b en la corrida completa que prepara la versión."
		di as err "  No hay cociente de respaldo: el módulo se detiene."
		exit 601
	}
	foreach k in ISRCocAnio ISRCocFecha {
		capture scalar drop `k'
	}
	foreach k of local conceptos {
		foreach s in ISRCoc ISRCocHacienda ISRCocModulo {
			capture scalar drop `s'`k'
		}
	}
	run "`fcoc'"
	capture confirm scalar ISRCocAnio
	if _rc != 0 scalar ISRCocAnio = .
	if scalar(ISRCocAnio) != scalar(anioPE) {
		di as err "ISR_Mod: cocientes de otro Paquete."
		di as err "  El archivo dice " scalar(ISRCocAnio) " y esta corrida es del Paquete " scalar(anioPE) "."
		di as err `"  Archivo: `fcoc'."'
		di as err "  Lo escribe SIM.do §4.4b en la corrida completa que prepara la versión."
		di as err "  No hay cociente de respaldo: el módulo se detiene."
		exit 459
	}
	foreach k of local conceptos {
		capture confirm scalar ISRCoc`k'
		if _rc != 0 scalar ISRCoc`k' = .
		if !(scalar(ISRCoc`k') > 0 & scalar(ISRCoc`k') < .) {
			di as err "ISR_Mod: archivo de cocientes incompleto."
			di as err "  Falta ISRCoc`k' o no es un número mayor que cero."
			di as err `"  Archivo: `fcoc'."'
			di as err "  No hay cociente de respaldo: el módulo se detiene."
			exit 459
		}
		scalar `c`k'' = scalar(ISRCoc`k')
	}
}



***************************
** Verificar limites ISR **
***************************
* Copia de las matrices ISR y SE como llegaron. Qué hace: el bloque de abajo vuelve a calcular en ellas los límites inferiores y
* las cuotas fijas; al calibrar se devuelven intactas al terminar, porque output.do imprime después las cuotas fijas de SIM.do
* (llave ISRCUFI) y la calibración no debe mover ninguna cifra de la corrida. Al estimar para el sitio no se devuelven, como
* siempre: el formulario muestra las cuotas fijas que corresponden a las tasas que la persona escribió. Desde el 29-dic-2026.
tempname ISRllego SEllego
matrix `ISRllego' = ISR
matrix `SEllego' = SE
forvalues k=2(1)`=rowsof(ISR)' {
	matrix ISR[`k',1] = ISR[`=`k'-1',2]+.01
	if ISR[`k',1] >= ISR[`k',2] {
		matrix ISR[`k',2] = ISR[`k',1]+.01
	}
	matrix ISR[`k',3] = (ISR[`=`k'-1',2] - ISR[`=`k'-1',1])*ISR[`=`k'-1',4]/100 + ISR[`=`k'-1',3]
}
forvalues k=2(1)`=rowsof(SE)' {
	matrix SE[`k',1] = SE[`=`k'-1',2]+.01
	if SE[`k',1] >= SE[`k',2] {
		matrix SE[`k',2] = SE[`k',1]+.01
	}
}
* smdf: la UMA diaria, en pesos.
*   Qué hace: mide en UMA el salario base de cotización (sbc) para el tope de la cuota social del IMSS, y fija el tope de las
*     deducciones personales en UMA anuales (smdf × 360, la convención de Households.do).
*   Qué significa el valor: 108.57 es la UMA diaria de 2024, la misma que Households.do §0 usa con la ENIGH 2024.
*   Por qué se eligió: sbc y deduc_isr llegan en pesos del año de la encuesta. Households.do los calcula con la ENIGH 2024 y
*     PerfilesSim.do los guarda en master/perfiles<año>.dta sin actualizarlos; solo ing_bruto_tax, ing_subor e ing_bruto_tpm se
*     llevan al año del Paquete (PerfilesSim.do §5.6). La UMA tiene que ser del mismo año que lo que mide. Cuando esas variables
*     se actualicen al año del Paquete, la UMA debe ser la de ese año: decisión pendiente de Ricardo Cantú.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026. Antes valía 248.93, que es el salario mínimo de 2024 y no la UMA, y el tope de
*     deducciones se comparaba contra 5 UMA de un día. Método aprobado por Ricardo Cantú el 28-dic-2026.
*   Dónde se usa: cuota social del IMSS y «Limitar deducciones», en este archivo. Si la encuesta deja de ser la de 2024, el
*     módulo se detiene aquí: el valor ya no correspondería.
local smdf = 108.57
if scalar(anioenigh) != 2024 {
	di as err "ISR_Mod: la UMA de este módulo es la de 2024."
	di as err "  La encuesta de esta corrida es la de " scalar(anioenigh) ": actualiza smdf en ISR_Mod.do con la UMA de ese año."
	exit 459
}

* INPC de la cuota social del ISSSTE: junio de 1997 y el promedio de los cuatro cierres de trimestre que rigen el año de la encuesta.
*   Qué hace: lee de master/PIBDeflactor.dta el INPC con que se actualiza el salario mínimo de 1997, igual que Households.do §1.1.
*   Qué significan los valores: inpc1997, el INPC de junio de 1997; inpcsocial, el promedio de diciembre del año anterior a la encuesta
*     y de marzo, junio y septiembre del año de la encuesta. La ley actualiza la cuota social cada trimestre.
*   Por qué: sbc y dias_cot llegan en pesos y días del año de la encuesta; la cuota social tiene que estar en los mismos pesos.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: columna GOBIERNO FEDERAL de CSS_ISSSTE, abajo. Si faltan esos cinco datos, el módulo se detiene.
use anio trimestre inpc using "${SIMROOT}/master/PIBDeflactor.dta", clear
summarize inpc if anio == 1997 & trimestre == 2, meanonly
local inpc1997 = r(mean)
local inpc1997_n = r(N)
summarize inpc if (anio == scalar(anioenigh) - 1 & trimestre == 4) | (anio == scalar(anioenigh) & trimestre <= 3), meanonly
local inpcsocial = r(mean)
if `inpc1997_n' != 1 | r(N) != 4 {
	di as err "ISR_Mod: sin INPC para la cuota social del ISSSTE."
	di as err "  master/PIBDeflactor.dta no trae el INPC de junio de 1997 o el de los cuatro trimestres que rigen " scalar(anioenigh) "."
	exit 459
}


*********************
** INFORMACIÓN PIB **
*********************
SCN, nographs
local pibY = scalar(PIB)



****************************
** INFORMACIÓN HOUSEHOLDS **
****************************
capture use "${SIMROOT}/master/perfiles`=anioPE'.dta", clear
if _rc != 0 {
	noisily run "${SIMROOT}/PerfilesSim.do" `=anioPE'
}
drop CUOTAS ISRAS ISRPF

if "`modo'" != "calibrar" {
	noisily tabstat ing_bruto_tax [fw=factor], stat(sum) f(%20.0fc) save
	noisily di _newline in g "INGRESOS BRUTOS: " in y %20.3fc r(StatTotal)[1,1]/`pibY'*100
}




**********************************/
** 6.1 cuotasTPF A LA SSEmpleadores **
* Salario Base de Cotizacion: IMSS *
* Días cotizados (dias_cot).
*   Qué hace: cada cuota que la ley fija en porcentaje de la base se cobra por los días cotizados de la persona, no por 360.
*   Qué significan los valores: sbc es la base por día cotizado, ya con piso y techo; dias_cot = 360 × meses con sueldo / 6, y vale 0
*     para quien no cotiza. Los dos los calcula Households.do §6.1 y llegan en master/perfiles<año>.dta (PerfilesSim.do).
*   Por qué: la ley cobra por día cotizado. Con 360 días fijos, a quien tuvo sueldo solo parte del año se le cobraba el año entero.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: todas las cuotas de este bloque. Si los perfiles son de una corrida anterior y no traen dias_cot, el módulo se
*     detiene en la primera cuota: hay que correr SIM.do completo.

* IMSS *
g gmasgP = sbc*CSS_IMSS[1,1]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g gmasgT = sbc*CSS_IMSS[1,2]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g gmasgF = sbc*CSS_IMSS[1,3]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)

g gmpenP = sbc*CSS_IMSS[2,1]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g gmpenT = sbc*CSS_IMSS[2,2]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g gmpenF = sbc*CSS_IMSS[2,3]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)

g invyvidaP = sbc*CSS_IMSS[3,1]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g invyvidaT = sbc*CSS_IMSS[3,2]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g invyvidaF = sbc*CSS_IMSS[3,3]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)

g riesgoP = sbc*CSS_IMSS[4,1]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g riesgoT = sbc*CSS_IMSS[4,2]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g riesgoF = sbc*CSS_IMSS[4,3]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)

g guardP = sbc*CSS_IMSS[5,1]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g guardT = sbc*CSS_IMSS[5,2]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g guardF = sbc*CSS_IMSS[5,3]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)

g cestyvejP = sbc*CSS_IMSS[6,1]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g cestyvejT = sbc*CSS_IMSS[6,2]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)
g cestyvejF = sbc*CSS_IMSS[6,3]/100*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6)

* Cuota social: renglón «Cuota social» de CSS_IMSS y columna GOBIERNO FEDERAL de CSS_ISSSTE.
*   Qué hace: la calcula como Households.do §6.1: pesos por día cotizado, para quien cotiza. No es un porcentaje de la base.
*   Qué significan los valores:
*     IMSS, 6.55: porcentaje de la UMA diaria, para quien cotiza hasta 15 UMA (artículo 168, fracción IV, de la Ley del Seguro Social;
*       informe del IMSS 2021-2022, cuadro A.3, nota 8). Cuota = 6.55 % × UMA × días cotizados. La paga el Gobierno Federal a quien
*       tiene IMSS o Pemex, como en Households.do.
*     ISSSTE, toda la columna: porcentaje del salario mínimo del Distrito Federal del 1 de julio de 1997, 26.45 pesos (CONASAMI),
*       actualizado con el INPC (arriba), por los días cotizados, solo en el ISSSTE federal (artículos 42 y 102 de la Ley del ISSSTE).
*       13.9, en el renglón «Cuota social», es la del seguro de salud; 5.5, en el de retiro, cesantía y vejez, la de ese seguro.
*   Por qué: el módulo multiplicaba la cuota social del IMSS por la base medida en UMA y por 52; aplicaba el 5.5 % a la base de
*     cotización; multiplicaba el 13.9 por 52, sin el salario mínimo, y el 391.0 del renglón de salud, que es esa misma cuota social en
*     pesos por mes de 2021, también por 52. cuotasF, además, solo sumaba del ISSSTE el renglón «Cuota social». SIM.do §4.4 lleva
*     ahora 0 en lugar de 391.0.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: cuotasF, que solo entra a cuotasTPF con cuotas_por_sector = off. Con on, el valor firmado, la cuota social es gasto
*     del gobierno y este bloque no mueve ningún resultado del sitio.
g cuotasocimssP = CSS_IMSS[7,1]/100*`smdf'*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6) & sbc > 0 & sbc <= 15*`smdf'
g cuotasocimssT = CSS_IMSS[7,2]/100*`smdf'*dias_cot if (formal2 == 1 | formal2 == 3 | formal2 == 4 | formal2 == 6) & sbc > 0 & sbc <= 15*`smdf'
g cuotasocimssF = CSS_IMSS[7,3]/100*`smdf'*dias_cot if (formal2 == 1 | formal2 == 3) & sbc > 0 & sbc <= 15*`smdf'

* ISSSTE *
g fondomedP = sbc*CSS_ISSSTE[1,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g fondomedT = sbc*CSS_ISSSTE[1,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g fondomedF = CSS_ISSSTE[1,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g pensjubP = sbc*CSS_ISSSTE[2,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g pensjubT = sbc*CSS_ISSSTE[2,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g pensjubF = CSS_ISSSTE[2,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g segriesgP = sbc*CSS_ISSSTE[3,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g segriesgT = sbc*CSS_ISSSTE[3,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g segriesgF = CSS_ISSSTE[3,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g presperP = sbc*CSS_ISSSTE[4,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g presperT = sbc*CSS_ISSSTE[4,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g presperF = CSS_ISSSTE[4,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g servsocculP = sbc*CSS_ISSSTE[5,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g servsocculT = sbc*CSS_ISSSTE[5,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g servsocculF = CSS_ISSSTE[5,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g admingenP = sbc*CSS_ISSSTE[6,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g admingenT = sbc*CSS_ISSSTE[6,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g admingenF = CSS_ISSSTE[6,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g fvivP = sbc*CSS_ISSSTE[7,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g fvivT = sbc*CSS_ISSSTE[7,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g fvivF = CSS_ISSSTE[7,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

g cuotasocisssteP = CSS_ISSSTE[8,1]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g cuotasocisssteT = CSS_ISSSTE[8,2]/100*dias_cot if (formal2 == 2 | formal2 == 5)
g cuotasocisssteF = CSS_ISSSTE[8,3]/100*26.45*`inpcsocial'/`inpc1997'*dias_cot if (formal2 == 2) & sbc > 0

* Agregación *
egen double CUOTAS = rsum(gmasgT gmpenT invyvidaT riesgoT guardT cestyvejT cuotasocimssT ///
	gmasgP gmpenP invyvidaP riesgoP guardP cestyvejP cuotasocimssP ///
	fondomedT pensjubT segriesgT presperT servsocculT admingenT fvivT ///
	fondomedP pensjubP segriesgP presperP servsocculP admingenP fvivP)

* Cuotas del IMSS que se comparan con la cifra de Hacienda (CUOTASIMSS).
*   Qué hace: suma los seguros del IMSS, del patrón y del trabajador, sin retiro, cesantía en edad avanzada y vejez.
*   Qué significa: es lo que mide el renglón «Cuotas para el seguro social a cargo de patrones y trabajadores» de la Ley de Ingresos;
*     las de ahorro para el retiro y las aportaciones de vivienda van en otros renglones, en cero.
*   Por qué: el cociente de la regla de tres dividía la cifra de Hacienda, sin retiro, entre un resultado que sí lo traía.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026, Ricardo Cantú. Mismo criterio que Households.do §6.1 (cuadro 3.2.1).
*   Dónde se usa: CUOTAS_Sim, abajo, y con ella el cociente de cuotas. CUOTAS, la que se resta de la base del ISR y entra a cuotasTPF,
*     sigue con todo lo que paga la persona. Si alguien cambia en el sitio la tasa de retiro, cambia la base del ISR y no la
*     recaudación de cuotas del IMSS.
egen double CUOTASIMSS = rsum(gmasgT gmpenT invyvidaT riesgoT guardT cuotasocimssT ///
	gmasgP gmpenP invyvidaP riesgoP guardP cuotasocimssP)

egen double cuotasF = rsum(gmasgF gmpenF invyvidaF riesgoF guardF cestyvejF cuotasocimssF ///
	fondomedF pensjubF segriesgF presperF servsocculF admingenF fvivF cuotasocisssteF)
* 8.16b (cuotas_por_sector = on): la cuota social y las aportaciones federales (cuotasF) no son contribucion de las personas, como en Households.do §6 *
if "$cuotas_por_sector" == "" global cuotas_por_sector "on"
if "$cuotas_por_sector" == "on" replace cuotasTPF = CUOTAS + infonavit
else replace cuotasTPF = cuotasF + CUOTAS + infonavit	// FLAG-5 (v8.14): como Households.do §6 (infonavit una sola vez); antes el web lo omitia (FLAG 2 de v8.12.4)


*************************/
** CALCULO DE ISR FINAL **
**************************
g ISR = 0
label var ISR "ISR (f{c i'}sicas y asalariados)"

g SE = 0
label var SE "Subsidio al empleo (SIM)"

* Limitar deducciones *
* Tope de las deducciones personales: lo menor entre DED[1,1] UMA anuales y DED[1,2] por ciento del ingreso (artículo 151, último párrafo,
* de la Ley del ISR). El año son 360 días, la convención de Households.do. Hasta el 29-dic-2026 faltaba el 360 (ver smdf, arriba).
replace deduc_isr = `=DED[1,1]'*`smdf'*360 if `=DED[1,1]'*`smdf'*360 <= `=DED[1,2]'/100*ing_bruto_tax & deduc_isr >= `=DED[1,1]'*`smdf'*360
replace deduc_isr = `=DED[1,2]'/100*ing_bruto_tax if `=DED[1,1]'*`smdf'*360 >= `=DED[1,2]'/100*ing_bruto_tax & deduc_isr >= `=DED[1,2]'/100*ing_bruto_tax

g categF = ""
forvalues j=`=rowsof(ISR)'(-1)1 {
	forvalues k=`=rowsof(SE)'(-1)1 {
		if ISR[`j',1] > SE[`k',2] {
				continue
		}
		replace categF = "J`j'K`k'" ///
			if (ing_bruto_tax - exen_tot - deduc_isr - CUOTAS) >= ISR[`j',1] ///
			 & (ing_bruto_tax - exen_tot - deduc_isr - CUOTAS) <= ISR[`j',2] ///
			 & (ing_bruto_tax - exen_tot - deduc_isr - CUOTAS) >= SE[`k',1] ///
			 & (ing_bruto_tax - exen_tot - deduc_isr - CUOTAS) <= SE[`k',2]

		replace ISR = ISR[`j',3] + (ISR[`j',4]/100)*(ing_bruto_tax - exen_tot - deduc_isr - CUOTAS - ISR[`j',1]) if categF == "J`j'K`k'"
		replace SE = SE[`k',3] if categF == "J`j'K`k'"
	}
}

/*g ing_EITC = (ing_bruto_tax - CUOTAS)/12
gen EITC = 0
replace EITC = 2500.00 - (ing_EITC/4) if ing_EITC <= 644.58
replace EITC = 2338.86 - ((ing_EITC-644.59)/6) if ing_EITC > 644.58 & ing_EITC <= 5470.92
replace EITC = 1534.47 if ing_EITC>5470.92 & ing_EITC <= 9614.66
replace EITC = 1534.47 if ing_EITC>9614.66 & ing_EITC <= 11176.62
replace EITC = 1534.47 if ing_EITC>11176.62 & ing_EITC <= 13381.47
replace EITC = 1534.47 - ((ing_EITC-13381.48)/8.9) if ing_EITC > 13381.47 & ing_EITC <= 26988.50
replace ISR = ISR - EITC*12 if categF != ""*/


************************
** Subsidio al empleo **
replace SE = SE*.1492/.098


******************
** ISR SALARIOS **
replace formal_asalariados = prop_salarios <= (1-DED[1,4]/100) & prop_salarios != .
g ISRAS_Sim = ISR*(ing_subor+cuotasTPF)/(ing_bruto_tax)
replace ISRAS_Sim = 0 if formal_asalariados == 0
replace ISRAS_Sim = ISRAS_Sim*scalar(`cISRAS')		// cociente de la regla de tres (1 al calibrar)


**************************
** ISR PERSONAS FISICAS **
replace formal_fisicas = prop_formal <= (1-DED[1,3]/100) & prop_formal != .

g ISRPF_Sim = ISR*(1-(ing_subor+cuotasTPF)/(ing_bruto_tax))
replace ISRPF_Sim = 0 if formal_fisicas == 0
replace ISRPF_Sim = ISRPF_Sim*scalar(`cISRPF')		// cociente de la regla de tres (1 al calibrar)


**************************
** ISR PERSONAS MORALES **
replace formal_morales = prop_moral <= (1-PM[1,2]/100) & prop_moral != .

tabstat SE [fw=factor] if formal_asalariados == 1, stat(sum) f(%20.0fc) save
tempname SE
matrix `SE' = r(StatTotal)
capture drop SE_empresas
Distribucion SE_empresas, relativo(ing_bruto_tpm) macro(`=`SE'[1,1]')

g ISRPM_Sim = (ing_bruto_tpm-exen_tpm)*PM[1,1]/100 - SE_empresas if formal_morales == 1
replace ISRPM_Sim = 0 if ISRPM_Sim == .
replace ISRPM_Sim = ISRPM_Sim*scalar(`cISRPM')		// cociente de la regla de tres (1 al calibrar)


*****************
** CUOTAS IMSS **
g CUOTAS_Sim = CUOTASIMSS*scalar(`cCUOTAS') if formal2 == 1	// sin retiro, como la Ley de Ingresos; cociente de la regla de tres (1 al calibrar)


***************
** ISR TOTAL **

* Results *
tabstat ISRAS_Sim [fw=factor] if formal_asalariados == 1, stat(sum) f(%25.2fc) save
tempname SIMTAXS
matrix `SIMTAXS' = r(StatTotal)

tabstat ISRPF_Sim [fw=factor] if formal_fisicas == 1, stat(sum) f(%25.2fc) save
tempname SIMTAX
matrix `SIMTAX' = r(StatTotal)

tabstat ISRPM_Sim [fw=factor] if formal_morales == 1, stat(sum) f(%25.2fc) save
tempname SIMTAXM
matrix `SIMTAXM' = r(StatTotal)

tabstat CUOTAS_Sim [fw=factor] if formal2 == 1, stat(sum) f(%25.2fc) save
tempname SIMCSS
matrix `SIMCSS' = r(StatTotal)

scalar `rISRAS' = `SIMTAXS'[1,1]/`pibY'*100 								// ISR (asalariados)
scalar `rISRPF' = `SIMTAX'[1,1]/`pibY'*100 								// ISR (personas f{c i'}sicas)
scalar `rISRPM' = `SIMTAXM'[1,1]/`pibY'*100 								// ISR (personas morales)
scalar `rCUOTAS' = `SIMCSS'[1,1]/`pibY'*100 								// Cuotas IMSS


********************************************************
** Calibrar: escribir los cocientes de la regla de tres **
********************************************************
* Qué hace: con el cociente en 1, los resultados de arriba son los del módulo solo, con los parámetros por omisión que SIM.do tiene
*   en memoria. Aquí se dividen las cifras de Hacienda entre ellos y se escribe master/isr-cocientes.do. No guarda isr_mod.dta, no
*   define los escalares *_Mod y devuelve las matrices ISR y SE como llegaron: la corrida de SIM.do sigue igual que sin este bloque.
* Qué significan los valores del archivo: ISRCocHacienda<concepto>, la cifra de Hacienda (escalar <concepto>PIB de SIM.do §4.1, en %
*   del PIB); ISRCocModulo<concepto>, el resultado del módulo, en % del PIB; ISRCoc<concepto>, el cociente de los dos; ISRCocAnio, el
*   año del Paquete; ISRCocFecha, el día en que se escribió. Los números van en hexadecimal (%21x): el double exacto, sin redondeo.
* Por qué un .do de escalares: es la forma que ya tiene master/<año>/cuadratura.do, el otro producto que el sitio lee de la corrida.
* Cuándo cambió y quién lo aprobó: 29-dic-2026; método aprobado por Ricardo Cantú el 28-dic-2026.
* Dónde se usa: lo lee este archivo, arriba, cuando corre sin argumento. publicar-vps.sh lo sube al servidor (regla 5b de la Fase
*   3b y Gate 5-remoto) y prueba-web-batch.sh --regla-de-tres lo comprueba en cada ritual.
if "`modo'" == "calibrar" {
	foreach k of local conceptos {
		capture confirm scalar `k'PIB
		if _rc != 0 {
			di as err "ISR_Mod calibrar: no existe el escalar `k'PIB (la cifra de Hacienda, SIM.do §4.1)."
			exit 111
		}
		if !(scalar(`r`k'') > 0 & scalar(`r`k'') < .) | !(scalar(`k'PIB) > 0 & scalar(`k'PIB) < .) {
			di as err "ISR_Mod calibrar: no hay cociente para `k'."
			di as err "  Cifra de Hacienda: " scalar(`k'PIB) "; resultado del módulo: " scalar(`r`k'') ". Los dos deben ser mayores que cero."
			exit 459
		}
		scalar `c`k'' = scalar(`k'PIB)/scalar(`r`k'')
	}
	tempname fh
	file open `fh' using "`fcoc'", write text replace
	file write `fh' "* isr-cocientes.do — cocientes de la regla de tres del submódulo ISR del sitio. Producto de master/: no se edita a mano." _n
	file write `fh' "* Lo escribe ISR_Mod.do con el argumento calibrar (SIM.do §4.4b), una vez por corrida nacional completa, y lo lee ISR_Mod.do" _n
	file write `fh' "* cuando alguien cambia el ISR o las cuotas en el sitio: resultado = módulo con los parámetros de la persona × cociente." _n
	file write `fh' "* ISRCoc<concepto> = ISRCocHacienda<concepto> / ISRCocModulo<concepto>. Hacienda: cifra de SIM.do §4.1. Módulo: resultado de" _n
	file write `fh' "* ISR_Mod.do con los parámetros por omisión, sin cociente. Las dos, en % del PIB. Valores en hexadecimal (%21x): el double" _n
	file write `fh' "* exacto; el decimal del comentario es solo para leer. Si este archivo falta o su año no es el del Paquete, el módulo se detiene." _n
	file write `fh' "scalar ISRCocAnio = " %4.0f (scalar(anioPE)) _n
	file write `fh' `"scalar ISRCocFecha = "`c(current_date)'""' _n
	foreach k of local conceptos {
		file write `fh' "scalar ISRCocHacienda`k' = " %21x (scalar(`k'PIB)) "   // " %12.6f (scalar(`k'PIB)) " % del PIB" _n
		file write `fh' "scalar ISRCocModulo`k' = " %21x (scalar(`r`k'')) "   // " %12.6f (scalar(`r`k'')) " % del PIB" _n
		file write `fh' "scalar ISRCoc`k' = " %21x (scalar(`c`k'')) "   // " %12.9f (scalar(`c`k'')) _n
	}
	file close `fh'
	matrix ISR = `ISRllego'
	matrix SE = `SEllego'

	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Concepto") flex
	noisily _log cuadro col, titulo("Hacienda") fmt(%10.3f)
	noisily _log cuadro col, titulo("Módulo") fmt(%10.3f)
	noisily _log cuadro col, titulo("Cociente") fmt(%10.6f)
	noisily _log cuadro fila "ISR de salarios" "scalar(ISRASPIB)" "scalar(`rISRAS')" "scalar(`cISRAS')"
	noisily _log cuadro fila "ISR de personas físicas" "scalar(ISRPFPIB)" "scalar(`rISRPF')" "scalar(`cISRPF')"
	noisily _log cuadro fila "ISR de personas morales" "scalar(ISRPMPIB)" "scalar(`rISRPM')" "scalar(`cISRPM')"
	noisily _log cuadro fila "Cuotas del IMSS" "scalar(CUOTASPIB)" "scalar(`rCUOTAS')" "scalar(`cCUOTAS')"
	noisily _log cuadro nota "Hacienda: cifra de SIM.do §4.1. Módulo: ISR_Mod.do con los parámetros por omisión, sin cociente. Cociente: Hacienda / Módulo."
	noisily _log cuadro nota "Cuotas del IMSS: sin retiro, cesantía y vejez ni vivienda, como en la Ley de Ingresos."
	noisily _log cuadro print, titulo("Cocientes de la regla de tres del submódulo ISR") unidad("% del PIB `=anioPE'") ref("CUAD-1 §8")
	noisily _log aviso, tipo(Salida) texto("master/isr-cocientes.do: cocientes del Paquete `=anioPE' para ISR_Mod.do en el sitio") ref("runbook §12")
	timer off 94
	noisily _log tiempo, timer(94) texto("ISR_Mod, cocientes")
	exit
}


********************************
** Estimar: resultados del sitio **
********************************
scalar ISR_AS_Mod = scalar(`rISRAS') 									// ISR (asalariados)
scalar ISR_PF_Mod = scalar(`rISRPF') 									// ISR (personas f{c i'}sicas)
scalar ISR_PM_Mod = scalar(`rISRPM') 									// ISR (personas morales)
scalar CUOTAS_Mod = scalar(`rCUOTAS') 									// Cuotas IMSS
scalar SE_Mod = `SE'[1,1]/`pibY'*100 									// Subsidio al empleo

* Líneas ISRMOD: el resultado con cociente y el del módulo solo, en hexadecimal (%21x), para que prueba-web-batch.sh --regla-de-tres
* los lea sin redondeo. Una por concepto, más el subsidio al empleo, que no lleva cociente. Menos de 80 columnas: el log no las parte.
foreach k of local conceptos {
	noisily di "ISRMOD|`k'|" %21x (scalar(`r`k'')) "|" %21x (scalar(`r`k'')/scalar(`c`k''))
}
noisily di "ISRMOD|SE|" %21x (scalar(SE_Mod)) "|" %21x (scalar(SE_Mod))

noisily di _newline in g "  RESULTADOS ISR (salarios): " _col(33) in y %10.3fc ISR_AS_Mod
noisily di in g "  RESULTADOS ISR (f{c i'}sicas):  " _col(33) in y %10.3fc ISR_PF_Mod
noisily di in g "  RESULTADOS ISR (morales):  " _col(33) in y %10.3fc ISR_PM_Mod
noisily di in g "  RESULTADOS SE:  " _col(33) in y %10.3fc SE_Mod
noisily di in g "  RESULTADOS Cuotas IMSS:  " _col(33) in y %10.3fc CUOTAS_Mod


************************/
**** Touchdown!!! :) ****
*************************
capture drop __*
save "${SIMROOT}/users/$id/isr_mod.dta", replace
timer off 94
timer list 94
noisily di _newline(2) in g _dup(20) "." "  " in y round(`=r(t94)/r(nt94)',.1) in g " segs  " _dup(20) "."
