*! ColaPareto v1.0 — cola de ingresos altos con una Pareto de forma α, en prueba (Households.do §9, cola_pareto; apagado)
*
* Sintaxis:  ColaPareto Y, ANCla(#) ALFa(#) ELAsticidad(#) GENerate(g) [UMBral(auto|p) TOPe(p|off) PIEzas(5) MAXpieza(0.001)]
*            ColaPareto Y, SOLOumbral [UMBral(auto|p)]
*
* 1. Umbral u, sobre el ingreso Y de la ENIGH sin ajustar. auto = el que minimiza la distancia de Kolmogorov-Smirnov entre la cola observada
*    (Y ≥ u, ponderada con factor) y la Pareto con el α de Hill de esa misma cola (Clauset, Shalizi y Newman 2009), entre los ingresos con al
*    menos 100 registros arriba y a lo más 10 % de las personas con Y > 0. Con un número p en (0, 1), el percentil p.
* 2. Debajo de u la brecha con cuentas nacionales se reparte como hoy: g_i = 1 + λ min(Y_i, Y_cap)^(ε−1). Arriba de u el ingreso es el de una
*    Pareto(x_min, α) con x_min = u × g(u): la cola empieza donde termina el cuerpo. λ sale de cerrar la celda:
*      Σ_cuerpo w Y (1 + λ min(Y, Y_cap)^(ε−1)) + N u (1 + λ min(u, Y_cap)^(ε−1)) α/(α−1) = ancla     (N = personas en la cola)
*    Si el cuerpo y la cola sin ajustar ya rebasan el ancla (λ ≤ 0), todo se escala con un solo factor, con FLAG.
* 3. Las personas de la cola conservan su orden. Quien ocupa los lugares [r1, r2) contados desde arriba recibe la media de la Pareto en ese
*    intervalo: x_min N^(1/α) (r2^b − r1^b) / (b (r2 − r1)), con b = 1 − 1/α. La suma de los intervalos es exacta.
* 4. El hogar de cada persona de la cola se parte en al menos piezas() pedazos y ninguno, salvo el de una sola persona, junta más de maxpieza()
*    del ancla. Cada pieza lleva a todo el hogar, con factor entero (Σ = factor original), las demás variables iguales y llave propia
*    (foliohog + "c" + pieza; _cola_llave.ado regresa la de la ENIGH).
* Crea g (g = 1 donde Y no es positivo). Requiere folioviv foliohog numren factor. Deja la base ordenada por la llave. Aborta con r(459) si
* la celda no cierra a 1e-9, si cambia el número de personas o si la llave se repite.
* Devuelve r(umbral) r(alfa_hill) r(ks) r(registros) r(personas) y, si aplica, r(lambda) r(xmin) r(uniforme) r(piezas) r(filas) r(dobles) r(max).
program define ColaPareto, rclass
	version 17.0
	syntax varname(numeric) [, ANCla(string) ALFa(string) ELAsticidad(real 1) GENerate(name) UMBral(string) TOPe(string) ///
		PIEzas(integer 5) MAXpieza(real 0.001) SOLOumbral]
	local Y "`varlist'"
	tempname u hill ks
	tempvar tiene cola

	** 1 Umbral **
	quietly g byte `tiene' = `Y' > 0 & `Y' < .
	scalar `u' = .
	if !inlist("`umbral'", "", "auto") {
		quietly _pctile `Y' [fw=factor] if `tiene', p(`=100*`umbral'')
		scalar `u' = r(r1)
	}
	mata: _cp_umbral("`Y'", "factor", "`tiene'", "`u'", "`hill'", "`ks'", 100, 0.10)
	quietly g byte `cola' = `tiene' & `Y' >= scalar(`u')
	quietly count if `cola'
	local ncola = r(N)
	quietly summarize factor if `cola', meanonly
	local Ncola = r(sum)
	return scalar umbral = scalar(`u')
	return scalar alfa_hill = scalar(`hill')
	return scalar ks = scalar(`ks')
	return scalar registros = `ncola'
	return scalar personas = `Ncola'
	if "`soloumbral'" != "" exit

	** 2 Cierre: λ y x_min **
	confirm number `ancla'
	confirm number `alfa'
	if `alfa' <= 1 {
		noisily _log aviso, tipo(IMPORTANTE) texto("ColaPareto: α = `alfa'; con α ≤ 1 la media de la cola no existe") ref("ColaPareto.ado") rojo
		exit 198
	}
	tempname ycap lambda xmin uni
	tempvar ymin R hid K pieza ini peso fmin ndcola
	scalar `ycap' = .
	if !inlist("`tope'", "", "off") {
		quietly _pctile `Y' [fw=factor] if `tiene', p(`=100*`tope'')
		scalar `ycap' = r(r1)
	}
	local nfilas = _N
	quietly {
		g double `ymin' = min(`Y', scalar(`ycap')) if `tiene'
		mata: _cp_cierre("`Y'", "factor", "`ymin'", "`tiene'", "`cola'", `ancla', `alfa', `elasticidad', "`u'", "`ycap'", "`lambda'", "`xmin'", "`uni'")
		summarize factor, meanonly
		local pob0 = r(sum)

		** 3 Lugar de cada persona de la cola, desde arriba **
		gsort -`cola' -`Y' folioviv foliohog numren
		g double `R' = sum(factor) - factor if `cola'

		** 4 Piezas por hogar **
		egen long `hid' = group(folioviv foliohog)
		egen double `fmin' = min(factor), by(`hid')
		count if `cola' & (factor != `fmin' | factor != round(factor))
		if r(N) {
			noisily _log aviso, tipo(IMPORTANTE) texto("ColaPareto: `r(N)' personas de la cola con un factor no entero o distinto del de su hogar") ref("ColaPareto.ado") rojo
			exit 459
		}
		preserve
		tempfile cortes cuantas
		mata: _cp_cortes("`R' factor `hid'", "`cola'", "`xmin'", `Ncola', `alfa', `maxpieza'*`ancla', `piezas', "`hid' `pieza' `ini' `peso' `K'")
		save `cortes'
		local npiezas = _N
		keep if `pieza' == 1
		keep `hid' `K'
		save `cuantas'
		restore
		egen long `ndcola' = total(`cola'), by(`hid')
		count if `cola' & `ndcola' > 1
		local dobles = r(N)
		merge m:1 `hid' using `cuantas', nogen keep(master match) nolabel nonotes noreport
		expand `K'
		bysort `hid' numren: g long `pieza' = _n
		merge m:1 `hid' `pieza' using `cortes', nogen keep(master match) keepusing(`ini' `peso') nolabel nonotes noreport
		g double `generate' = cond(scalar(`uni'), scalar(`xmin')/scalar(`u'), 1 + scalar(`lambda')*`ymin'^(`elasticidad' - 1)) if `tiene' & !`cola'
		local b = 1 - 1/`alfa'
		replace `generate' = scalar(`xmin')*`Ncola'^(1/`alfa')*((`R' + `ini' + `peso')^`b' - (`R' + `ini')^`b')/(`b'*`peso'*`Y') if `cola'
		replace `generate' = 1 if `generate' == .
		replace factor = `peso' if `peso' < .
		replace foliohog = foliohog + "c" + string(`pieza', "%04.0f") if `peso' < .
		sort folioviv foliohog numren
	}

	** 5 Comprobaciones: llave, personas y cierre **
	capture isid folioviv foliohog numren
	local rcllave = _rc
	quietly summarize factor, meanonly
	local pob1 = r(sum)
	mata: _cp_suma("`Y'", "`generate'", "factor", "`tiene'")
	if `rcllave' | `pob1' != `pob0' | reldif(`cp_suma', `ancla') > 1e-9 {
		noisily _log aviso, tipo(IMPORTANTE) texto("ColaPareto `Y': llave única rc = `rcllave'; personas `=strofreal(`pob0', "%14.0f")' → `=strofreal(`pob1', "%14.0f")'; cierre reldif `=strofreal(reldif(`cp_suma', `ancla'), "%8.1e")'") ref("ColaPareto.ado") rojo
		exit 459
	}
	tempvar ajustado
	quietly g double `ajustado' = `Y'*`generate' if `tiene'
	quietly summarize `ajustado', meanonly
	return scalar max = r(max)
	return scalar lambda = scalar(`lambda')
	return scalar xmin = scalar(`xmin')
	return scalar uniforme = scalar(`uni')
	return scalar piezas = `npiezas'
	return scalar filas = _N - `nfilas'
	return scalar dobles = `dobles'
	if scalar(`uni') noisily _log aviso, tipo(FLAG) texto("ColaPareto `Y': el cuerpo y la cola con α = `alfa' rebasan el ancla sin ajuste; un solo factor `=strofreal(scalar(`xmin')/scalar(`u'), "%6.4f")'") ref("ColaPareto.ado") rojo
	noisily _log linea "ColaPareto `Y': α = `alfa'; umbral ENIGH `=strtrim(string(scalar(`u')/1e6, "%9.3fc"))' → `=strtrim(string(scalar(`xmin')/1e6, "%9.3fc"))' millones; máximo `=strtrim(string(return(max)/1e6, "%12.1fc"))'"
	noisily _log linea "ColaPareto `Y': `ncola' registros, `=strtrim(string(`Ncola', "%12.0fc"))' personas; `npiezas' piezas de hogar, `=strtrim(string(return(filas), "%12.0fc"))' filas nuevas; `dobles' con otro de su hogar en la cola"
end

mata:
mata set matastrict on

// α de Hill (umbral dado, ln u = lu) y distancia KS de los ingresos distintos v[1..k], de mayor a menor
real rowvector _cp_ks(real colvector lv, real colvector W, real colvector L, real scalar k, real scalar lu)
{
	real scalar a
	real colvector F, S, P
	a = W[k] / (L[k] - W[k] * lu)
	F = exp(a * (lu :- lv[|1 \ k|]))
	S = W[|1 \ k|] / W[k]
	P = J(k, 1, 0)
	if (k > 1) P[|2 \ k|] = S[|1 \ k - 1|]
	return((a, max(abs(S - F) \ abs(P - F))))
}

void _cp_umbral(string scalar y, string scalar w, string scalar touse, string scalar su, string scalar sa, string scalar sk,
	real scalar nmin, real scalar pmax)
{
	real matrix D
	real colvector idx, lv, W, L
	real rowvector r
	real scalar n, m, k, u, mejor, a
	D = sort(st_data(., (y, w), touse), -1)
	n = rows(D)
	idx = selectindex((D[|1, 1 \ n - 1, 1|] :!= D[|2, 1 \ n, 1|]) \ 1)
	lv = ln(D[idx, 1])
	W = runningsum(D[., 2])[idx]
	L = runningsum(D[., 2] :* ln(D[., 1]))[idx]
	m = rows(idx)
	u = st_numscalar(su)
	mejor = .
	a = .
	if (u < .) {
		k = sum(D[idx, 1] :>= u)
		r = _cp_ks(lv, W, L, k, ln(u))
		a = r[1]
		mejor = r[2]
	}
	else {
		for (k = 2; k <= m; k++) {
			if (idx[k] < nmin) continue
			if (W[k] > pmax * W[m]) break
			r = _cp_ks(lv, W, L, k, lv[k])
			if (r[2] < mejor) {
				mejor = r[2]
				a = r[1]
				u = D[idx[k], 1]
			}
		}
	}
	st_numscalar(su, u)
	st_numscalar(sa, a)
	st_numscalar(sk, mejor)
}

void _cp_cierre(string scalar y, string scalar w, string scalar ymin, string scalar tiene, string scalar cola, real scalar A,
	real scalar alfa, real scalar eps, string scalar su, string scalar sycap, string scalar sl, string scalar sx, string scalar suni)
{
	real matrix D
	real colvector c, wy
	real scalar Sb, Se, N, u, uc, m, num, lam
	D = st_data(., (y, w, ymin, cola), tiene)
	c = selectindex(D[., 4] :== 0)
	wy = D[c, 2] :* D[c, 1]
	Sb = quadsum(wy)
	Se = quadsum(wy :* D[c, 3] :^ (eps - 1))
	N = quadsum(select(D[., 2], D[., 4]))
	u = st_numscalar(su)
	uc = min((u, st_numscalar(sycap)))
	m = alfa / (alfa - 1)
	num = A - Sb - N * u * m
	lam = num / (Se + N * u * uc ^ (eps - 1) * m)
	st_numscalar(sl, lam)
	st_numscalar(suni, num <= 0)
	st_numscalar(sx, (num <= 0 ? u * A / (Sb + N * u * m) : u * (1 + lam * uc ^ (eps - 1))))
}

// Cortes de cada hogar con alguien en la cola, en lugares contados desde el primero de la persona; reemplaza los datos en memoria
void _cp_cortes(string scalar vars, string scalar touse, string scalar sx, real scalar N, real scalar alfa, real scalar cap,
	real scalar piezas, string scalar nuevas)
{
	real matrix D, P, T
	real scalar i, k, n, w, off, r, s, b, C, nt
	D = st_data(., tokens(vars), touse)
	b = 1 - 1 / alfa
	C = st_numscalar(sx) * N ^ (1 / alfa) / b
	P = J(100000, 3, .)
	n = 0
	for (i = 1; i <= rows(D); i++) {
		w = D[i, 2]
		off = 0
		while (off < w) {
			if (n + piezas + 1 > rows(P)) P = P \ J(rows(P), 3, .)
			P[++n, .] = (D[i, 3], off, w)
			r = D[i, 1] + off
			s = floor((r ^ b + cap / C) ^ (1 / b) - r)
			off = off + (s < 1 ? 1 : s)
		}
		for (k = 1; k < piezas; k++) {
			s = floor(w * k / piezas)
			if (s > 0 & s < w) P[++n, .] = (D[i, 3], s, w)
		}
	}
	P = uniqrows(P[|1, 1 \ n, 3|])
	nt = rows(P)
	T = J(nt, 5, .)
	for (i = 1; i <= nt; i++) {
		T[i, 1] = P[i, 1]
		T[i, 2] = (i > 1 ? (P[i - 1, 1] == P[i, 1] ? T[i - 1, 2] + 1 : 1) : 1)
		T[i, 3] = P[i, 2]
		T[i, 4] = (i < nt ? (P[i + 1, 1] == P[i, 1] ? P[i + 1, 2] : P[i, 3]) : P[i, 3]) - P[i, 2]
	}
	for (i = nt; i >= 1; i--) T[i, 5] = (i < nt ? (T[i + 1, 1] == T[i, 1] ? T[i + 1, 5] : T[i, 2]) : T[i, 2])
	stata("clear")
	st_addobs(nt)
	(void) st_addvar(("long", "long", "double", "long", "long"), tokens(nuevas))
	st_store(., tokens(nuevas), T)
}

void _cp_suma(string scalar y, string scalar g, string scalar w, string scalar touse)
{
	real matrix D
	D = st_data(., (y, g, w), touse)
	st_local("cp_suma", strofreal(quadsum(D[., 1] :* D[., 2] :* D[., 3]), "%21.0g"))
}
end
