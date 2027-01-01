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
**   |                                 |                                                             | (obligacion_isrpf_ancla = itan_rangos, 8.16b); el web parte de ella     |
**   |                                 |                                                             | desde el 30-dic-2026                                                    |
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
**   | master/isr-cocientes.do (cocientes de la regla de tres y parámetros vigentes) | motor: SIM.do §4.4b, este archivo con el argumento calibrar | corrida completa vigente; año del Paquete y fecha dentro del archivo | ISRCoc<concepto>, ISRCocHacienda<concepto>, ISRCocModulo<concepto>, ISRCocAnio, ISRCocFecha; matrices ISRVig<matriz> | — | sin el archivo o con otro año, el módulo se detiene |
**
** Método, por impuesto.
**   Qué hace: parte de lo que cada persona paga en el modelo y lo mueve según lo que cambia la ley que pide la persona usuaria.
**     Salarios          impuesto de ley de los asalariados formales, con la tarifa pedida, por la parte del salario: la de Households.do
**                       §11.1, entre 0 y 1 y con las cuotas vigentes (31-dic-2026). Lo demás de ese impuesto es de personas físicas.
**     Personas físicas  obligación del modelo (ISRPF: Hacienda fija cuánto se recauda por rango de ingreso, Households.do §11.2) ×
**                       impuesto de ley con los parámetros pedidos / impuesto de ley con los vigentes, persona por persona.
**     Personas morales  reparto del modelo entre los dueños, según la propiedad (ISRPM, Households.do §11.3) × tasa pedida / tasa
**                       vigente, menos lo que cambie el subsidio al empleo.
**     Informalidad      en salarios, quién entra al corte. En personas físicas, la recaudación completa se mueve como la
**                       obligación de los formales: la que cabe en el corte pedido / la que cabe en el vigente. Personas morales no
**                       lleva: el impuesto es de sociedades y el modelo no les asigna informalidad.
**   Por qué: hasta el 30-dic-2026 personas físicas y morales salían de aplicar la tarifa y la tasa a la encuesta, el método anterior a
**     noviembre de 2026; por eso sus cocientes eran 0.17 y 1.57. Ahora quedan en 1.02: el módulo ya parte de la cifra de Hacienda.
**   Cuándo cambió y quién lo aprobó: 30-dic-2026. Método: Ricardo Cantú, 7-nov-2026 (decisiones.md, obligacion_isrpf_ancla e
**     isrpm_incidencia). La informalidad de personas morales salió el 31-dic-2026; lo decidió Ricardo Cantú el 30-dic-2026. Cómo entra
**     la de personas físicas: POR CONFIRMAR, porque el modelo no la mide.
**   Dónde se usa: ISRPF_Sim e ISRPM_Sim, abajo.
**
** Pesos del mismo año.
**   Qué hace: lleva al año del Paquete lo que llega en pesos del año de la encuesta: salario base, exenciones, deducciones, cuotas,
**     ingreso de personas físicas y la UMA con que se miden los topes. Factor = inflación (INPC) × productividad por persona en edad laboral
**     (lambda), los dos de PIBDeflactor.
**   Por qué: el ingreso ya llega en pesos del Paquete (PerfilesSim.do §5.6). Restarle exenciones de 2024 inflaba la base del impuesto.
**   Cuándo cambió y quién lo aprobó: 30-dic-2026; criterio de Ricardo Cantú del 28-dic-2026.
**   Dónde se usa: todo este archivo. La tarifa no se toca: es la vigente (ISR_Tarifa.do).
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
* Parámetros vigentes: ISRVig<matriz>, copia de las seis matrices de SIM.do §4.2 a §4.4 y, desde el 1-ene-2027, de las tres de la ley del IMSS
* (LSSPct, LSSPar y LSSRango, CSS_IMSS_Ley.do). Al calibrar se copian de la memoria, abajo; al estimar vienen en el mismo archivo de
* cocientes, porque en el sitio la memoria trae los parámetros que pidió la persona y no trae la tabla de la ley.
local matrices "ISR SE DED PM CSS_IMSS CSS_ISSSTE LSSPct LSSPar LSSRango"
tempname cISRAS cISRPF cISRPM cCUOTAS rISRAS rISRPF rISRPM rCUOTAS
foreach m of local matrices {
	capture matrix drop ISRVig`m'
}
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
	foreach m of local matrices {
		capture confirm matrix ISRVig`m'
		if _rc != 0 {
			di as err "ISR_Mod: archivo de cocientes incompleto."
			di as err "  Falta la matriz ISRVig`m', los parámetros vigentes."
			di as err `"  Archivo: `fcoc'."'
			di as err "  Lo escribe SIM.do §4.4b en la corrida completa que prepara la versión."
			exit 459
		}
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
if "`modo'" == "calibrar" {		// los vigentes son los de esta corrida, con los límites y las cuotas fijas ya calculados
	run "${SIMROOT}/01_modulos/CSS_IMSS_Ley.do" `=scalar(anioPE)'		// la ley del IMSS del año del Paquete y la rutina que la cobra
	foreach m of local matrices {
		matrix ISRVig`m' = `m'
	}
}
else run "${SIMROOT}/01_modulos/CSS_IMSS_Ley.do" rutina		// la ley viene en el archivo de cocientes
* smdf: la UMA diaria, en pesos.
*   Qué hace: mide en UMA el salario base de cotización (sbc) para el tope de la cuota social del IMSS, y fija el tope de las
*     deducciones personales en UMA anuales (smdf × 360, la convención de Households.do).
*   Qué significa el valor: 108.57 es la UMA diaria de 2024, la misma que Households.do §0 usa con la ENIGH 2024. Se lleva al año del
*     Paquete con el mismo factor que el salario base y las deducciones («Pesos del mismo año», abajo).
*   Por qué: la UMA tiene que estar en los mismos pesos que lo que mide.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026. Antes valía 248.93, que es el salario mínimo de 2024 y no la UMA, y el tope de
*     deducciones se comparaba contra 5 UMA de un día. Método aprobado por Ricardo Cantú el 28-dic-2026. El paso al año del Paquete, el
*     30-dic-2026, con el criterio de Ricardo Cantú del 28-dic-2026.
*   Dónde se usa: las cuotas del IMSS que la ley mide en UMA y «Limitar deducciones», en este archivo. Si la encuesta deja de ser la de 2024, el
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

