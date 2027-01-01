*****************************************************************
***                                                           ***
***    Cuotas del IMSS: la Ley del Seguro Social, por año     ***
***                                                           ***
*****************************************************************
**
** Qué hace: define en un solo lugar lo que la ley cobra por el IMSS en un año dado, y la rutina que lo aplica persona por persona. Son siete
**   renglones, los del formulario del sitio, y tres que pagan: patrón (P), trabajador (T) y Gobierno Federal (F).
** Uso: run CSS_IMSS_Ley.do <año>     matrices de la ley de ese año y la rutina
**      run CSS_IMSS_Ley.do rutina    solo la rutina: en el sitio, las matrices vienen de master/isr-cocientes.do
** Qué significan los valores:
**   LSSPct   seis renglones por P, T y F: lo que la ley fija como porcentaje del salario base de cotización.
**   LSSPar   lo que no es porcentaje del salario. Columnas: 1, cuota fija del patrón en enfermedad y maternidad, % de la UMA; 2 y 3, patrón y
**            trabajador, % de lo que pase de la columna 4; 4, ese límite, en UMA; 5, cuota social de salud, pesos de julio de 1997 por día;
**            6, cuota social de retiro, % de la UMA; 7, hasta cuántas UMA se paga la cuota social de retiro.
**   LSSRango un renglón por rango de salario. Columnas: desde y hasta, en UMA; cuota patronal de cesantía y vejez, % del salario; cuota social
**            de retiro, pesos de diciembre de 2022 por día. El primer renglón es quien gana un salario mínimo.
** Por qué está aquí: las tasas estaban escritas en Households.do §6 y otra vez en SIM.do §4.4, y las fórmulas, en Households.do y en ISR_Mod.do.
** Cuándo cambió y quién lo aprobó: 1-ene-2027; orden de Ricardo Cantú del 28-dic-2026, aplicar la ley de seguridad social como está escrita.
** Dónde se usa: Households.do §6 (ley del año de la encuesta), PerfilesSim.do §5 e ISR_Mod.do §6.1 (ley del año del Paquete).
args lss_anio

if "`lss_anio'" != "rutina" {
	confirm integer number `lss_anio'

	*                P		T		F
	matrix LSSPct = (5.42,		0.44,		3.21	\	/// 1
			1.05,		0.37,		0.08	\	/// 2
			1.75,		0.63,		0.13	\	/// 3
			1.83,		0,		0	\	/// 4
			1.00,		0,		0	\	/// 5
			2.00,		1.12,		1.49	)	//  6

	matrix LSSPar = (0, 0, 0, 3, 0, 6.55, 15)
	matrix LSSRango = (0, ., 3.15, 0)
}

* _cuotas_imss: las cuotas de cada persona, en pesos al año. Crea <nombre>P, <nombre>T y <nombre>F para cada uno de los siete nombres.
*   Opciones:
*     base y dias      variables: salario base de cotización por día, con piso y tope, y días cotizados.
*     aplica y federal variables 0/1: a quién se le cobran P y T, y por quién paga el Gobierno Federal.
*     uma y smg        la UMA y el salario mínimo diarios, en los mismos pesos que la base.
*     isalud, iretiro  cuántos pesos de la base vale hoy un peso de la cuota social de salud (1997) y uno de la de retiro (dic-2022).
*     ley              prefijo de las matrices: LSS, o ISRVigLSS en ISR_Mod.do.
*     pedidas, vigentes  matrices de 7 × 3, solo en el sitio. Cada cuota de la ley se multiplica por tasa pedida / tasa vigente. Sin cambios, la
*                      razón es 1 y da lo mismo que la ley. Si la vigente es cero, lo pedido se cobra como porcentaje del salario; en la cuota
*                      social, como porcentaje de la UMA.
*   Cómo se asigna el rango: quien gana un salario mínimo va en el primer renglón aunque valga más de dos UMA; los demás, en el que les toca en
*     UMA. Con un salario mínimo de 2.29 UMA, los dos rangos siguientes quedan vacíos.
capture program drop _cuotas_imss
program define _cuotas_imss
	syntax namelist(min=7 max=7), base(varname) dias(varname) aplica(varname) federal(varname) uma(real) smg(real) isalud(real) iretiro(real) ///
		[ley(name) pedidas(name) vigentes(name)]
	if "`ley'" == "" local ley "LSS"
	tempvar veces ceav social exced
	quietly {
		g double `veces' = `base'/`uma'
		g double `ceav' = `ley'Rango[1,3]
		g double `social' = `ley'Rango[1,4]
		forvalues r = 2/`=rowsof(`ley'Rango)' {
			foreach q in 3 4 {
				local v = cond(`q' == 3, "`ceav'", "`social'")
				replace `v' = `ley'Rango[`r',`q'] if `base' > `smg'*(1 + 1e-9) & `veces' > `ley'Rango[`r',1] & `veces' <= `ley'Rango[`r',2]
			}
		}
		g double `exced' = max(`base' - `ley'Par[1,4]*`uma', 0)

		local j = 0
		foreach k of local namelist {
			local ++j
			local c = 0
			foreach q in P T F {
				local ++c
				local quien = cond("`q'" == "F", "`federal'", "`aplica'")
				if `j' <= 6 g double `k'`q' = `base'*`ley'Pct[`j',`c']/100*`dias' if `quien'
				else g double `k'`q' = 0 if `quien'
				if `j' == 1 & "`q'" == "P" replace `k'`q' = `k'`q' + (`ley'Par[1,1]/100*`uma' + `ley'Par[1,2]/100*`exced')*`dias' if `quien'
				if `j' == 1 & "`q'" == "T" replace `k'`q' = `k'`q' + `ley'Par[1,3]/100*`exced'*`dias' if `quien'
				if `j' == 1 & "`q'" == "F" replace `k'`q' = `k'`q' + `ley'Par[1,5]*`isalud'*`dias' if `quien' & `base' > 0
				if `j' == 6 & "`q'" == "P" replace `k'`q' = `k'`q' + `base'*`ceav'/100*`dias' if `quien'
				if `j' == 7 & "`q'" == "F" replace `k'`q' = (`social'*`iretiro' + `ley'Par[1,6]/100*`uma')*`dias' if `quien' & `base' > 0 & `veces' <= `ley'Par[1,7]
				if "`pedidas'" != "" {
					if `vigentes'[`j',`c'] > 0 replace `k'`q' = `k'`q'*(`pedidas'[`j',`c']/`vigentes'[`j',`c'])
					else if `j' <= 6 replace `k'`q' = `k'`q' + `base'*`pedidas'[`j',`c']/100*`dias' if `quien'
					else replace `k'`q' = `k'`q' + `pedidas'[`j',`c']/100*`uma'*`dias' if `quien' & `base' > 0 & `veces' <= `ley'Par[1,7]
				}
			}
		}
	}
end
