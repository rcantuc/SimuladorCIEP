******************************************
****                                  ****
****  COLA DE INGRESOS ALTOS, PRUEBA  ****
****                                  ****
******************************************
** §1 Propósito (procedencia: encargo de Ricardo, 25-dic-2026): diagnóstico de cola_pareto (Households.do §9, ColaPareto.ado). Estima α con el ISR de
**   personas físicas por rango del ITAN y mide el tope contra la Pareto. Solo imprime: no escribe archivos ni cambia escalares del motor.
** §2 Entradas: master/itan-isr-rangos.dta (AccesoITAN.ado; cuartos trimestres), master/<anioenigh>/households.dta con cola_y_mixto y cola_y_subor (Y sin
**   ajustar, solo con prueba_cola = on), matriz COLA_PF (Households.do §11.2: ITAN y obligación del motor por rango) y users/<id>/NTA/nta-persona.dta.
**   global cola_base "<ruta de otra nta-persona.dta>": la corrida de referencia. Con ella se siguen LOS MISMOS registros de la ENIGH en las dos corridas.
** §3 Procedimiento: 1 α con el ITAN; 2 umbral y α de la ENIGH; 3 medidas.
** Uso: SIM.do §3.3 lo llama con global prueba_cola "on".   run 01_modulos/ColaPareto.do [<anioenigh>]
local anio = cond("`1'" != "", "`1'", "2024")
noisily _log modulo "ColaPareto  ·  prueba de la cola de ingresos altos, `anio'  ·  cola_pareto = $cola_pareto en $cola_pareto_celda"
preserve

capture mata: mata drop _cola_tarifa()
mata:
// α que mejor ajusta ln R(> y) con la tarifa CF + t y en lugar de una tasa constante; malla de 0.001
void _cola_tarifa(string scalar piso, string scalar lnR, string scalar anio, real scalar a, real scalar umbral, real scalar cf, real scalar t)
{
	real matrix D
	real colvector e
	real scalar alfa, mejor, sse
	D = st_data(., (piso, lnR, anio))
	D = select(D, (D[., 3] :== a) :& (D[., 1] :>= umbral))
	mejor = .
	st_local("cola_tarifa", ".")
	for (alfa = 1.02; alfa <= 3; alfa = alfa + 0.001) {
		e = D[., 2] - (-alfa * ln(D[., 1]) + ln(cf :+ t * D[., 1] * alfa / (alfa - 1)))
		e = e :- mean(e)
		sse = quadcross(e, e)
		if (sse < mejor) {
			mejor = sse
			st_local("cola_tarifa", strofreal(alfa))
		}
	}
}
end


*************************************
**# 1. α con el ISR de Hacienda (ITAN)
*************************************
* Con tasa efectiva constante arriba de y, el ISR acumulado R(> y) es proporcional al ingreso acumulado: ln R(> y) = c + (1 − α) ln y *
quietly {
	use if trimestre == 4 & inlist(tipo, "pfae", "pfsae") using "${SIMROOT}/master/itan-isr-rangos.dta", clear
	g double piso = .
	local cortes "250 500 750 1000 5000 10000 20000 50000 100000 500000"
	local rangos `""250 ≤ 500" "500 ≤ 750" "750 ≤ 1,000" "1,000 ≤ 5,000" "5,000 ≤ 10,000" "10,000 ≤ 20,000" "20,000 ≤ 50,000" "50,000 ≤ 100,000" "100,000 ≤ 500,000" "Más de 500 mil""'
	forvalues k = 1/10 {
		replace piso = `: word `k' of `cortes''*1000 if rango == "`: word `k' of `rangos''"
	}
	keep if piso < .
	g double pfae = mdp if tipo == "pfae"
	g double pfsae = mdp if tipo == "pfsae"
	collapse (sum) pfae pfsae, by(anio piso)
	g double juntas = pfae + pfsae
	g double menos = -piso
	foreach b in juntas pfae pfsae {
		bysort anio (menos): g double R_`b' = sum(`b')
		g double ln_`b' = ln(R_`b')
	}
	g double ln_y = ln(piso)
	levelsof anio, local(anios)
}

