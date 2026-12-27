*! prueba-salud-reparto.do  v1.0 (noche/salud-y-pareto, 2026-12-26) — salud_reparto = uso contra bolsillo
*
* La corre SIM.do con `global prueba_salud "on"` (con hasta = "5" al cerrar §5; en la corrida completa, al final). Solo imprime en el log. Repite
* GastoPC en un usuario aparte ($id = pruebasalud), así que users/$id de la corrida no cambia; al terminar restaura los globals.
*   A. Pruebas: cada institución suma su presupuesto (1e-9); quien no se atendió en una institución pública recibe cero; la forma cerrada
*      ($algebra), la ruta por persona y la del sitio (cache) dan lo mismo; los «por derechohabiente» no cambian. Control negativo: con bolsillo sí recibe gasto quien no se atendió.
*   B. Reparto por decil, edad y sexo: bolsillo, uso y uso con h de 0.2 y 0.6; Gini.
*   C. Cuenta NTA (CpubSalud), solo cuando la corrida es uso.
*   D. Escalares que cambian entre una corrida completa con bolsillo y otra con uso (compara contra la última que se hizo con el otro valor).
*   E. Proyección (corrida completa): el perfil de PerfilesSim suma lo mismo y no da nada a quien no se atendió; el gasto en salud que proyecta
*      FiscalGap, año por año, contra la última corrida con el otro valor (users/$id/prueba-salud-proyeccion-<valor>.dta).
local base "$id"
local idbase0 "$idbase"
local reparto0 "$salud_reparto"
local algebra0 "$algebra"
local h0 "$salud_h"
local aniope = scalar(anioPE)
local aniovalor = scalar(aniovp)
local enigh = scalar(anioenigh)
local insts "ssa imssbien imss issste pemex issfam invers"
noisily _log modulo "Prueba  ·  salud_reparto: uso contra bolsillo" ref("prueba-salud-reparto.do")


