*! PensionNTA v1.0 — τ⁺ público en efectivo por persona: pensiones contributivas, Pensión del Bienestar y programas, ajustados a cuentas nacionales
*
* Sintaxis:  PensionNTA, ANIO(int) [PENSiones(#) PENBienestar(#) TAUpub(#) TAUCash(PEF|ENIGH) ANCLATau(on|off) PROG(varname)]
*
* Una sola implementación de la regla de NTA.do §4.7 (sesión libro27-cinco-cambios, entregable 1). La usan:
*   NTA.do §4.7            (cuenta NTA; le pasa las macros del año que ya cargó en §1 y nta_prog_raw de §2.1),
*   Households.do §12      (el ingreso que ordena los deciles: ingconpension = ingbrutotot + TpubPens + TpubPAM),
*   DecilPrevio.do         (el decil que lee Expenditure.do antes de que Households.do lo recalcule).
* Regla (NTA.do header §3, «τ⁺ público»; nta_tauCash, nta_anclaTau):
*   TpubPens = Pensiones del PEF del año (r(Pensiones), PEF by(divCIEP)) ∝ ing_jubila de los jubilados (jubilado == 1),
*   TpubPAM  = Pensión del Bienestar del PEF (r(Pension_AM)) ∝ ing_PAM;   con taucash(ENIGH): ing_jubila e ing_PAM observados,
*   TpubProg = ing_benef + programas P101-P103/P106-P108 de raw/ENIGH/<anio>/ingresos.dta (× 4, como NTA.do §2.1). Las ENIGH 2014, 2016
*              y 2018 no traen esas claves (valen 0): sus programas van en P042-P048, dentro de ing_benef. En ellas ing_PAM sale de P044-P045,
*              que ing_benef también incluye, y se resta para no contar dos veces la pensión de adultos mayores: max(ing_benef − ing_PAM, 0),
*   y con anclatau(on) los tres × UN factor global fTau = (D.62 + D.759 de S.14, escalar TauPubS14 de SCN) / Σ (TpubPens + TpubPAM + TpubProg).
*   Sin TauPubS14 (SCN sin CSI_115) el ancla no aplica: fTau = . y los tres quedan PEF/ENIGH, como NTA.do §1 con nta_anclaTau = off.
* Lo que no le pasan lo carga igual que NTA.do §1 y §2 (PEF y SCN del año; ingresos.dta), sin cambiar los datos, el orden de las
* observaciones, los escalares, las matrices ni los globals de quien la llama. Crea (o reemplaza) TpubPens, TpubPAM y TpubProg.
* Devuelve r(fTau), r(TpubEf_pre) (Σ antes del ancla), r(Pensiones), r(PenBienestar), r(TauPubS14) y r(anclaTau) (el que aplicó).
* Requiere en memoria: folioviv foliohog numren factor ing_jubila jubilado ing_PAM ing_benef (los que falten valen 0).
program define PensionNTA, rclass
	version 13.1
	syntax , ANIO(integer) [PENSiones(string) PENBienestar(string) TAUpub(string) TAUCash(string) ANCLATau(string) PROG(varname numeric)]

	if "`taucash'" == "" local taucash = cond("$nta_tauCash" != "", "$nta_tauCash", "PEF")
	if "`anclatau'" == "" local anclatau = cond("$nta_anclaTau" != "", "$nta_anclaTau", "on")
	if !inlist("`taucash'", "PEF", "ENIGH") | !inlist("`anclatau'", "on", "off") {
		noisily _log aviso, tipo(IMPORTANTE) texto(`"PensionNTA: taucash = "`taucash'" (PEF | ENIGH), anclatau = "`anclatau'" (on | off)"') ref("NTA.do §4.7") rojo
		exit 198
	}

	** 1 Macros del año que no vienen: como NTA.do §1, sin dejar rastro en la sesión **
	if ("`taucash'" == "PEF" & ("`pensiones'" == "" | "`penbienestar'" == "")) | ("`anclatau'" == "on" & "`taupub'" == "") {
		mata: _pnta_snap()
		preserve
		if "`taucash'" == "PEF" & ("`pensiones'" == "" | "`penbienestar'" == "") {
			quietly PEF, anio(`anio') by(divCIEP) min(0) nographs
			if "`pensiones'" == "" local pensiones = r(Pensiones)
			if "`penbienestar'" == "" local penbienestar = r(Pension_AM)
		}
		if "`anclatau'" == "on" & "`taupub'" == "" {
			quietly SCN, anio(`anio') nographs
			capture confirm scalar TauPubS14
			if _rc == 0 local taupub = scalar(TauPubS14)
			else local taupub = .
		}
		restore
		mata: _pnta_restore()
	}
	if "`taupub'" == "" local taupub = .
	if `taupub' >= . local anclatau "off"

	** 2 Variables de la regla (missing = 0, como NTA.do §2.4) **
	tempvar orden jubpub pam benef prog0
	quietly {
		g long `orden' = _n
		foreach v in ing_jubila ing_PAM ing_benef jubilado {
			capture confirm variable `v'
			if _rc != 0 {
				tempvar f_`v'
				g double `f_`v'' = 0
				local v_`v' "`f_`v''"
			}
			else local v_`v' "`v'"
		}
		g double `jubpub' = cond(`v_jubilado' == 1 & `v_ing_jubila' < ., `v_ing_jubila', 0)
		g double `pam' = cond(`v_ing_PAM' < ., `v_ing_PAM', 0)
		g double `benef' = cond(`v_ing_benef' < ., `v_ing_benef', 0)
		* Antes de 2020 Households.do toma la pensión de adultos mayores de P044-P045 (ing_PAM), que ing_benef (P042-P048) ya incluye: se resta *
		if `anio' < 2020 replace `benef' = max(`benef' - `pam', 0)
		if "`prog'" != "" g double `prog0' = cond(`prog' < ., `prog', 0)
		else {
			* 2.1 Programas no leídos por Households.do (P101-P103, P106-P108), del trimestre al año, como NTA.do §2.1 *
			*   Qué hace: ing_tri viene en pesos por trimestre; por 4 da el año, como las ing_* de Households.do §2.
			*   Por qué: antes multiplicaba por 4.3333, que es el número de semanas de un mes.
			*   Cuándo cambió y quién lo aprobó: 30-dic-2026; decisión de Ricardo Cantú del 29-dic-2026.
			*   Dónde se usa: en TpubProg, cuando quien llama no pasa prog(): Households.do §12 y DecilPrevio.do. *
			tempfile tprog
			preserve
			use folioviv foliohog numren clave ing_tri using "${SIMROOT}/raw/ENIGH/`anio'/ingresos.dta", clear
			keep if inlist(clave, "P101", "P102", "P103", "P106", "P107", "P108")
			local nprog = _N
			if `nprog' > 0 {
				replace numren = "01" if numren == ""
				g double `prog0' = ing_tri*4
				collapse (sum) `prog0', by(folioviv foliohog numren)
				save `tprog'
			}
			restore
			if `nprog' > 0 {
				merge 1:1 folioviv foliohog numren using `tprog', nogen keep(master match) keepusing(`prog0') nolabel nonotes noreport
				replace `prog0' = 0 if `prog0' == .
				sort `orden'
			}
			else {
				* ENIGH 2014, 2016 y 2018: esas claves no existen; los programas vienen en P042-P048, ya dentro de ing_benef *
				g double `prog0' = 0
				noisily _log aviso, tipo(Nota) texto("PensionNTA: la ENIGH `anio' no trae P101-P103 ni P106-P108; los programas van en ing_benef") ref("PensionNTA.ado")
			}
		}

		** 3 τ⁺ público en efectivo (NTA.do §4.7) **
		capture drop TpubPens
		capture drop TpubPAM
		capture drop TpubProg
		if "`taucash'" == "PEF" {
			Distribucion TpubPens, relativo(`jubpub') macro(`pensiones')
			Distribucion TpubPAM, relativo(`pam') macro(`penbienestar')
		}
		else {
			g double TpubPens = `jubpub'
			g double TpubPAM = `pam'
		}
		g double TpubProg = `benef' + `prog0'
		tabstat TpubPens TpubPAM TpubProg [fw=factor], stat(sum) save
		local TpubEf_pre = r(StatTotal)[1,1] + r(StatTotal)[1,2] + r(StatTotal)[1,3]
		local fTau = cond(`taupub' != ., `taupub'/`TpubEf_pre', .)
		if "`anclatau'" == "on" {
			foreach v in TpubPens TpubPAM TpubProg {
				replace `v' = `v'*`fTau'
			}
		}
		label var TpubPens "τ⁺ efectivo: pensiones contributivas (`taucash'; ancla D.62+D.759 `anclatau')"
		label var TpubPAM "τ⁺ efectivo: Pensión Bienestar (`taucash'; ancla D.62+D.759 `anclatau')"
		label var TpubProg "τ⁺ efectivo: becas y programas (ENIGH: ing_benef + P101-P103/P106-P108; ancla D.62+D.759 `anclatau')"
		sort `orden'
	}
	return scalar fTau = `fTau'
	return scalar TpubEf_pre = `TpubEf_pre'
	if "`taucash'" != "PEF" | "`pensiones'" == "" local pensiones = .
	if "`taucash'" != "PEF" | "`penbienestar'" == "" local penbienestar = .
	return scalar Pensiones = `pensiones'
	return scalar PenBienestar = `penbienestar'
	return scalar TauPubS14 = `taupub'
	return local anclaTau "`anclatau'"
end

mata:
// Foto de los globals, escalares y matrices de la sesión antes de cargar PEF/SCN, y su restauración exacta
void _pnta_snap()
{
	external string colvector _PNTA_gn, _PNTA_gv, _PNTA_nn, _PNTA_sn, _PNTA_sv, _PNTA_mn
	external real colvector _PNTA_nv
	external pointer(real matrix) colvector _PNTA_mv
	external pointer(string matrix) colvector _PNTA_mr, _PNTA_mc
	real scalar i
	_PNTA_gn = st_dir("global", "macro", "*")
	_PNTA_gv = J(rows(_PNTA_gn), 1, "")
	for (i = 1; i <= rows(_PNTA_gn); i++) _PNTA_gv[i] = st_global(_PNTA_gn[i])
	_PNTA_nn = st_dir("global", "numscalar", "*")
	_PNTA_nv = J(rows(_PNTA_nn), 1, .)
	for (i = 1; i <= rows(_PNTA_nn); i++) _PNTA_nv[i] = st_numscalar(_PNTA_nn[i])
	_PNTA_sn = st_dir("global", "strscalar", "*")
	_PNTA_sv = J(rows(_PNTA_sn), 1, "")
	for (i = 1; i <= rows(_PNTA_sn); i++) _PNTA_sv[i] = st_strscalar(_PNTA_sn[i])
	_PNTA_mn = st_dir("global", "matrix", "*")
	_PNTA_mv = J(rows(_PNTA_mn), 1, NULL)
	_PNTA_mr = J(rows(_PNTA_mn), 1, NULL)
	_PNTA_mc = J(rows(_PNTA_mn), 1, NULL)
	for (i = 1; i <= rows(_PNTA_mn); i++) {
		_PNTA_mv[i] = &(st_matrix(_PNTA_mn[i]))
		_PNTA_mr[i] = &(st_matrixrowstripe(_PNTA_mn[i]))
		_PNTA_mc[i] = &(st_matrixcolstripe(_PNTA_mn[i]))
	}
}

void _pnta_restore()
{
	external string colvector _PNTA_gn, _PNTA_gv, _PNTA_nn, _PNTA_sn, _PNTA_sv, _PNTA_mn
	external real colvector _PNTA_nv
	external pointer(real matrix) colvector _PNTA_mv
	external pointer(string matrix) colvector _PNTA_mr, _PNTA_mc
	string colvector now
	real scalar i
	now = st_dir("global", "macro", "*")
	for (i = 1; i <= rows(now); i++) if (!anyof(_PNTA_gn, now[i])) st_global(now[i], "")
	for (i = 1; i <= rows(_PNTA_gn); i++) st_global(_PNTA_gn[i], _PNTA_gv[i])
	now = st_dir("global", "numscalar", "*")
	for (i = 1; i <= rows(now); i++) if (!anyof(_PNTA_nn, now[i])) st_numscalar(now[i], J(0, 0, .))
	for (i = 1; i <= rows(_PNTA_nn); i++) st_numscalar(_PNTA_nn[i], _PNTA_nv[i])
	now = st_dir("global", "strscalar", "*")
	for (i = 1; i <= rows(now); i++) if (!anyof(_PNTA_sn, now[i])) st_strscalar(now[i], J(0, 0, ""))
	for (i = 1; i <= rows(_PNTA_sn); i++) st_strscalar(_PNTA_sn[i], _PNTA_sv[i])
	now = st_dir("global", "matrix", "*")
	for (i = 1; i <= rows(now); i++) if (!anyof(_PNTA_mn, now[i])) st_matrix(now[i], J(0, 0, .))
	for (i = 1; i <= rows(_PNTA_mn); i++) {
		st_matrix(_PNTA_mn[i], *_PNTA_mv[i])
		st_matrixrowstripe(_PNTA_mn[i], *_PNTA_mr[i])
		st_matrixcolstripe(_PNTA_mn[i], *_PNTA_mc[i])
	}
	_PNTA_gn = _PNTA_gv = _PNTA_nn = _PNTA_sn = _PNTA_sv = _PNTA_mn = J(0, 1, "")
	_PNTA_nv = J(0, 1, .)
	_PNTA_mv = J(0, 1, NULL)
	_PNTA_mr = _PNTA_mc = J(0, 1, NULL)
}
end