** 1.1 α según el umbral **
capture program drop _cola_alfa
program define _cola_alfa, rclass
	args lnR umbral anio
	quietly count if anio == `anio' & piso >= `umbral'
	local n = r(N)
	quietly count if anio == `anio' & piso >= `umbral' & `lnR' < .
	return scalar alfa = .
	if r(N) < `n' | `n' < 2 exit
	quietly regress `lnR' ln_y if anio == `anio' & piso >= `umbral'
	return scalar alfa = 1 - _b[ln_y]
	return scalar r2 = e(r2)
end
noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") ancho(6)
foreach u in "1 millón" "5 millones" "10 millones" "20 millones" "50 millones" "R² 5 mill." {
	noisily _log cuadro col, titulo("`u'") fmt(%11.3f)
}
foreach a of local anios {
	local k = 0
	foreach u in 1e6 5e6 1e7 2e7 5e7 {
		local ++k
		_cola_alfa ln_juntas `u' `a'
		local a`k' = r(alfa)
		if `k' == 2 local r2 = r(r2)
	}
	noisily _log cuadro fila "`a'" "`a1'" "`a2'" "`a3'" "`a4'" "`a5'" "`r2'"
}
noisily _log cuadro print, titulo("α con el ISR acumulado arriba de cada umbral, personas físicas con y sin actividad empresarial") unidad("α = 1 − pendiente") nota("Mínimos cuadrados de ln R(> y) sobre ln y, con los pisos de rango del ITAN 4T; tasa efectiva constante arriba del umbral.")

noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") ancho(6)
foreach u in "Juntas" "Con act. emp." "Sin act. emp." {
	noisily _log cuadro col, titulo("`u'") fmt(%13.3f)
}
foreach a of local anios {
	local k = 0
	foreach b in juntas pfae pfsae {
		local ++k
		_cola_alfa ln_`b' 5e6 `a'
		local a`k' = r(alfa)
	}
	noisily _log cuadro fila "`a'" "`a1'" "`a2'" "`a3'"
}
noisily _log cuadro print, titulo("α arriba de 5 millones según el tipo de contribuyente") unidad("α = 1 − pendiente")

** 1.2 α entre pisos contiguos: si la cola es Pareto con tasa constante, no cambia **
noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") ancho(6)
foreach u in "1 a 5" "5 a 10" "10 a 20" "20 a 50" "50 a 100" "100 a 500" {
	noisily _log cuadro col, titulo("`u'") fmt(%10.3f)
}
foreach a of local anios {
	local k = 0
	foreach par in "1e6 5e6" "5e6 1e7" "1e7 2e7" "2e7 5e7" "5e7 1e8" "1e8 5e8" {
		local ++k
		gettoken y0 y1 : par
		forvalues j = 0/1 {
			quietly summarize ln_juntas if anio == `a' & piso == `y`j'', meanonly
			local l`j' = cond(r(N), r(mean), .)
		}
		local a`k' = 1 - (`l1' - `l0')/ln(`y1'/`y0')
	}
	noisily _log cuadro fila "`a'" "`a1'" "`a2'" "`a3'" "`a4'" "`a5'" "`a6'"
}
noisily _log cuadro print, titulo("α entre pisos contiguos del ITAN, millones de pesos declarados, con y sin actividad empresarial") unidad("α local")

** 1.3 Sensibilidad a la tasa constante **
* Con la tarifa estatutaria (Households.do §1.5, último renglón): R(> y) ∝ y^(−α) [CF − t LI + t y α/(α − 1)]. Si la tasa crece como y^δ, α = α_constante + δ *
local cf = ISR[11,3] - ISR[11,4]/100*ISR[11,1]
local tasa = ISR[11,4]/100
noisily _log cuadro clear
noisily _log cuadro col, titulo("Año") ancho(6)
foreach u in "Constante" "Tarifa ISR" "× 0.50" "× 0.75" "× 1.25" "× 1.50" "× 2.00" {
	noisily _log cuadro col, titulo("`u'") fmt(%10.3f)
}
foreach a of local anios {
	_cola_alfa ln_juntas 5e6 `a'
	local a0 = r(alfa)
	mata: _cola_tarifa("piso", "ln_juntas", "anio", `a', 5e6, `cf', `tasa')
	local k = 0
	foreach x in 0.5 0.75 1.25 1.5 2 {
		local ++k
		local a`k' = `a0' + ln(`x')/ln(100)
	}
	noisily _log cuadro fila "`a'" "`a0'" "`cola_tarifa'" "`a1'" "`a2'" "`a3'" "`a4'" "`a5'"
}
noisily _log cuadro print, titulo("α arriba de 5 millones según la tasa efectiva que se suponga") unidad("α") nota("× k: la tasa efectiva en 500 millones es k veces la de 5 millones, con cambio geométrico entre las dos; α se mueve ln(k)/ln(100).")


*************************************
**# 2. Umbral y α de la ENIGH
*************************************
quietly {
	use folioviv foliohog numren factor cola_y_mixto cola_y_subor ing_mixto ing_subor using "${SIMROOT}/master/`anio'/households.dta", clear
}
** 2.1 Umbral: mínima distancia KS y percentiles fijos, sobre el ingreso sin ajustar **
foreach v in mixto subor {
	quietly summarize factor if cola_y_`v' > 0 & cola_y_`v' < ., meanonly
	local pers = r(sum)
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Umbral") flex
	noisily _log cuadro col, titulo("Ingreso ENIGH") fmt(%13.0fc)
	noisily _log cuadro col, titulo("Registros") fmt(%9.0fc)
	noisily _log cuadro col, titulo("Personas") fmt(%11.0fc)
	noisily _log cuadro col, titulo("% de pers.") fmt(%10.3f)
	noisily _log cuadro col, titulo("α de Hill") fmt(%9.3f)
	noisily _log cuadro col, titulo("KS") fmt(%7.4f)
	foreach p in auto 0.9 0.95 0.99 0.995 0.999 {
		ColaPareto cola_y_`v', soloumbral umbral(`p')
		noisily _log cuadro fila "`=cond("`p'" == "auto", "Mínima distancia KS", "Percentil `=string(100*real("`p'"), "%5.1f")'")'" "`=r(umbral)'" "`=r(registros)'" "`=r(personas)'" "`=r(personas)/`pers'*100'" "`=r(alfa_hill)'" "`=r(ks)'"
	}
	noisily _log cuadro print, titulo("Umbral de la cola, ing_`v' de la ENIGH sin ajustar") unidad("MXN `anio'") nota("KS mínima entre los umbrales con 100 registros o más y a lo más 10 % de las personas con ingreso (Clauset, Shalizi y Newman).")
}

** 2.2 α del ingreso mixto ya ajustado, en el 1 % más alto **
if "$cola_pareto" == "off" {
	quietly summarize ing_mixto [fw=factor], meanonly
	local ancla = r(sum)
	quietly summarize cola_y_mixto [fw=factor], meanonly
	local brecha = `ancla' - r(sum)
	quietly _pctile cola_y_mixto [fw=factor] if cola_y_mixto > 0, p(99.9)
	local ycap = r(r1)
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("ε") ancho(8)
	foreach u in "Hill, con tope" "Hill, sin tope" "Media, con tope" "Media, sin tope" {
		noisily _log cuadro col, titulo("`u'") fmt(%15.3f)
	}
	foreach e in 1 1.35 1.45 1.55 1.65 {
		foreach t in con sin {
			tempvar x z
			quietly g double `x' = cond("`t'" == "con", min(cola_y_mixto, `ycap'), cola_y_mixto)^(`e' - 1) if cola_y_mixto > 0 & cola_y_mixto < .
			quietly g double `z' = cola_y_mixto*`x'
			quietly summarize `z' [fw=factor], meanonly
			quietly replace `z' = cola_y_mixto*(1 + `brecha'*`x'/r(sum))
			ColaPareto `z', soloumbral umbral(0.99)
			local h`t' = r(alfa_hill)
			quietly summarize `z' [fw=factor] if `z' >= r(umbral) & `z' < ., meanonly
			local m`t' = r(mean)
			quietly _pctile `z' [fw=factor] if `z' > 0, p(99)
			local m`t' = `m`t''/(`m`t'' - r(r1))
			drop `x' `z'
		}
		noisily _log cuadro fila "`e'" "`hcon'" "`hsin'" "`mcon'" "`msin'"
	}
	noisily _log cuadro print, titulo("α del ingreso mixto ajustado, 1 % más alto, según ε") unidad("α") nota("Hill: 1/media de ln(Y/u). Media: m/(m − u), con m la media arriba del percentil 99; tope en el percentil 99.9.")
}


