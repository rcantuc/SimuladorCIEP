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

* _lss_tabla: lee la tabla de retiro y devuelve, por rango, desde, hasta, la columna pedida y la cuota social. Salta las líneas que empiezan con #.
*   El salario mínimo («SM») se lee como 0 en «desde»; una celda vacía en «hasta» es sin límite. Se detiene si falta la columna o una tasa. *
capture mata: mata drop _lss_tabla()
mata:
real matrix _lss_tabla(string scalar archivo, string scalar columna)
{
	string colvector lineas
	string rowvector celdas, celda, titulos, nombres
	string scalar resto
	real matrix M
	real rowvector fila
	real scalar i, j, p

	nombres = ("desde", "hasta", columna, "social")
	titulos = J(1, 0, "")
	M = J(0, 4, .)
	lineas = cat(archivo)
	for (i = 1; i <= rows(lineas); i++) {
		if (strtrim(lineas[i]) == "" | substr(lineas[i], 1, 1) == "#") continue
		celdas = J(1, 0, "")
		resto = lineas[i] + ";"
		while ((p = strpos(resto, ";")) > 0) {
			celdas = celdas, strtrim(substr(resto, 1, p - 1))
			resto = substr(resto, p + 1, .)
		}
		if (cols(titulos) == 0) {
			titulos = celdas
			for (j = 1; j <= 4; j++) {
				if (!anyof(titulos, nombres[j])) _error(3300, "falta la columna " + nombres[j] + " en " + archivo)
			}
			continue
		}
		fila = J(1, 4, .)
		for (j = 1; j <= 4; j++) {
			celda = select(celdas, titulos :== nombres[j])
			fila[j] = strtoreal(celda[1])
		}
		if (fila[1] >= .) fila[1] = 0
		if (fila[3] >= . | fila[4] >= .) _error(3300, "falta una tasa en " + archivo)
		M = M \ fila
	}
	if (rows(M) == 0) _error(3300, "sin rangos en " + archivo)
	return(M)
}
end

if "`lss_anio'" != "rutina" {
	confirm integer number `lss_anio'

	* Las tasas van como las fija la ley, sin redondear: 0.075 y 0.125 % del Gobierno Federal (artículos 25 y 148) estaban en 0.08 y 0.13; 0.375,
	*   0.625 y 1.125 % del trabajador, en 0.37, 0.63 y 1.12. *
	*                P		T		F
	matrix LSSPct = (0.70,		0.25,		0.05	\	/// 1
			1.05,		0.375,		0.075	\	/// 2
			1.75,		0.625,		0.125	\	/// 3
			1.83,		0,		0	\	/// 4
			1.00,		0,		0	\	/// 5
			2.00,		1.125,		cond(`lss_anio' < 2023, 0.225, 0)	)	//  6

	* Cuota social de retiro (artículo 168, fracción IV). Hasta 2022, 6.55 % de la UMA, hasta 15 UMA, más la aportación de la fracción III, 0.225 %
	*   del salario. Desde 2023, pesos por día según el rango, solo hasta 4 UMA, y la fracción III está derogada. Antes se contaba dos veces: 1.49 %
	*   del salario en el renglón 6 y 6.55 % de la UMA en el 7. *
	* Cuota social de salud (artículo 106, fracción III): 13.9 % del salario mínimo del Distrito Federal de julio de 1997, 26.45 pesos, por día y por
	*   asegurado, con el INPC. El 0.05 % del renglón 1 es la parte federal de prestaciones en dinero, que sí es porcentaje del salario. Antes, 3.21 %
	*   del salario por todo. *
	* Enfermedad y maternidad de patrón y trabajador (artículo 106, fracciones I y II): el patrón paga 20.40 % de la UMA por cada asegurado, y patrón y
	*   trabajador, 1.10 y 0.40 % de lo que pase de 3 UMA. El 0.70 y el 0.25 % del renglón 1 son prestaciones en dinero (artículo 107): del salario
	*   completo. Antes, 5.42 y 0.44 % del salario por todo. *
	matrix LSSPar = (20.40, 1.10, 0.40, 3, 0.139*26.45, 6.55, 15)
	if `lss_anio' >= 2023 {
		matrix LSSPar[1,6] = 0
		matrix LSSPar[1,7] = 4
	}

	* Cesantía y vejez del patrón: 3.15 % para todos hasta 2022. Desde 2023, por rango de salario y año, hasta 2030 (artículo 168, fracción II, y
	*   segundo transitorio de la reforma del DOF del 16-dic-2020). Antes se cobraba 3.15 % en todos los años. *
	matrix LSSRango = (0, ., 3.15, 0)
	if `lss_anio' >= 2023 mata: st_matrix("LSSRango", _lss_tabla("${SIMROOT}/05_scripts/cuotas-retiro-lss.csv", "ceav`=min(`lss_anio', 2030)'"))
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
