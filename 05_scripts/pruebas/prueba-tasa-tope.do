* prueba-tasa-tope.do — tasa tope del IVA y del ISR en los submódulos del sitio. No se corre solo.
*   Qué hace: con lo que IVA_Mod.do e ISR_Mod.do acaban de guardar en users/<id>, divide el impuesto entre su base. La base la arma aquí, desde
*     master/, sin leer nada de lo que calculó el módulo.
*     IVA: entre el gasto que entra al módulo, con IVA incluido. Con todo gravado y sin informalidad tiene que dar t/(1+t), 16/116 con la tasa de hoy.
*     ISR: entre la base gravable, con una tasa pareja, sin deducciones personales, cuotas ni subsidio. Tiene que dar la tasa.
*   Qué significan las líneas TOPE|nombre|a|b, en hexadecimal (%21x). En IVA, ISRAS, ISRASCENT e ISRPF, a es la tasa antes del cociente de la regla de
*     tres y b, después:
*       IVA        todo el gasto menos los juegos con apuestas, que el módulo deja exentos y el formulario no puede gravar.
*       IVAJUEGOS  a, la tasa con los juegos adentro, antes del cociente; b, su parte del gasto.
*       ISRAS      ISR de salarios entre la parte salarial de la base gravable.
*       ISRASCENT  lo mismo, sin los centavos que la tarifa no grava: empieza en 0.01 y deja 0.01 entre un renglón y el siguiente.
*       ISRPF      ISR de personas físicas entre el resto de la base gravable.
*   Por qué: son dos propiedades que el módulo debe cumplir con cualquier tasa.
*   Cuándo cambió y quién lo pidió: 2-ene-2027, Ricardo Cantú.
*   Dónde se usa: prueba-web-batch.sh --regla-de-tres la agrega al final de la corrida del sitio en los casos 10 a 12, y decide.
set type double

foreach s in anioPE anioenigh IVACoc ISRCocISRAS ISRCocISRPF {
	capture confirm scalar `s'
	if _rc != 0 {
		di as err "prueba-tasa-tope: falta el escalar `s'. Va al final de una corrida del sitio con los dos submódulos encendidos."
		exit 111
	}
}
if IVAT[13,1] != 0 | (DED[1,1] != 0 & DED[1,2] != 0) | DED[1,3] != 0 | DED[1,4] != 0 {
	di as err "prueba-tasa-tope: el caso no está armado. Pide informalidad y deducciones personales en cero."
	exit 459
}
tempname defl lam fpesos tt ivat gast gjue vjue imp bas bascent num h
PIBDeflactor, nographs nooutput
summarize deflator if anio == scalar(anioenigh), meanonly
scalar `defl' = r(mean)
summarize lambda if anio == scalar(anioenigh), meanonly
scalar `lam' = r(mean)
summarize deflatorpp if anio == scalar(anioenigh), meanonly
scalar `fpesos' = 1/r(mean)/scalar(`lam')

* ---------------------------------------------------------------- IVA
use folioviv foliohog numren categs gas_pc_ prop using "${SIMROOT}/master/`=scalar(anioenigh)'/categ_iva.dta", clear
merge m:1 folioviv foliohog numren using "${SIMROOT}/master/perfiles`=scalar(anioPE)'.dta", keepusing(factor) keep(match) nogenerate
g double gasto = gas_pc_/scalar(`defl')/scalar(`lam')*factor
summarize gasto, meanonly
scalar `gast' = r(sum)
summarize gasto if categs == "Juegos", meanonly
scalar `gjue' = r(sum)
replace gasto = gasto*(1 - prop)
summarize gasto if categs == "Juegos", meanonly
scalar `vjue' = r(sum)
use "${SIMROOT}/users/$id/iva_mod.dta", clear
merge 1:1 folioviv foliohog numren using "${SIMROOT}/master/perfiles`=scalar(anioPE)'.dta", keepusing(factor) keep(match) nogenerate
g double y = IVA_Sim*factor
summarize y, meanonly
scalar `ivat' = r(sum)/scalar(IVACoc)
scalar `tt' = IVAT[1,1]/(100 + IVAT[1,1])
scalar `num' = (scalar(`ivat') - scalar(`tt')*scalar(`vjue'))/(scalar(`gast') - scalar(`gjue'))
noisily di "TOPE|IVA|" %21x (scalar(`num')) "|" %21x (scalar(`num')*scalar(IVACoc))
noisily di "TOPE|IVAJUEGOS|" %21x (scalar(`ivat')/scalar(`gast')) "|" %21x (scalar(`gjue')/scalar(`gast'))

* ---------------------------------------------------------------- ISR
* Base y parte del salario, con las fórmulas de Households.do §10.1 y §11.1, en pesos del Paquete. Las cuotas de la parte del salario son las vigentes,
* como en ISR_Mod.do; las de la base son las pedidas, que aquí valen cero. *
use folioviv foliohog numren factor base_isr_pf ing_subor_isr exen_tot exen_tpm cuotasTPF prop_salarios prop_formal ///
	using "${SIMROOT}/master/perfiles`=scalar(anioPE)'.dta", clear
merge 1:1 folioviv foliohog numren using "${SIMROOT}/users/$id/isr_mod.dta", keepusing(ISRAS_Sim ISRPF_Sim CUOTAS) assert(match) nogenerate
summarize CUOTAS, meanonly
if r(max) != 0 {
	di as err "prueba-tasa-tope: el caso no está armado. Pide todas las cuotas del IMSS y del ISSSTE en cero."
	exit 459
}
g double base = max((base_isr_pf - exen_tot - exen_tpm)*scalar(`fpesos'), 0)
g double parte = ing_subor_isr/(base_isr_pf - cuotasTPF) if prop_salarios < .
replace parte = cond(parte >= ., 0, min(max(parte, 0), 1))
* lo que la tarifa deja sin gravar, por persona: el primer límite y el hueco entre renglones *
g double centavos = base
scalar `h' = 0
forvalues j = 1/`=rowsof(ISR)' {
	scalar `h' = scalar(`h') + cond(`j' == 1, ISR[1,1], ISR[`j',1] - ISR[max(`j' - 1, 1),2])
	replace centavos = scalar(`h') if base >= ISR[`j',1]
}
foreach k in ISRAS ISRPF {
	if "`k'" == "ISRAS" local b "base*parte*factor*(prop_salarios <= 1)"
	else local b "base*(1 - parte)*factor*(prop_formal < .)"
	replace `k'_Sim = `k'_Sim*factor
	summarize `k'_Sim, meanonly
	scalar `imp' = r(sum)/scalar(ISRCoc`k')
	capture drop y
	g double y = `b'
	summarize y, meanonly
	scalar `bas' = r(sum)
	noisily di "TOPE|`k'|" %21x (scalar(`imp')/scalar(`bas')) "|" %21x (scalar(`imp')/scalar(`bas')*scalar(ISRCoc`k'))
	if "`k'" == "ISRAS" {
		replace y = (base - centavos)*parte*factor*(prop_salarios <= 1)
		summarize y, meanonly
		scalar `bascent' = r(sum)
		noisily di "TOPE|ISRASCENT|" %21x (scalar(`imp')/scalar(`bascent')) "|" %21x (scalar(`imp')/scalar(`bascent')*scalar(ISRCoc`k'))
	}
}
noisily di "TOPE|FIN"