** D. Escalares de la corrida (antes de tocar nada) **
capture program drop _ps_escalares
program define _ps_escalares
	args archivo otro contra este
	tempname fh
	file open `fh' using `"`archivo'"', write replace text
	mata: st_local("todos", invtokens(sort(st_dir("global", "numscalar", "*"), 1)'))
	foreach s of local todos {
		if substr("`s'", 1, 2) != "__" file write `fh' "`s' " %21x (scalar(`s')) _n
	}
	file close `fh'
	capture confirm file `"`otro'"'
	if `"`otro'"' == "" | _rc != 0 exit
	tempfile viejo
	preserve
	quietly {
		infix str80 linea 1-80 using `"`otro'"', clear
		g str32 nombre = word(linea, 1)
		g str24 antes = word(linea, 2)
		drop linea
		save `viejo'
		infix str80 linea 1-80 using `"`archivo'"', clear
		g str32 nombre = word(linea, 1)
		g str24 ahora = word(linea, 2)
		drop linea
		merge 1:1 nombre using `viejo'
		g double v0 = .
		g double v1 = .
		forvalues i = 1/`=_N' {
			if antes[`i'] != "" replace v0 = `=antes[`i']' in `i'
			if ahora[`i'] != "" replace v1 = `=ahora[`i']' in `i'
		}
		count
		local n = r(N)
		count if _merge != 3
		local solo = r(N)
		keep if _merge != 3 | (reldif(v0, v1) > 1e-9 & !(v0 >= . & v1 >= .))
		sort nombre
	}
	noisily _log linea "Escalares comparados: `n'; cambian más de 1e-9: `=_N - `solo''; solo en una corrida: `solo'"
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Escalar que cambia") flex
	noisily _log cuadro col, titulo("`contra'") fmt(%18.6gc)
	noisily _log cuadro col, titulo("`este'") fmt(%18.6gc)
	forvalues i = 1/`=_N' {
		noisily _log cuadro fila "`=nombre[`i']'" "`=v0[`i']'" "`=v1[`i']'"
	}
	noisily _log cuadro print, titulo("D. Escalares que cambian con salud_reparto")
	restore
end
if "$hasta" == "" {
	local dirb `"${SIMROOT}/users/`base'"'
	local contra = cond("`reparto0'" == "uso", "bolsillo", "uso")
	noisily _ps_escalares `"`dirb'/prueba-salud-escalares-`reparto0'.txt"' `"`dirb'/prueba-salud-escalares-`contra'.txt"' `contra' `reparto0'
}


** A. GastoPC en cada caso **
preserve
quietly PIBDeflactor, aniovp(`aniovalor') nographs nooutput
quietly keep if anio == `aniope'
local PIB = pibY[1]
local deflator = deflator[1]
restore

global id "pruebasalud"
tempfile acum caso publico
local primero = 1
foreach c in bolsillo uso uso_h02 uso_h06 uso_micro web {
	global salud_reparto = cond("`c'" == "bolsillo", "bolsillo", cond("`c'" == "web", "", "uso"))
	global salud_h = cond("`c'" == "uso_h02", "0.2", cond("`c'" == "uso_h06", "0.6", ""))
	global algebra = cond("`c'" == "uso_micro", "", "algebra")
	global idbase "`idbase0'"
	local opcion = cond("`c'" == "web", "cache", "")
	local ver = cond("`c'" == "uso", "noisily", "quietly")
	`ver' GastoPC salud, aniope(`aniope') aniovp(`aniovalor') `opcion'
	foreach k in ssa imssbien imss issste pemex issfam invers salud {
		local pc_`c' "`pc_`c'' `=scalar(`k'PC)' `=scalar(`k'Pob)' `=scalar(`k'PIB)'"
	}
	if "`c'" == "uso" {
		quietly {
			confirm variable `insts', exact
			g double dif_uso = abs(Salud - (ssa + imssbien + imss + issste + pemex + issfam + invers)/`deflator')
			foreach k of local insts {
				summarize `k' [fw=factor], meanonly
				local tot_`k' = r(sum)
				local ppto_`k' = scalar(`k'PIB)/100*`PIB'
			}
		}
	}
	if "`c'" == "uso_h02" {
		* Perfil por edad y sexo, calculado aparte: con h = 0.2, las mujeres de 65 y más deben recibir del ISSSTE 0.8 × su parte de las consultas
		* + 0.2 × su parte de los días (el ISSSTE publica las dos; no intervienen los afiliados) *
		quietly {
			summarize issste [fw=factor] if edad >= 65 & sexo == 2, meanonly
			local parte = r(sum)
			summarize issste [fw=factor], meanonly
			local parte = `parte'/r(sum)
			preserve
			import delimited using "${SIMROOT}/05_scripts/salud-uso-2024.csv", delimiters(";") varnames(nonames) stringcols(_all) clear
			keep if v1 == "ISSSTE"
			g double d = real(v5)
			g double q = real(v6)
			egen double td = total(d)
			egen double tq = total(q)
			keep if v2 == "65+" & v3 == "M"
			local espera = 0.8*q[1]/tq[1] + 0.2*d[1]/td[1]
			restore
		}
	}
	quietly {
		rename Salud Salud_`c'
		keep folioviv foliohog numren factor edad sexo decil Salud_`c' `=cond("`c'" == "uso", "dif_uso", "")'
		if `primero' == 0 {
			drop factor edad sexo decil
			merge 1:1 folioviv foliohog numren using `acum', nogen
		}
		save `acum', replace
	}
	local primero = 0
}
global id "`base'"
global idbase "`idbase0'"
global salud_reparto "`reparto0'"
global salud_h "`h0'"
global algebra "`algebra0'"

* Quién se atendió en una institución pública en los últimos 12 meses, contado aquí aparte *
quietly {
	use folioviv foliohog numren servmed_* prob_anio prob_mes using "${SIMROOT}/raw/ENIGH/`enigh'/poblacion.dta", clear
	g byte publico = 0
	foreach v of varlist servmed_1-servmed_7 {
		replace `v' = strtrim(`v')
		replace publico = 1 if `v' != ""
	}
	replace publico = 0 if !(real(prob_anio) == `enigh' | (real(prob_anio) == `enigh' - 1 & real(prob_mes) >= 9 & real(prob_mes) <= 12))
	count if publico == 0 & real(prob_anio) == `enigh' - 1 & !inrange(real(prob_mes), 1, 12) & servmed_1 + servmed_2 + servmed_3 + servmed_4 + servmed_5 + servmed_6 + servmed_7 != ""
	local sinmes = r(N)
	keep folioviv foliohog numren publico
	save `publico'
	use `acum', clear
	merge 1:1 folioviv foliohog numren using `publico', nogen keep(master match)
	replace publico = 0 if publico == .
}

noisily _log cuadro clear
noisily _log cuadro col, titulo("Institución") flex
noisily _log cuadro col, titulo("Presupuesto") fmt(%14.3fc) escala(1e9)
noisily _log cuadro col, titulo("Repartido (uso)") fmt(%14.3fc) escala(1e9)
local t_sum = 0
foreach k of local insts {
	noisily _log cuadro fila "`k'" "`ppto_`k''" "`tot_`k''"
	noisily _log cuadro gate, texto("Σ `k' = presupuesto") a(`tot_`k'') b(`ppto_`k'')
	local t_sum = `t_sum' + `ppto_`k''/`deflator'
}
noisily _log cuadro print, titulo("A. Presupuesto repartido por institución, `aniope'") unidad("miles de millones de pesos de `aniope'")

quietly {
	foreach c in bolsillo uso uso_h02 uso_h06 uso_micro web {
		summarize Salud_`c' [fw=factor], meanonly
		local T_`c' = r(sum)
	}
	summarize dif_uso, meanonly
	local d_inst = r(max)
	g double dif = abs(Salud_uso - Salud_uso_micro)
	summarize dif, meanonly
	local d_alg = r(max)
	replace dif = abs(Salud_web - Salud_`=cond("`reparto0'" == "uso", "uso", "bolsillo")')
	summarize dif, meanonly
	local d_web = r(max)
	summarize Salud_uso, meanonly
	local mayor = r(max)
	count if publico == 0 & Salud_uso != 0
	local mal = r(N)
	count if publico == 1 & Salud_uso <= 0
	local falta = r(N)
	count if publico == 0 & Salud_bolsillo > 0
	local control = r(N)
	count if publico == 0
	local fuera = r(N)
}
* Salud se guarda con el tipo de la sesión (c(type)); en float la precisión es de 6e-8, así que lo que la usa se compara a 1e-6. Las partidas son double *
noisily _log linea "Tipo numérico de la sesión: `c(type)'"
noisily _log gate, texto("Σ Salud (uso) = Σ presupuestos") a(`T_uso') b(`t_sum') tol(1e-6)
noisily _log gate, texto("Σ Salud: uso = bolsillo") a(`T_uso') b(`T_bolsillo') tol(1e-6)
noisily _log gate, texto("Por persona: Salud = Σ partidas") a(`mayor' + `d_inst') b(`mayor') unidad(mxn) tol(1e-6)
noisily _log gate, texto("Forma cerrada = por persona") a(`mayor' + `d_alg') b(`mayor') unidad(mxn) tol(1e-6)
noisily _log gate, texto("Cache del sitio = corrida") a(`mayor' + `d_web') b(`mayor') unidad(mxn) tol(1e-6)
noisily _log gate, texto("ISSSTE, mujeres de 65 y más, h = 0.2") a(`parte'*100) b(`espera'*100) unidad(pct)
noisily _log gate, texto("No se atendió en pública y recibe > 0") a(`mal') b(0) unidad(n)
noisily _log gate, texto("Se atendió en pública y recibe 0") a(`falta') b(0) unidad(n)
noisily _log gate, texto("Por derechohabiente: uso = bolsillo") a(`=("`pc_uso'" == "`pc_bolsillo'")') b(1) unidad(n)
noisily _log linea "Control negativo: con bolsillo reciben gasto `=strtrim(string(`control', "%12.0fc"))' de los `=strtrim(string(`fuera', "%12.0fc"))' registros sin atención pública"
noisily _log linea "Diferencias máximas en pesos: partidas `=string(`d_inst', "%9.1e")', forma cerrada `=string(`d_alg', "%9.1e")', cache `=string(`d_web', "%9.1e")'"
noisily _log linea "Registros con atención pública en `=`enigh' - 1' y mes desconocido (quedan fuera): `sinmes'"


** E. Proyección: perfil de PerfilesSim (§5) y trayectoria de FiscalGap (§5.2) **
if "$hasta" == "" {
	preserve
	quietly {
		use folioviv foliohog numren factor Salud using "${SIMROOT}/master/perfiles`aniope'.dta", clear
		summarize Salud [fw=factor], meanonly
		local tperfil = r(sum)
		if "`reparto0'" == "uso" {
			merge 1:1 folioviv foliohog numren using `acum', keepus(Salud_uso) nogen
			merge 1:1 folioviv foliohog numren using `publico', keepus(publico) nogen keep(master match)
			count if publico != 1 & Salud != 0
			local malperfil = r(N)
			g double difp = abs((Salud/`tperfil')/(Salud_uso/`T_uso') - 1)*100 if Salud_uso > 0
			summarize difp, meanonly
			local d_perfil = r(max)
		}
		* La fórmula de FiscalGap §5.2 (pesos de aniovp): base × beneficiarios × tendencia económica *
		use "${SIMROOT}/users/`base'/cache/REC_Salud.dta", clear
		tsset anio
		g double fg_`reparto0' = `t_sum' if anio == `aniope'
		replace fg_`reparto0' = L.fg_`reparto0'*(contribuyentes/L.contribuyentes)*(1 + scalar(tnSalud)/100) if anio > `aniope'
		rename (estimacion contribuyentes) (perfil_`reparto0' benef_`reparto0')
		g double total_`reparto0' = `tperfil'
		keep anio *_`reparto0'
		save `"`dirb'/prueba-salud-proyeccion-`reparto0'.dta"', replace
	}
	if "`reparto0'" == "uso" {
		noisily _log gate, texto("PerfilesSim: no se atendió y recibe > 0") a(`malperfil') b(0) unidad(n)
		noisily _log linea "Por persona, el perfil que se proyecta y el reparto de GastoPC difieren a lo más `=strtrim(string(`d_perfil', "%6.2f"))' %: PEF contra los % del PIB de SIM.do §5.1"
	}
	capture confirm file `"`dirb'/prueba-salud-proyeccion-`contra'.dta"'
	if _rc == 0 {
		quietly merge 1:1 anio using `"`dirb'/prueba-salud-proyeccion-`contra'.dta"', nogen
		noisily _log cuadro clear
		noisily _log cuadro col, titulo("Año") flex
		foreach v in fg benef {
			foreach c in bolsillo uso {
				noisily _log cuadro col, titulo("`=cond("`v'" == "fg", "Gasto", "Beneficiarios")' `c'") fmt(%14.3fc) escala(`=cond("`v'" == "fg", 1e9, 1e6)')
			}
			noisily _log cuadro col, titulo("Dif %") fmt(%7.3f)
		}
		noisily _log cuadro gate, texto("Perfil: Σ Salud, uso = bolsillo") a(`=total_uso[1]') b(`=total_bolsillo[1]')
		numlist "`aniope'/`=`aniope'+5'"
		foreach y in `r(numlist)' {
			local celdas ""
			foreach v in fg benef {
				foreach c in bolsillo uso {
					quietly summarize `v'_`c' if anio == `y', meanonly
					local `c' = r(sum)
				}
				local celdas `"`celdas' "`bolsillo'" "`uso'" "`=(`uso'/`bolsillo' - 1)*100'""'
				if "`v'" == "fg" & `y' == `aniope' noisily _log cuadro gate, texto("Gasto en salud `y': uso = bolsillo") a(`uso') b(`bolsillo')
			}
			noisily _log cuadro fila "`y'" `celdas'
		}
		noisily _log cuadro nota "Gasto = lo que proyecta FiscalGap; después de `aniope' crece con los beneficiarios y con la tendencia económica."
		noisily _log cuadro print, titulo("E. Gasto público en salud proyectado") unidad("miles de millones de pesos de `aniovalor'; millones de personas")
	}
	restore
}


** B. Reparto por decil, edad y sexo **
capture program drop _ps_cuadro
program define _ps_cuadro
	syntax varlist, TITulo(string) ROTulos(string asis)
	tempvar s
	capture confirm string variable sexo
	if _rc == 0 quietly g byte `s' = real(sexo)
	else quietly g byte `s' = sexo
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Grupo") flex
	foreach r of local rotulos {
		noisily _log cuadro col, titulo("`r'") fmt(%9.1f)
	}
	noisily _log cuadro col, titulo("% de la población") fmt(%9.1f)
	quietly summarize factor, meanonly
	local pob = r(sum)
	local i = 0
	foreach v of local varlist {
		local ++i
		quietly summarize `v' [fw=factor], meanonly
		local T`i' = r(sum)
	}
	local filas `""Decil I" "decil == 1" "Decil II" "decil == 2" "Decil III" "decil == 3" "Decil IV" "decil == 4" "Decil V" "decil == 5""'
	local filas `"`filas' "Decil VI" "decil == 6" "Decil VII" "decil == 7" "Decil VIII" "decil == 8" "Decil IX" "decil == 9" "Decil X" "decil == 10""'
	local filas `"`filas' "0 a 4 años" "edad < 5" "5 a 14 años" "inrange(edad, 5, 14)" "15 a 19 años" "inrange(edad, 15, 19)" "20 a 44 años" "inrange(edad, 20, 44)""'
	local filas `"`filas' "45 a 64 años" "inrange(edad, 45, 64)" "65 años y más" "edad >= 65" "0 a 17 años" "edad < 18" "18 a 64 años" "inrange(edad, 18, 64)""'
	local filas `"`filas' "Hombres" "`s' == 1" "Mujeres" "`s' == 2""'
	while `"`filas'"' != "" {
		gettoken nombre filas : filas
		gettoken cual filas : filas
		local celdas ""
		local i = 0
		foreach v of local varlist {
			local ++i
			quietly summarize `v' [fw=factor] if `cual', meanonly
			local celdas `"`celdas' "`=r(sum)/`T`i''*100'""'
		}
		quietly summarize factor if `cual', meanonly
		local sep = cond(inlist("`nombre'", "Decil I", "0 a 4 años", "0 a 17 años", "Hombres"), "sep", "")
		noisily _log cuadro fila "`nombre'" `celdas' "`=r(sum)/`pob'*100'", `sep'
	}
	noisily _log cuadro print, titulo("`titulo'") unidad("% del total")
end
noisily _ps_cuadro Salud_bolsillo Salud_uso Salud_uso_h02 Salud_uso_h06, titulo("B. Gasto público en salud (GastoPC), `aniope'") rotulos("bolsillo" "uso" "uso h=0.2" "uso h=0.6")

* Gini: el del motor (Gini.ado: per cápita por hogar, sin los hogares en cero) y el mismo con los hogares en cero *
capture program drop _ps_gini
program define _ps_gini, rclass
	syntax varname
	quietly Gini `varlist', hogar(folioviv foliohog) factor(factor)
	return scalar motor = real("`r(gini_`=substr("`varlist'", 1, 20)')'")
	preserve
	quietly {
		collapse (mean) y = `varlist' (max) factor, by(folioviv foliohog)
		count if y == 0
		return scalar ceros = r(N)/_N*100
		sort y folioviv foliohog
		g double w = sum(factor)
		g double a = factor*y*(w - factor/2)
		summarize a, meanonly
		local num = r(sum)
		summarize y [fw=factor], meanonly
		return scalar todos = 2*`num'/(w[_N]*r(sum)) - 1
	}
	restore
end
noisily _log cuadro clear
noisily _log cuadro col, titulo("Reparto") flex
noisily _log cuadro col, titulo("Gini del motor") fmt(%7.3f)
noisily _log cuadro col, titulo("Con hogares en cero") fmt(%7.3f)
noisily _log cuadro col, titulo("% de hogares en cero") fmt(%7.1f)
foreach c in bolsillo uso uso_h02 uso_h06 {
	_ps_gini Salud_`c'
	local g1 = r(motor)
	local g2 = r(todos)
	local g3 = r(ceros)
	noisily _log cuadro fila "`c'" "`g1'" "`g2'" "`g3'"
}
noisily _log cuadro nota "Gini.ado quita los hogares que no reciben nada; con uso son más, así que esa medida no refleja toda la concentración."
noisily _log cuadro print, titulo("B2. Gini del gasto público en salud por hogar")


** C. Cuenta NTA **
if "`reparto0'" == "uso" {
	quietly {
		use "${SIMROOT}/users/`base'/NTA/nta-persona.dta", clear
		merge 1:1 folioviv foliohog numren using "${SIMROOT}/master/`enigh'/households.dta", keepus(gas_pc_SaluT) keep(master match) nogen nolabel
		replace gas_pc_SaluT = 0 if gas_pc_SaluT == .
		summarize CpubSalud [fw=factor], meanonly
		local tnta = r(sum)
		Distribucion CpubSalud_bol, relativo(gas_pc_SaluT) macro(`tnta')
		merge 1:1 folioviv foliohog numren using `publico', nogen keep(master match)
		count if publico != 1 & CpubSalud != 0
		local mal = r(N)
	}
	noisily _ps_cuadro CpubSalud_bol CpubSalud, titulo("C. Consumo público en salud (NTA), `enigh'") rotulos("bolsillo" "uso")
	noisily _log gate, texto("NTA: no se atendió y recibe > 0") a(`mal') b(0) unidad(n)
	foreach v in CpubSalud_bol CpubSalud {
		_ps_gini `v'
		local g1 = r(motor)
		local g2 = r(todos)
		noisily _log linea "Gini `v': motor `=string(`g1', "%5.3f")'; con hogares en cero `=string(`g2', "%5.3f")'"
	}
}
noisily _log modulo "Fin de la prueba  ·  salud_reparto"