*************************************
**# 3. Medidas
*************************************
** 3.1 ISR por rango: obligación del motor contra el ITAN (CUAD-3, Tabla 3b) **
quietly use folioviv foliohog numren factor rango_itan base_isr_pf ing_mixto ing_subor ingbrutotot using "${SIMROOT}/master/`anio'/households.dta", clear
local rangos `""0 a 250 mil" "250 a 500 mil" "500 a 750 mil" "750 mil a 1 millón" "1 a 5 millones" "5 a 10 millones" "10 a 20 millones" "20 a 50 millones" "50 a 100 millones" "100 a 500 millones" "Más de 500 millones""'
local si 0
local sm 0
foreach r in 1 4 5 6 7 8 9 10 11 {
	local si = `si' + COLA_PF[`r',1]
	local sm = `sm' + COLA_PF[`r',2]
}
local L1 0
noisily _log cuadro clear
noisily _log cuadro col, titulo("Rango declarado") flex
noisily _log cuadro col, titulo("ITAN") fmt(%9.3fc) escala(1e9)
noisily _log cuadro col, titulo("Motor") fmt(%10.3fc) escala(1e9)
noisily _log cuadro col, titulo("ITAN %") fmt(%7.1f)
noisily _log cuadro col, titulo("Motor %") fmt(%7.1f)
noisily _log cuadro col, titulo("Dif pp") fmt(%7.1f)
noisily _log cuadro col, titulo("Personas") fmt(%11.0fc)
noisily _log cuadro col, titulo("Filas") fmt(%8.0fc)
foreach r in 1 4 5 6 7 8 9 10 11 {
	local pi = COLA_PF[`r',1]/`si'*100
	local pm = COLA_PF[`r',2]/`sm'*100
	local L1 = `L1' + abs(`pm' - `pi')
	quietly summarize factor if rango_itan == `r', meanonly
	noisily _log cuadro fila "`: word `r' of `rangos''" "COLA_PF[`r',1]" "COLA_PF[`r',2]" "`pi'" "`pm'" "`pm' - `pi'" "`=r(sum)'" "`=r(N)'"
}
noisily _log cuadro print, titulo("ISR de personas físicas por rango: obligación del motor contra el ITAN 4T `anio'") unidad("MXN, miles de millones") nota("Sin los rangos 250 a 750 mil: el ITAN trae devoluciones netas. Es el estadístico de CUAD-3, Tabla 3b.")
noisily _log linea "MEDIDA L1 contra el ITAN = `=strtrim(string(`L1', "%9.2f"))' pp; más de 500 millones = `=strtrim(string(COLA_PF[11,2]/`sm'*100, "%9.2f"))' % (ITAN `=strtrim(string(COLA_PF[11,1]/`si'*100, "%9.2f"))' %)"

** 3.2 Gini del ingreso bruto y máximos **
noisily Gini ingbrutotot, hogar(folioviv foliohog) factor(factor)
noisily _log linea "MEDIDA Gini del ingreso bruto por hogar = `=strtrim(string(real("`r(gini_ingbrutotot)'"), "%9.4f"))'"
foreach v in ing_mixto ing_subor {
	quietly summarize `v' [fw=factor], meanonly
	local t = r(sum)
	quietly summarize `v', meanonly
	local mx = r(max)
	tempvar w
	quietly g double `w' = `v'*factor
	quietly summarize `w', meanonly
	noisily _log linea "MEDIDA `v': máximo por persona `=strtrim(string(`mx'/1e6, "%12.1fc"))' millones; la fila que más pesa, `=strtrim(string(r(max)/`t'*100, "%9.3f"))' % de la celda"
}

