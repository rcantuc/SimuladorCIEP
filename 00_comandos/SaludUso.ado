*! SaludUso v1.0 CIEP 26dic2026 — peso de cada persona en el gasto público en salud, según la institución donde se atendió
*
* Sintaxis:  SaludUso, ANIO(int) [H(#) MINreg(#)]
*
* Una sola implementación de la regla salud_reparto = uso (SIM.do §0.8; decisión de Ricardo, 25-dic-2026). Desde el 28-dic-2026 es el valor por
* omisión (decisión de Ricardo); bolsillo sigue como opción. La usan:
*   NTA.do §4.5        (consumo público en salud, CpubSalud),
*   GastoPC.ado §2.2   (benef_* de cada institución; §4 los multiplica por el presupuesto),
*   PerfilesSim.do §5  (Salud, el perfil que FiscalGap proyecta).
* Regla: los registros administrativos dicen cuánto va a cada edad y sexo; la ENIGH dice quién.
*   peso_i = S_k(edad, sexo) / Usuarios_k(edad, sexo)     (Σ peso × factor = 1; monto_i = Presupuesto_k × peso_i)
*   S_k    = (1 − h) × consultas_k / Σ consultas_k + h × días_k / Σ días_k
*   Usuarios_k = quienes se atendieron en la institución k en los últimos 12 meses (prob_anio y prob_mes desde septiembre del año anterior a la
*   encuesta). Dentro de cada grupo todos reciben lo mismo. Quien marcó más de una institución cuenta en cada una.
* Crea (o reemplaza) cuatro variables:
*   | Variable   | Institución                          | Usuarios en poblacion.dta                                             |
*   | uso_imss   | IMSS                                 | servmed_3                                                             |
*   | uso_issste | ISSSTE                               | servmed_5, servmed_6                                                  |
*   | uso_ssa    | Secretaría de Salud e IMSS-Bienestar | servmed_1, servmed_2, servmed_4 (y servmed_12, INSABI, en 2020 y 2022) |
*   | uso_pemdef | Pemex, Defensa y Marina              | servmed_7                                                             |
* Entradas: 05_scripts/salud-uso-2024.csv (días y consultas), 05_scripts/salud-costos-2024.csv (h), raw/ENIGH/<anio>/poblacion.dta.
* h se calcula con el IMSS: días × costo del día, contra consultas por tipo × su costo. h(#) o $salud_h la sustituyen (sensibilidad).
* Celdas chicas: dentro de cada sexo, el grupo de edad con menos registros se une al vecino con menos registros hasta que todos tengan minreg()
*   (100); si un sexo completo no llega, se unen los dos.
* Decisiones (Ricardo, 27-dic-2026):
*   - INSABI: en las ENIGH 2020 y 2022, servmed_12 se suma a Secretaría de Salud e IMSS-Bienestar. Si la encuesta no trae esa clave, no se usa.
*   - h del ISSSTE: es la del IMSS (0.4004), como en todas las instituciones. Con los días y consultas del ISSSTE saldría 0.4195; no se usa porque el
*     ISSSTE no publica consultas por tipo y habría que suponerle la mezcla del IMSS.
*   - Sin seguridad social (los afiliados propios de Secretaría de Salud e IMSS-Bienestar): quien no está afiliado al IMSS (inst_1), ISSSTE (inst_2),
*     ISSSTE estatal (inst_3), Pemex, Defensa o Marina (inst_4) ni a «otros» (inst_6; inst_5 en las encuestas sin inst_6). El conteo de
*     derechohabientes de GastoPC.ado §2.2.1 es otro: deja al ISSSTE estatal dentro de IMSS-Bienestar.
* Decisiones (Ricardo, 28-dic-2026):
*   - salud_reparto = uso es el valor por omisión de SIM.do §0.8. Las cinco bases de la banda de encuestas (vintage-aportaciones.do) se hacen con
*     el mismo reparto: el guion lee el valor de SIM.do.
* Supuestos y límites:
*   - Solo el ISSSTE publica consultas por edad y sexo. En las demás instituciones se usan sus consultas por afiliado (inst_2) de cada grupo × los
*     afiliados propios: inst_1 (IMSS), inst_4 (Pemex, Defensa y Marina) y sin seguridad social (Secretaría de Salud e IMSS-Bienestar).
*   - servmed_7 incluye DIF y otros servicios públicos, además de Pemex, Defensa y Marina.
*   - La ENIGH pregunta por la última vez que la persona tuvo un problema de salud, no por todas las veces que se atendió.
*   - Los registros son de 2024; con otra ENIGH se usan los mismos y se avisa con FLAG.
* Requiere en memoria: folioviv foliohog numren edad sexo factor inst_*. No cambia el orden de las observaciones.
* Devuelve r(h), r(h_issste) (la que saldría con los días y consultas del ISSSTE; informativa) y r(celdas), una fila por institución, sexo y edad.
program define SaludUso, rclass
	version 17
	syntax , ANIO(integer) [H(string) MINreg(integer 100)]
	if "`h'" == "" local h "$salud_h"
	if "`h'" == "" local h = .
	else confirm number `h'
	if `h' < . & (`h' < 0 | `h' > 1) {
		noisily _log aviso, tipo(IMPORTANTE) texto("SaludUso: h = `h' fuera de [0, 1]") ref("SaludUso.ado") rojo
		exit 198
	}
	if `anio' != 2024 noisily _log aviso, tipo(FLAG) texto("SaludUso: ENIGH `anio' con los registros de uso de 2024 (no hay de otro año)") ref("SaludUso.ado") rojo

	local salidas "uso_imss uso_issste uso_ssa uso_pemdef"
	tempvar orden u1 u2 u3 u4 a1 a2 a3 a4 celda sexon
	tempname celdas
	quietly {
		** 1 Usuarios de cada institución en los últimos 12 meses **
		tempfile usuarios
		preserve
		use folioviv foliohog numren servmed_* prob_anio prob_mes using "${SIMROOT}/raw/ENIGH/`anio'/poblacion.dta", clear
		destring servmed_* prob_anio prob_mes, replace force
		tempvar reciente
		g byte `reciente' = prob_anio == `anio' | (prob_anio == `anio' - 1 & inrange(prob_mes, 9, 12))
		capture confirm variable servmed_12
		local insabi = cond(_rc == 0, "| servmed_12 == 12", "")
		g byte `u1' = `reciente' & servmed_3 == 3
		g byte `u2' = `reciente' & (servmed_5 == 5 | servmed_6 == 6)
		g byte `u3' = `reciente' & (servmed_1 == 1 | servmed_2 == 2 | servmed_4 == 4 `insabi')
		g byte `u4' = `reciente' & servmed_7 == 7
		keep folioviv foliohog numren `u1' `u2' `u3' `u4'
		save `usuarios'
		restore
		g long `orden' = _n
		merge 1:1 folioviv foliohog numren using `usuarios', nogen keep(master match) nolabel nonotes noreport
		sort `orden'
		forvalues k = 1/4 {
			replace `u`k'' = 0 if `u`k'' == .
		}

		** 2 Afiliados (para repartir las consultas que solo publica el ISSSTE) **
		capture confirm variable inst_6
		local otros = cond(_rc == 0, `"inst_6 == "6""', `"inst_5 == "5""')
		g byte `a1' = inst_1 == "1"
		g byte `a2' = inst_2 == "2"
		g byte `a4' = inst_4 == "4"
		g byte `a3' = !(`a1' | `a2' | `a4' | inst_3 == "3" | `otros')

		** 3 Celdas de edad y sexo de los registros **
		capture confirm string variable sexo
		if _rc == 0 g byte `sexon' = real(sexo)
		else g byte `sexon' = sexo
		g byte `celda' = 1 + (edad >= 5) + (edad >= 15) + (edad >= 20) + (edad >= 45) + (edad >= 65) + 6*(`sexon' == 2) ///
			if edad < . & inlist(`sexon', 1, 2)

		** 4 Pesos **
		foreach v of local salidas {
			capture drop `v'
			g double `v' = 0
		}
		mata: _su_pesos("`u1' `u2' `u3' `u4'", "`a1' `a2' `a3' `a4'", "`celda'", "factor", "`salidas'", ///
			"${SIMROOT}/05_scripts/salud-uso-2024.csv", "${SIMROOT}/05_scripts/salud-costos-2024.csv", `h', `minreg', "`celdas'")
		label var uso_imss "Peso en el gasto en salud: se atendió en el IMSS"
		label var uso_issste "Peso en el gasto en salud: se atendió en el ISSSTE"
		label var uso_ssa "Peso en el gasto en salud: se atendió en Secretaría de Salud o IMSS-Bienestar"
		label var uso_pemdef "Peso en el gasto en salud: se atendió en Pemex, Defensa o Marina"
		matrix colnames `celdas' = institucion sexo edad registros usuarios afiliados dias consultas S grupo peso

		** 5 Cuadro y gates **
		tabstat `salidas' [fw=factor], stat(sum) save
		tempname suma
		matrix `suma' = r(StatTotal)
	}
	_log cuadro clear
	_log cuadro col, titulo("Institución") flex
	_log cuadro col, titulo("Registros") fmt(%9.0fc)
	_log cuadro col, titulo("Usuarios") fmt(%11.0fc)
	_log cuadro col, titulo("Celda menor") fmt(%11.0fc)
	_log cuadro col, titulo("Celdas") fmt(%6.0fc)
	_log cuadro col, titulo("Tras unir") fmt(%9.0fc)
	forvalues k = 1/4 {
		local rotulo : word `k' of "IMSS" "ISSSTE" "Secretaría de Salud e IMSS-Bienestar" "Pemex, Defensa y Marina"
		_log cuadro fila "`rotulo'" "`su_reg`k''" "`su_usu`k''" "`su_min`k''" "12" "`su_gru`k''"
		_log cuadro gate, texto("Σ pesos: `rotulo'") a(`suma'[1,`k']) b(1) unidad(factor)
	}
	_log cuadro nota "Personas que se atendieron en los últimos 12 meses. Celda = grupo de edad y sexo; las de menos de `minreg' registros se unen."
	_log cuadro nota "Parte del costo que es de hospital, h = `=strtrim(string(`su_h', "%6.4f"))'. Con los días y consultas del ISSSTE saldría `=strtrim(string(`su_h2', "%6.4f"))'."
	_log cuadro print, titulo("Salud por uso: usuarios de cada institución, ENIGH `anio'") ref("SaludUso.ado")
	return scalar h = `su_h'
	return scalar h_issste = `su_h2'
	return matrix celdas = `celdas'
end


mata:
// archivo «;» con líneas de comentario «#»: matriz de texto, encabezado incluido
string matrix _su_csv(string scalar archivo)
{
	string colvector L
	string matrix M
	string scalar s
	real scalar i, j, p, nc
	L = cat(archivo)
	L = select(L, (strtrim(L) :!= "") :& (substr(L, 1, 1) :!= "#"))
	nc = strlen(L[1]) - strlen(subinstr(L[1], ";", "")) + 1
	M = J(rows(L), nc, "")
	for (i = 1; i <= rows(L); i++) {
		s = L[i] + ";"
		for (j = 1; j <= nc; j++) {
			p = strpos(s, ";")
			if (p == 0) break
			M[i, j] = strtrim(substr(s, 1, p - 1))
			s = substr(s, p + 1, .)
		}
	}
	return(M)
}

// valor de una fila única; sin ella (o repetida) no se calcula
real scalar _su_dato(string matrix M, real colvector cual, real scalar col, string scalar que)
{
	real colvector f
	real scalar v
	f = selectindex(cual)
	v = (length(f) == 1 ? strtoreal(M[f[1], col]) : .)
	if (v >= .) {
		errprintf("SaludUso: falta o se repite %s en los archivos salud-*-2024.csv\n", que)
		exit(459)
	}
	return(v)
}

// une grupos de edad contiguos dentro de cada sexo hasta tener minreg registros; si un sexo no llega, une los dos
real colvector _su_grupos(real colvector n, real scalar minreg)
{
	real colvector g, ids, m, f
	real scalar s, i, j, a, b
	g = 1::12
	for (s = 0; s <= 1; s++) {
		while (1) {
			ids = uniqrows(g[|6*s + 1 \ 6*s + 6|])
			if (rows(ids) == 1) break
			m = J(rows(ids), 1, 0)
			for (i = 1; i <= rows(ids); i++) m[i] = sum(n :* (g :== ids[i]))
			if (min(m) >= minreg) break
			f = selectindex(m :== min(m))
			i = f[1]
			if (i == 1) j = 2
			else if (i == rows(ids)) j = i - 1
			else j = (m[i - 1] <= m[i + 1] ? i - 1 : i + 1)
			a = min((ids[i], ids[j]))
			b = max((ids[i], ids[j]))
			g = g + (a - b) :* (g :== b)
		}
	}
	if (sum(n[|1 \ 6|]) < minreg | sum(n[|7 \ 12|]) < minreg) g = J(12, 1, 1)
	return(g)
}

void _su_pesos(string scalar vu, string scalar va, string scalar vcelda, string scalar vfactor, string scalar vsal, string scalar freg,
	string scalar fcos, real scalar h0, real scalar minreg, string scalar mcel)
{
	string matrix R, C
	string rowvector inst, edades
	real matrix U, A, D, N, W, Af, Q, S, G, T, P, X
	real colvector celda, factor, ids, en
	real scalar k, a, s, c, i, h, dia, cons, ncons, dh
	string scalar sx

	inst = ("IMSS", "ISSSTE", "SSA_IMSSB", "PEMEX_DEF_MAR")
	edades = ("0-4", "5-14", "15-19", "20-44", "45-64", "65+")
	U = st_data(., tokens(vu))
	A = st_data(., tokens(va))
	celda = st_data(., vcelda)
	factor = st_data(., vfactor)

	// registros administrativos
	R = _su_csv(freg)
	D = Q = J(12, 4, 0)
	for (k = 1; k <= 4; k++) for (s = 1; s <= 2; s++) for (a = 1; a <= 6; a++) {
		sx = (s == 1 ? "H" : "M")
		c = 6*(s - 1) + a
		en = (R[., 1] :== inst[k]) :& (R[., 2] :== edades[a]) :& (R[., 3] :== sx)
		D[c, k] = _su_dato(R, en, 5, "dias " + inst[k] + " " + edades[a] + " " + sx)
		if (k == 2) Q[c, 2] = _su_dato(R, en, 6, "consultas ISSSTE " + edades[a] + " " + sx)
	}

	// h: parte del costo que es de hospital (IMSS)
	C = _su_csv(fcos)
	dia = _su_dato(C, C[., 1] :== "costo_dia_hospital", 2, "costo_dia_hospital")
	cons = _su_dato(C, C[., 1] :== "consultas_medicina_familiar", 2, "consultas_medicina_familiar") * _su_dato(C, C[., 1] :== "costo_medicina_familiar", 2, "costo_medicina_familiar") +
		_su_dato(C, C[., 1] :== "consultas_especialidad", 2, "consultas_especialidad") * _su_dato(C, C[., 1] :== "costo_especialidad_2n", 2, "costo_especialidad_2n") +
		_su_dato(C, C[., 1] :== "consultas_urgencias", 2, "consultas_urgencias") * _su_dato(C, C[., 1] :== "costo_urgencias_2n", 2, "costo_urgencias_2n") +
		_su_dato(C, C[., 1] :== "consultas_dental", 2, "consultas_dental") * _su_dato(C, C[., 1] :== "costo_dental", 2, "costo_dental")
	ncons = sum(strtoreal(select(C[., 2], substr(C[., 1], 1, 10) :== "consultas_")))
	h = (h0 < . ? h0 : sum(D[., 1])*dia/(sum(D[., 1])*dia + cons))
	dh = sum(D[., 2])*dia
	st_local("su_h", strofreal(h, "%21.0g"))
	st_local("su_h2", strofreal(dh/(dh + sum(Q[., 2])*cons/ncons), "%21.0g"))

	// registros, usuarios y afiliados por celda
	N = W = Af = J(12, 4, 0)
	for (c = 1; c <= 12; c++) {
		en = (celda :== c)
		N[c, .] = colsum(U :* en)
		W[c, .] = colsum(U :* en :* factor)
		Af[c, .] = colsum(A :* en :* factor)
	}

	// consultas por afiliado del ISSSTE × afiliados propios; perfil S
	for (k = 1; k <= 4; k++) if (k != 2) Q[., k] = Q[., 2] :/ Af[., 2] :* Af[., k]
	S = (1 - h) :* Q :/ colsum(Q) + h :* D :/ colsum(D)

	// celdas chicas y peso por persona
	G = T = J(12, 4, .)
	P = J(rows(U), 4, 0)
	X = J(0, 11, .)
	for (k = 1; k <= 4; k++) {
		G[., k] = _su_grupos(N[., k], minreg)
		ids = uniqrows(G[., k])
		for (i = 1; i <= rows(ids); i++) {
			en = (G[., k] :== ids[i])
			if (sum(W[., k] :* en) == 0) {
				errprintf("SaludUso: %s sin usuarios en la ENIGH\n", inst[k])
				exit(459)
			}
			T[selectindex(en), k] = J(sum(en), 1, sum(S[., k] :* en)/sum(W[., k] :* en))
		}
		for (c = 1; c <= 12; c++) P[., k] = P[., k] + (celda :== c) :* U[., k] :* T[c, k]
		X = X \ (J(12, 1, k), (J(6, 1, 1) \ J(6, 1, 2)), ((1::6) \ (1::6)), N[., k], W[., k], Af[., k], D[., k], Q[., k], S[., k], G[., k], T[., k])
		st_local("su_reg" + strofreal(k), strofreal(sum(N[., k]), "%12.0f"))
		st_local("su_usu" + strofreal(k), strofreal(sum(W[., k]), "%14.0f"))
		st_local("su_min" + strofreal(k), strofreal(min(N[., k]), "%12.0f"))
		st_local("su_gru" + strofreal(k), strofreal(rows(ids), "%12.0f"))
	}
	st_store(., tokens(vsal), P)
	st_matrix(mcel, X)
}
end