* Pesos del mismo año (qué hace, por qué, cuándo y quién: encabezado).
*   fpesos: cuántos pesos del Paquete equivalen a un peso de la encuesta. deflatorpp es el INPC con base 1 en el año del Paquete; lambda, la
*     productividad con base 1 en ese mismo año. Los dos usan los supuestos de SIM.do §2.1 a §2.3, o los que la persona escribió en el sitio.
tempname fpesos
PIBDeflactor, nographs nooutput
summarize deflatorpp if anio == scalar(anioenigh), meanonly
scalar `fpesos' = 1/r(mean)
summarize lambda if anio == scalar(anioenigh), meanonly
scalar `fpesos' = scalar(`fpesos')/r(mean)
if !(scalar(`fpesos') > 0 & scalar(`fpesos') < .) {
	di as err "ISR_Mod: sin INPC o productividad de " scalar(anioenigh) " para llevar los pesos de la encuesta al año del Paquete."
	exit 459
}
local smdf = `smdf'*scalar(`fpesos')
local inpcsocial = `inpcsocial'*scalar(`fpesos')		// la cuota social del ISSSTE, en los mismos pesos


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
drop CUOTAS ISRAS
foreach v in ISRPF ISRPM base_isr_pf ing_subor_isr {
	capture confirm variable `v'
	if _rc != 0 {
		di as err "ISR_Mod: master/perfiles" scalar(anioPE) ".dta es de una corrida anterior: no trae `v'."
		di as err "  Lo escribe PerfilesSim.do: corre SIM.do completo."
		exit 459
	}
}
foreach v in sbc exen_tot exen_tpm deduc_isr infonavit base_isr_pf ing_subor_isr {
	replace `v' = `v'*scalar(`fpesos')		// pesos del año del Paquete
}
* Ley del IMSS: el salario mínimo diario y los dos factores de la cuota social, en pesos del año del Paquete, como la UMA (smdf).
*   Qué hace: los lee de las características de los perfiles, donde los deja Households.do en pesos del año de la encuesta, y los multiplica
*     por fpesos. Así la base, la UMA, el salario mínimo y los pesos por día quedan en los mismos pesos y nadie cambia de rango.
*   Límite: el salario mínimo sigue valiendo 2.29 UMA, la razón de 2024, aunque el del año del Paquete ya sea otra.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; orden de Ricardo Cantú del 28-dic-2026, aplicar la ley como está escrita.
*   Dónde se usa: las cuotas del IMSS de §6.1 y _isrmod_cuotas, abajo.
foreach k in IMSSSmg IMSSIsalud IMSSIretiro {
	local `k' : char _dta[`k']
	local `k' = real("``k''")*scalar(`fpesos')
	if ``k'' >= . {
		di as err "ISR_Mod: master/perfiles" scalar(anioPE) ".dta es de una corrida anterior: no trae `k'."
		di as err "  Lo escriben Households.do y PerfilesSim.do: corre SIM.do completo."
		exit 459
	}
}
* cuotasvig: las cuotas vigentes de cada persona tal como las calcula el modelo (cuotasTPF de Households.do §6.1, con Infonavit). Se copian aquí
* porque §6.1 de este archivo vuelve a calcular cuotasTPF con las cuotas pedidas, y solo para quien declara inscripción (formal2); el modelo las
* calcula para todo el que declara institución (formal). Se usa en la parte del salario, abajo. 31-dic-2026; encargo aprobado por Ricardo Cantú.
tempvar cuotasvig
g double `cuotasvig' = cuotasTPF*scalar(`fpesos')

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
*     para quien no cotiza. Los dos los calcula Households.do §6.1 y llegan en master/perfiles<año>.dta (PerfilesSim.do). Desde el
*     31-dic-2026 la base del IMSS es el sueldo bruto, con lo que integra el salario (Households.do §6.0; decisión de Ricardo Cantú del
*     30-dic-2026). No se recalcula si la persona usuaria cambia la tarifa o las cuotas: cambia lo que recibe, no su sueldo bruto.
*   Por qué: la ley cobra por día cotizado. Con 360 días fijos, a quien tuvo sueldo solo parte del año se le cobraba el año entero.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
*   Dónde se usa: todas las cuotas de este bloque. Si los perfiles son de una corrida anterior y no traen dias_cot, el módulo se
*     detiene en la primera cuota: hay que correr SIM.do completo.