** 3.3 Ahorro neto de los hogares: los mismos registros en las dos corridas **
capture program drop _cola_nta
program define _cola_nta
	args ruta
	quietly {
		use folioviv foliohog numren factor sexo decil S_hh using `"`ruta'"', clear
		g str2 hog_enigh = cond(strpos(foliohog, "c"), substr(foliohog, 1, strpos(foliohog, "c") - 1), foliohog)
		g double S = S_hh*factor
	}
end
local actual `"${SIMROOT}/users/$id/NTA/nta-persona.dta"'
local base = cond("$cola_base" == "", `"`actual'"', "$cola_base")
quietly {
	_cola_nta `"`base'"'
	summarize S, meanonly
	local Tb = r(sum)
	summarize factor, meanonly
	local Pb = r(sum)
	gsort -S_hh folioviv foliohog numren
	summarize S in 1/10, meanonly
	local bp10 = r(sum)/`Tb'*100
	local bp1 = S[1]/`Tb'*100
	* «Más alto» = ahorro × factor, como en CUAD-3 §4.0 (nota del 25-dic-2026) *
	gsort -S folioviv foliohog numren
	g long lugar = _n
	summarize S in 1/10, meanonly
	local b10 = r(sum)/`Tb'*100
	local b1 = S[1]/`Tb'*100
	forvalues s = 1/2 {
		summarize S if real(string(sexo)) == `s', meanonly
		local bs`s' = r(sum)/`Tb'*100
	}
	forvalues d = 1/10 {
		summarize S if decil == `d', meanonly
		local bd`d' = r(sum)/`Tb'*100
	}
	collapse (sum) S_b=S w_b=factor (min) lugar, by(folioviv hog_enigh numren)
	tempfile ref
	save `ref'

	_cola_nta `"`actual'"'
	summarize S, meanonly
	local Ta = r(sum)
	summarize factor, meanonly
	local Pa = r(sum)
	local filas = _N
	gsort -S_hh folioviv foliohog numren
	summarize S in 1/10, meanonly
	local a10 = r(sum)/`Ta'*100
	local a1 = S[1]/`Ta'*100
	gsort -S folioviv foliohog numren
	summarize S in 1/10, meanonly
	local p10 = r(sum)/`Ta'*100
	local p1 = S[1]/`Ta'*100
	forvalues s = 1/2 {
		summarize S if real(string(sexo)) == `s', meanonly
		local as`s' = r(sum)/`Ta'*100
	}
	forvalues d = 1/10 {
		summarize S if decil == `d', meanonly
		local ad`d' = r(sum)/`Ta'*100
	}
	collapse (sum) S_a=S w_a=factor (count) filas=factor, by(folioviv hog_enigh numren)
	merge 1:1 folioviv hog_enigh numren using `ref', nogen
	count if S_a == . | S_b == . | w_a != w_b
	local malos = r(N)
	g double dif = abs(S_a - S_b)
	summarize dif, meanonly
	local difmax = r(max)
	gsort -S_a folioviv hog_enigh numren
	summarize S_a in 1/10, meanonly
	local e10 = r(sum)/`Ta'*100
	local e1 = S_a[1]/`Ta'*100
	sort lugar
	summarize S_a in 1/10, meanonly
	local m10 = r(sum)/`Ta'*100
	local m1 = S_a[1]/`Ta'*100
}
noisily _log linea "Referencia: `=cond("$cola_base" == "", "esta misma corrida", "$cola_base")'"
noisily _log cuadro clear
noisily _log cuadro col, titulo("Σ S_hh que explican") flex
noisily _log cuadro col, titulo("Referencia") fmt(%10.2f)
noisily _log cuadro col, titulo("Esta corrida") fmt(%12.2f)
noisily _log cuadro fila "Registro más alto de la referencia, el mismo en las dos" "`b1'" "`m1'"
noisily _log cuadro fila "Diez más altos de la referencia, los mismos en las dos" "`b10'" "`m10'"
noisily _log cuadro fila "Registro de la ENIGH más alto de cada corrida, con todas sus piezas" "`b1'" "`e1'"
noisily _log cuadro fila "Diez registros de la ENIGH más altos de cada corrida, con sus piezas" "`b10'" "`e10'"
noisily _log cuadro fila "Fila más alta de cada corrida" "`b1'" "`p1'"
noisily _log cuadro fila "Diez filas más altas de cada corrida" "`b10'" "`p10'"
noisily _log cuadro fila "Fila con más ahorro por persona" "`bp1'" "`a1'"
noisily _log cuadro fila "Diez filas con más ahorro por persona" "`bp10'" "`a10'"
noisily _log cuadro gate, texto("Σ S_hh, esta corrida = referencia") a(`Ta') b(`Tb')
noisily _log cuadro gate, texto("Personas, esta corrida = referencia") a(`Pa') b(`Pb') unidad(n)
noisily _log cuadro gate, texto("Registros con otro factor o sin pareja = 0") a(`malos') b(0) unidad(n)
noisily _log cuadro print, titulo("Ahorro neto de los hogares, concentración en pocos registros") unidad("% de Σ S_hh") nota("Más alto = ahorro por persona × factor. Una fila es un registro o, con Pareto, una de sus piezas.")
noisily _log linea "Filas de la cuenta por persona: `=strtrim(string(`filas', "%12.0fc"))'; Σ S_hh `=strtrim(string(`Ta'/1e9, "%12.3fc"))' bn; |Δ| máxima por registro `=strtrim(string(`difmax'/1e9, "%12.6fc"))' bn"

noisily _log cuadro clear
noisily _log cuadro col, titulo("Lugar") ancho(5)
noisily _log cuadro col, titulo("Registro de la ENIGH") flex
noisily _log cuadro col, titulo("Personas") fmt(%10.0fc)
noisily _log cuadro col, titulo("Piezas") fmt(%6.0fc)
noisily _log cuadro col, titulo("Referencia") fmt(%10.2f)
noisily _log cuadro col, titulo("Esta corrida") fmt(%12.2f)
forvalues i = 1/10 {
	noisily _log cuadro fila "`i'" "`=folioviv[`i']'-`=hog_enigh[`i']'-`=numren[`i']'" "w_b[`i']" "filas[`i']" "S_b[`i']/`Tb'*100" "S_a[`i']/`Ta'*100"
}
noisily _log cuadro print, titulo("Los diez registros más altos de la referencia, ahorro × factor") unidad("% de Σ S_hh")

noisily _log cuadro clear
noisily _log cuadro col, titulo("Grupo") flex
noisily _log cuadro col, titulo("Referencia") fmt(%10.2f)
noisily _log cuadro col, titulo("Esta corrida") fmt(%12.2f)
noisily _log cuadro col, titulo("Dif pp") fmt(%8.2f)
forvalues d = 1/10 {
	noisily _log cuadro fila "Decil `: word `d' of I II III IV V VI VII VIII IX X'" "`bd`d''" "`ad`d''" "`ad`d'' - `bd`d''"
}
noisily _log cuadro fila "Hombres" "`bs1'" "`as1'" "`as1' - `bs1'", sep
noisily _log cuadro fila "Mujeres" "`bs2'" "`as2'" "`as2' - `bs2'"
noisily _log cuadro print, titulo("Ahorro neto de los hogares por decil y por sexo; cada corrida con sus deciles") unidad("% de Σ S_hh")

** 3.4 Llave y personas en las bases que siguen **
quietly use folioviv foliohog numren factor using "${SIMROOT}/master/`anio'/households.dta", clear
capture isid folioviv foliohog numren
noisily _log linea "households.dta: llave única `=cond(_rc == 0, "sí", "NO")', `=strtrim(string(_N, "%12.0fc"))' filas"
capture confirm file "${SIMROOT}/master/perfiles`=anioPE'.dta"
if _rc == 0 {
	quietly use folioviv foliohog numren factor using "${SIMROOT}/master/perfiles`=anioPE'.dta", clear
	quietly summarize factor, meanonly
	noisily _log linea "perfiles`=anioPE'.dta: `=strtrim(string(r(sum), "%14.0fc"))' personas tras redondear el factor al año de política"
}
restore
noisily _log aviso, tipo(Salida) texto("ColaPareto: fin de la prueba; solo imprimió")
