*! prueba-deciles.do  v1.0 (libro27-cinco-cambios, 2026-12-24) — deciles, pesos por hogar y reparto por sexo de §7 y del ahorro neto
*
* Recalcula con PerfilDeVida.ado (el que esté primero en el adopath) y bootstrap(1), en un usuario aparte ($id = pruebadeciles: no toca
* users/ricardo/bootstraps), lo mismo que publica una corrida:
*   - las diez variables de SIM.do §7 sobre users/<base>/aportaciones.dta (que ya trae gastos.dta y Pensiones + Pensión_AM), con
*     `if <var> != 0`, como SIM.do §7;
*   - AhorroNeto = S_hh sobre users/<base>/NTA/nta-persona.dta + escol rural ingconpension de master/<anioenigh>/households.dta, sin if,
*     como 01_modulos/AhorroNeto.do;
* y escribe en $PD_CSV una fila por (variable, estadístico, decil): xhogar (<var><decil>), dis, inc, y los grupos GIV GVIIX GX GH GM, junto
* con el reparto por sexo y por grupos de deciles calculado con tabstat sobre la muestra completa (tab_*). Las comparaciones contra los
* valores esperados las hace prueba-deciles.sh. Globals: PD_BASE (usuario de la corrida, default ricardo), PD_CSV (salida).
local base = cond("$PD_BASE" != "", "$PD_BASE", "ricardo")
local ubase `"${SIMROOT}/users/`base'"'
scalar aniovp = 2027
scalar anioPE = 2027
scalar anioenigh = 2024
global id "pruebadeciles"
capture mkdir `"${SIMROOT}/users/$id"'
capture mkdir `"${SIMROOT}/users/$id/bootstraps"'
global nographs "nographs"
set seed 1111
tempname fh
file open `fh' using `"$PD_CSV"', write replace text
file write `fh' "variable,estadistico,decil,valor" _n
local deciles "I II III IV V VI VII VIII IX X Nac"

capture program drop _pd_escribe
program define _pd_escribe
	args fh k
	foreach d in I II III IV V VI VII VIII IX X Nac {
		foreach pre in "" dis inc {
			capture confirm scalar `pre'`k'`d'
			if _rc == 0 file write `fh' "`k',`=cond("`pre'" == "", "xhogar", "`pre'")',`d'," %21.0g (scalar(`pre'`k'`d')) _n
		}
	}
	foreach g in GIV GVIIX GX GH GM {
		capture confirm scalar `k'`g'
		if _rc == 0 file write `fh' "`k',`g',," %21.0g (scalar(`k'`g')) _n
	}
end

capture program drop _pd_tabstat
program define _pd_tabstat
	args fh k cond
	tempvar y
	quietly g double `y' = `k' `cond'
	quietly summarize `y' [fw=factor], meanonly
	local t = r(sum)
	foreach s in 1 2 {
		quietly summarize `y' [fw=factor] if sexo == `s', meanonly
		file write `fh' "`k',tab_`=cond(`s' == 1, "GH", "GM")',," %21.0g (r(sum)/`t'*100) _n
	}
	quietly summarize `y' [fw=factor] if decil <= 5, meanonly
	file write `fh' "`k',tab_GIV,," %21.0g (r(sum)/`t'*100) _n
	quietly summarize `y' [fw=factor] if decil > 5 & decil < 10, meanonly
	file write `fh' "`k',tab_GVIIX,," %21.0g (r(sum)/`t'*100) _n
	quietly summarize `y' [fw=factor] if decil == 10, meanonly
	file write `fh' "`k',tab_GX,," %21.0g (r(sum)/`t'*100) _n
end

** 1 Las diez variables de SIM.do §7 **
foreach k in AlTrabajo AlCapital AlConsumo Pensiones IngBasico Educacion Salud Transferencias ImpuestosAportaciones AportacionesNetas {
	use `"`ubase'/aportaciones.dta"', clear
	capture confirm numeric variable sexo
	if _rc != 0 destring sexo, replace
	noisily PerfilDeVida `k' if `k' != 0 [fw=factor], aniovp(2027) aniope(2027) nographs reboot title("") bootstrap(1)
	_pd_escribe `fh' `k'
	_pd_tabstat `fh' `k' "if `k' != 0"
}

** 2 Ahorro neto (01_modulos/AhorroNeto.do) **
use `"`ubase'/NTA/nta-persona.dta"', clear
g double AhorroNeto = S_hh
label var AhorroNeto "Ahorro neto de los hogares"
merge 1:1 (folioviv foliohog numren) using `"${SIMROOT}/master/2024/households.dta"', keepus(escol rural ingconpension) keep(master match) nogen nolabel
noisily PerfilDeVida AhorroNeto [fw=factor], aniope(2024) aniovp(2024) nographs reboot title("Ahorro neto") bootstrap(1)
_pd_escribe `fh' AhorroNeto
_pd_tabstat `fh' AhorroNeto ""
file close `fh'
noisily di "PRUEBA-DECILES escrito: $PD_CSV"