* IMSS *
* Los siete renglones del formulario, con la ley vigente y lo que cambió la persona usuaria.
*   Qué hace: cobra a cada quien lo que dice la ley (matrices ISRVigLSS*) y multiplica cada renglón por la tasa pedida entre la vigente
*     (CSS_IMSS / ISRVigCSS_IMSS). Sin cambios la razón es 1 y da lo mismo que la ley.
*   Por qué: varios renglones no son una tasa única: dependen del salario de cada persona. El formulario muestra su promedio (SIM.do §4.4);
*     aplicar ese promedio a todos repartiría mal las cuotas.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; orden de Ricardo Cantú del 28-dic-2026, aplicar la ley como está escrita.
*   Dónde se usa: CUOTAS, CUOTASIMSS y cuotasF, abajo. La columna del Gobierno Federal es para quien tiene IMSS o Pemex, como en Households.do.
tempvar paga federal
g byte `paga' = inlist(formal2, 1, 3, 4, 6)
g byte `federal' = inlist(formal2, 1, 3)
_cuotas_imss gmasg gmpen invyvida riesgo guard cestyvej cuotasocimss, base(sbc) dias(dias_cot) aplica(`paga') federal(`federal') ///
	uma(`smdf') smg(`IMSSSmg') isalud(`IMSSIsalud') iretiro(`IMSSIretiro') ley(ISRVigLSS) pedidas(CSS_IMSS) vigentes(ISRVigCSS_IMSS)

* Cuota social del ISSSTE: columna GOBIERNO FEDERAL de CSS_ISSSTE. La del IMSS la calcula _cuotas_imss, arriba.
*   Qué hace: la calcula como Households.do §6.1: pesos por día cotizado, para quien cotiza. No es un porcentaje de la base.
*   Qué significan los valores:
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
* Tres rutinas, para calcular el impuesto de ley dos veces con el mismo código: con los parámetros vigentes y con los que pidió la persona.
*   _isrmod_cuotas  cuotas de cada persona, trabajador y patrón, en pesos al año: la misma suma que CUOTAS, arriba. Args: la variable nueva, las
*                   tasas del IMSS (las pedidas o las vigentes), las del ISSSTE, la UMA, el salario mínimo y los factores de la cuota social.
*   _isrmod_base    base del impuesto: ingreso menos exenciones, deducciones personales y cuotas. Tope de las deducciones: lo menor entre
*                   DED[1,1] UMA anuales, de 360 días, y DED[1,2] por ciento del ingreso (artículo 151, último párrafo, de la Ley del ISR).
*   _isrmod_tramos  renglón de la tarifa o de la tabla del subsidio que toca a cada base. Tarifa: cuota fija + tasa × excedente del límite
*                   inferior. Tabla del subsidio: el monto del renglón.
*   Por qué: el impuesto de personas físicas y el subsidio se mueven con la razón o la diferencia entre los dos cálculos. Sustituyen al
*     doble ciclo por renglones de la tarifa y del subsidio, que dejaba sin impuesto a una base caída en el centavo entre dos renglones.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; encargo aprobado por Ricardo Cantú.
*   Dónde se usa: solo en este bloque.
capture program drop _isrmod_cuotas
program define _isrmod_cuotas
	args nuevo imss issste uma smg isalud iretiro
	tempvar paga
	tempname tE
	scalar `tE' = 0
	forvalues j = 1/7 {
		scalar `tE' = scalar(`tE') + `issste'[`j',1] + `issste'[`j',2]
	}
	g byte `paga' = inlist(formal2, 1, 3, 4, 6)
	_cuotas_imss isrq1 isrq2 isrq3 isrq4 isrq5 isrq6 isrq7, base(sbc) dias(dias_cot) aplica(`paga') federal(`paga') ///
		uma(`uma') smg(`smg') isalud(`isalud') iretiro(`iretiro') ley(ISRVigLSS) pedidas(`imss') vigentes(ISRVigCSS_IMSS)
	egen double `nuevo' = rsum(isrq?P isrq?T)
	drop isrq?P isrq?T isrq?F
	replace `nuevo' = sbc*dias_cot*scalar(`tE')/100 if inlist(formal2, 2, 5)
	replace `nuevo' = 0 if `nuevo' == .
end
capture program drop _isrmod_base
program define _isrmod_base
	args nuevo ingreso exentas cuotas ded uma
	g double `nuevo' = `ingreso' - `exentas' - min(deduc_isr, `ded'[1,1]*`uma'*360, `ded'[1,2]/100*`ingreso') - `cuotas'
end
capture program drop _isrmod_tramos
program define _isrmod_tramos
	args nuevo base tabla
	g double `nuevo' = 0
	forvalues j = 1/`=rowsof(`tabla')' {
		if colsof(`tabla') == 4 replace `nuevo' = `tabla'[`j',3] + `tabla'[`j',4]/100*(`base' - `tabla'[`j',1]) if `base' >= `tabla'[`j',1] & `base' < .
		else replace `nuevo' = `tabla'[`j',3] if `base' >= `tabla'[`j',1] & `base' < .
	}
end

* Impuesto de ley completo de cada persona, con los parámetros pedidos (ISR) y con los vigentes (tvig).
*   Qué hace: aplica la tarifa a base_isr_pf, todo el ingreso gravable de la persona con sus negocios propios, menos exenciones,
*     deducciones personales y cuotas: la base de Households.do §10.1.
*   Por qué: salarios y personas físicas son dos partes del mismo impuesto y tienen que sumarlo. Antes el de salarios salía de otra base,
*     ing_bruto_tax, sin negocios propios y llevada a los totales de cuentas nacionales del Paquete.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; lo decidió Ricardo Cantú el mismo día.
*   Dónde se usa: ISRAS_Sim (ISR × parte del salario), y leyvig y leyped (lo demás), abajo.
tempvar cvig cped expf bped bvig tvig
_isrmod_cuotas `cvig' ISRVigCSS_IMSS ISRVigCSS_ISSSTE `smdf' `IMSSSmg' `IMSSIsalud' `IMSSIretiro'
_isrmod_cuotas `cped' CSS_IMSS CSS_ISSSTE `smdf' `IMSSSmg' `IMSSIsalud' `IMSSIretiro'
g double `expf' = exen_tot + exen_tpm
_isrmod_base `bped' base_isr_pf `expf' `cped' DED `smdf'
_isrmod_base `bvig' base_isr_pf `expf' `cvig' ISRVigDED `smdf'
_isrmod_tramos ISR `bped' ISR
label var ISR "ISR (f{c i'}sicas y asalariados)"
_isrmod_tramos `tvig' `bvig' ISRVigISR

* Subsidio al empleo con los parámetros pedidos (SE) y con los vigentes (SEvig). Sigue sobre ing_bruto_tax, sin los negocios propios.
tempvar bsal bsalvig SEvig
_isrmod_base `bsal' ing_bruto_tax exen_tot `cped' DED `smdf'
_isrmod_base `bsalvig' ing_bruto_tax exen_tot `cvig' ISRVigDED `smdf'
_isrmod_tramos SE `bsal' SE
label var SE "Subsidio al empleo (SIM)"
_isrmod_tramos `SEvig' `bsalvig' ISRVigSE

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
* Factor .1492/.098, POR CONFIRMAR.
*   Qué hace: multiplica por 1.52 el subsidio que da la tabla.
*   Qué significan los valores: .1492 es el subsidio para el empleo de 2022 en % del PIB, según el Documento de Renuncias Recaudatorias
*     2022 de Hacienda (01_modulos/libro/renuncias_recaudatorias_SHCP.csv). .098 no trae fuente en ningún commit: está desde la primera
*     versión del módulo. Coincide con los 32,841 millones de 2024 (Households.do §0) entre el PIB de 2024, 0.098 %; si es eso, el
*     factor lleva el subsidio de 2024 al tamaño que tuvo en 2022.
*   Dónde pesa desde el 30-dic-2026: solo cuando alguien cambia el subsidio, los salarios formales o su base; sin cambios no mueve nada.
replace SE = SE*.1492/.098
replace `SEvig' = `SEvig'*.1492/.098


******************
** ISR SALARIOS **
* Parte del salario (partsal): qué fracción del impuesto de ley de cada persona viene de su sueldo.
*   Qué hace: ing_subor_isr / (base_isr_pf − cuotasvig), entre 0 y 1: la cuenta de Households.do §11.1 (isras_share = acotado), con las
*     mismas variables; da lo mismo persona por persona. Lo demás, 1 − partsal, es de personas físicas. Vale 0 para el asalariado sin base.
*   Qué cuotas: las vigentes (cuotasvig), también cuando la persona pide otras. El sueldo del numerador ya lleva dentro las vigentes y no se
*     recalcula; con las pedidas solo se movería el denominador, y subir una cuota pasaría impuesto de personas físicas a salarios sin
*     que nadie cambiara de ingreso. La cuota pedida sí baja la base del impuesto (_isrmod_base).
*   Por qué: antes era (ing_subor + cuotasTPF) / ing_bruto_tax. Sumaba las cuotas a un sueldo que ya las trae, no tenía límite y no era
*     lo que personas físicas restaba, así que las dos partes no sumaban el impuesto.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; lo decidió Ricardo Cantú el mismo día.
*   Dónde se usa: ISRAS_Sim, aquí, y leyvig y leyped, abajo.
tempvar partsal
g double `partsal' = ing_subor_isr/(base_isr_pf - `cuotasvig') if prop_salarios != .
replace `partsal' = cond(`partsal' == ., 0, min(max(`partsal', 0), 1))

replace formal_asalariados = prop_salarios <= (1-DED[1,4]/100) & prop_salarios != .
g double ISRAS_Sim = ISR*`partsal'
replace ISRAS_Sim = 0 if formal_asalariados == 0
replace ISRAS_Sim = ISRAS_Sim*scalar(`cISRAS')		// cociente de la regla de tres (1 al calibrar)


**************************
** ISR PERSONAS FISICAS **
* Impuesto de ley de personas físicas, con los parámetros vigentes (leyvig) y con los pedidos (leyped).
*   Qué hace: el cálculo de Households.do §11.2. Es el impuesto de ley completo (tvig e ISR, arriba) menos la parte del salario (partsal),
*     la misma en los dos cálculos desde el 31-dic-2026.
*   Por qué: es el impuesto sobre el que el modelo reparte lo que recauda Hacienda.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; método de Ricardo Cantú, 7-nov-2026 (decisiones.md, obligacion_isrpf_ancla).
tempvar leyvig leyped
g double `leyvig' = cond(prop_formal != ., `tvig'*(1 - `partsal'), 0)
g double `leyped' = cond(prop_formal != ., ISR*(1 - `partsal'), 0)
* Obligación con los parámetros pedidos (oblped): la del modelo por leyped / leyvig, persona por persona.
*   Quien no debe nada con la ley vigente no tiene razón propia. Si el modelo le asigna obligación (la tarifa de 2024 sí le cobraba), se mueve
*   con la razón de los demás (pfraz). Si con la ley pedida empieza a deber, suma lo que debe por lo que Hacienda recauda, en promedio, de
*   cada peso del impuesto de ley.
tempvar oblped
tempname pfobl pfley pfraz pfvig pfped
summarize ISRPF [fw=factor], meanonly
scalar `pfobl' = r(sum)
summarize `leyvig' [fw=factor], meanonly
scalar `pfley' = r(sum)
summarize `leyped' [fw=factor] if `leyvig' > 0, meanonly
scalar `pfraz' = r(sum)/scalar(`pfley')
g double `oblped' = cond(`leyvig' > 0, ISRPF*`leyped'/`leyvig', ISRPF*scalar(`pfraz') + `leyped'*scalar(`pfobl')/scalar(`pfley'))
* Informalidad: la recaudación completa se mueve como el impuesto de ley de quienes caben en el corte, el pedido entre el vigente. El corte es
* por persona, de mayor a menor probabilidad de ser formal (prop_formal). POR CONFIRMAR: el modelo no mide esta informalidad (SIM.do §4.2).
summarize `leyvig' [fw=factor] if prop_formal <= (1-ISRVigDED[1,3]/100), meanonly
scalar `pfvig' = r(sum)
summarize `leyvig' [fw=factor] if prop_formal <= (1-DED[1,3]/100), meanonly
scalar `pfped' = r(sum)

g double ISRPF_Sim = `oblped'*scalar(`pfped')/scalar(`pfvig')
replace ISRPF_Sim = 0 if ISRPF_Sim == .
replace ISRPF_Sim = ISRPF_Sim*scalar(`cISRPF')		// cociente de la regla de tres (1 al calibrar)


**************************
** ISR PERSONAS MORALES **
* Reparto del modelo entre los dueños (ISRPM), por la tasa pedida entre la vigente.
*   Sin informalidad: el impuesto es de sociedades y el modelo no les asigna. Hasta el 30-dic-2026 el formulario pedía una (66.53) y la
*     recaudación se movía con la utilidad de los negocios propios que cabía en ese corte. Sin tocar ese campo, el resultado es el mismo.
*   Subsidio al empleo: se resta solo lo que cambia frente al vigente, en proporción a lo que paga cada dueño. La recaudación de la que se
*     parte ya es la observada, con el subsidio vigente descontado. Antes se restaba completo y luego se multiplicaba por 1.57.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; método de Ricardo Cantú, 7-nov-2026 (decisiones.md, isrpm_incidencia). La informalidad
*     salió el 31-dic-2026; lo decidió Ricardo Cantú el 30-dic-2026.
*   Dónde se usa: ISRPM_Sim, la recaudación de personas morales que da el sitio. PM trae solo la tasa, que llega del formulario.
tempname SE SEtotvig pmobl
summarize SE [fw=factor] if formal_asalariados == 1, meanonly
matrix `SE' = r(sum)
summarize `SEvig' [fw=factor] if prop_salarios <= (1-ISRVigDED[1,4]/100), meanonly
scalar `SEtotvig' = r(sum)
summarize ISRPM [fw=factor], meanonly
scalar `pmobl' = r(sum)

g double ISRPM_Sim = ISRPM*(PM[1,1]/ISRVigPM[1,1] - (`SE'[1,1] - scalar(`SEtotvig'))/scalar(`pmobl'))
replace ISRPM_Sim = 0 if ISRPM_Sim == .
replace ISRPM_Sim = ISRPM_Sim*scalar(`cISRPM')		// cociente de la regla de tres (1 al calibrar)


*****************
** CUOTAS IMSS **
* Entre fpesos: la recaudación de cuotas sigue en pesos del año de la encuesta y su cociente no cambia; se mide aparte (encargo aprobado por
* Ricardo Cantú, 30-dic-2026). No altera ningún resultado del sitio: el factor es el mismo para todos y el cociente lo absorbería.
g CUOTAS_Sim = CUOTASIMSS/scalar(`fpesos')*scalar(`cCUOTAS') if formal2 == 1	// sin retiro, como la Ley de Ingresos; cociente de la regla de tres (1 al calibrar)


***************
** ISR TOTAL **

* Results *
* Sin condición de formalidad: ISRAS_Sim ya vale cero para los informales, y con 100 % de informalidad no quedaría a quién sumar (r(2000)).
tabstat ISRAS_Sim [fw=factor], stat(sum) f(%25.2fc) save
tempname SIMTAXS
matrix `SIMTAXS' = r(StatTotal)

tabstat ISRPF_Sim [fw=factor], stat(sum) f(%25.2fc) save
tempname SIMTAX
matrix `SIMTAX' = r(StatTotal)

tabstat ISRPM_Sim [fw=factor], stat(sum) f(%25.2fc) save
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
	* Parámetros vigentes: las seis matrices de SIM.do §4.2 a §4.4 y las tres de la ley del IMSS (1-ene-2027), un renglón por línea y en hexadecimal. En el sitio la memoria trae los que
	* pidió la persona; sin estas copias no habría contra qué medir su cambio. 30-dic-2026; encargo aprobado por Ricardo Cantú.
	file write `fh' "* Parámetros vigentes (SIM.do §4.2 a §4.4): ISR_Mod.do mide contra ellos el cambio que pide la persona." _n
	foreach m of local matrices {
		forvalues i = 1/`=rowsof(ISRVig`m')' {
			file write `fh' "matrix ISRVig`m' = " (cond(`i' == 1, "", "ISRVig`m' \ ")) "("
			forvalues j = 1/`=colsof(ISRVig`m')' {
				file write `fh' (cond(`j' == 1, "", ", ")) %21x (ISRVig`m'[`i',`j'])
			}
			file write `fh' ")" _n
		}
	}
	file close `fh'
	matrix ISR = `ISRllego'
	matrix SE = `SEllego'
	foreach m of local matrices {
		matrix drop ISRVig`m'
	}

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
