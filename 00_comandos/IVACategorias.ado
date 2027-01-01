*! IVACategorias v1.3 — IVA por categoría de gasto: cada categoría busca por nombre su renglón de la matriz IVAT
*
* Sintaxis:  IVACategorias [, GENerate(name) LEY(string) UNIdad(string) REF(string)]
*
* Qué hace: con la base larga de consumo en memoria (una fila por persona y categoría del IVA: categs, gas_pc_, prop y factor)
*   y la matriz IVAT, calcula el IVA de cada fila en generate() (IVA si no se da). Cada categoría busca su renglón de IVAT por nombre,
*   nunca por posición: hasta el 28-dic-2026 Expenditure.do e IVA_Mod.do recorrían las categorías en orden alfabético y la matriz en el
*   suyo, y el transporte foráneo tomaba el renglón del local y el local, el del foráneo. Una categoría sin renglón declarado, o con un
*   tratamiento que no es 1, 2 o 3, detiene el módulo con r(459).
* El orden de IVAT no cambia: es el contrato del formulario del sitio (IVAT0 a IVAT12) y de output.txt (llave IVA).
*   Renglón 1: tasa general, en por ciento. Renglones 2 a 12, con el nombre de la categoría en la base: 2 Alimentos, 3 Alquiler,
*   4 CanastaBas, 5 Educación, 6 FueraHog, 7 Mascotas, 8 Medicinas, 9 Mujer (toallas sanitarias), 10 Otros, 11 TransporteLoc y
*   12 TransporteFor. Renglón 13: evasión e informalidad, en por ciento; aquí no se usa.
* Tratamiento, renglones 2 a 12: 1 tasa cero, sin IVA; 2 exento, el IVA que queda en el precio es (1 − prop) × gasto × t / (1 + t);
*   3 gravado, gasto × t / (1 + t). prop es el valor agregado del último eslabón entre su producción (Expenditure.do §2.7 y §2.8).
*   En un bien exento el último eslabón no causa IVA: lo que queda en el precio es el IVA de sus insumos, la parte (1 − prop). Hasta el
*   28-dic-2026 se usaba prop, la parte que justo no lo causa.
* ley(): lista «nombre tratamiento nombre tratamiento …» con lo que dice la ley para cada categoría. Si una categoría tomó otro
*   tratamiento, el módulo se detiene con r(459). Sin ley() solo imprime: en IVA_Mod.do el tratamiento lo escribe la persona en el sitio.
* Imprime un cuadro: categoría, renglón de IVAT que tomó, tratamiento, el de la ley y el IVA de la categoría (Σ con factor), en
*   miles de millones. Devuelve r(difiere), el número de categorías con un tratamiento distinto del de la ley.
* Usuarios: Expenditure.do §5.2, con ley(), e IVA_Mod.do, sin ella. Invocar con noisily.
* Cuándo cambió y quién lo ordenó: 29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, «Cambia los errores de ley».
* v1.1 (30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026): usa el gasto, gas_pc_, en lugar de precio × cant_pc_, que es lo mismo si hay
*   cantidad. Desde entonces la cantidad queda vacía si la encuesta no la trae, y ahí no hay precio. Sin gasto, el IVA queda vacío, como antes: Gini promedia
*   por hogar sin esas filas.
* v1.2 (31-dic-2026; decisión de Ricardo Cantú del 30-dic-2026): devuelve r(gravadas), los nombres de las categorías que tomaron el tratamiento 3.
*   Expenditure.do §6.0 la usa para quitar el IVA solo a los alimentos gravados al calcular la base del IEPS. El cálculo del IVA no cambia.
* v1.3 (31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026): categorías con tratamiento fijo, que no tienen renglón en IVAT. Hoy solo Juegos
*   (juegos con apuestas y sorteos), exento (LIVA, artículo 9, fracción V); el cuadro imprime un guion en «Renglón». Por qué: IVAT es el contrato
*   del formulario y no tiene renglón para ellos; en el sitio nadie puede cambiarlo. ley() también lo compara. Dónde se usa: Expenditure.do §5.2 e
*   IVA_Mod.do. Una versión anterior de esta rutina se detiene con r(459) si la base trae Juegos: las dos se publican juntas.
program define IVACategorias, rclass
	syntax [, GENerate(name) LEY(string) UNIdad(string) REF(string)]
	if "`generate'" == "" local generate "IVA"
	if "`unidad'" == "" local unidad "miles de millones de pesos"
	local contrato "Alimentos 2 Alquiler 3 CanastaBas 4 Educación 5 FueraHog 6 Mascotas 7 Medicinas 8 Mujer 9 Otros 10 TransporteLoc 11 TransporteFor 12"
	local fijas "Juegos 2"			// nombre y tratamiento de las categorías sin renglón en IVAT (v1.3)
	local nom1 "tasa cero"
	local nom2 "exento"
	local nom3 "gravado"

	capture confirm matrix IVAT
	if _rc != 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto("IVACategorias: no existe la matriz IVAT; el módulo se detiene") ref("`ref'") rojo
		exit 459
	}
	if rowsof(IVAT) < 12 {
		noisily _log aviso, tipo(IMPORTANTE) texto("IVACategorias: IVAT tiene `=rowsof(IVAT)' renglones y el contrato pide 13; el módulo se detiene") ref("`ref'") rojo
		exit 459
	}
	quietly {
		capture drop `generate'
		g double `generate' = 0
		tempvar gasto
		g double `gasto' = gas_pc_ if gas_pc_ != 0
		levelsof categs, local(categs)
	}

	local difiere = 0
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Categoría") flex
	noisily _log cuadro col, titulo("Renglón") fmt(%7.0f)
	noisily _log cuadro col, titulo("Tratamiento") ancho(11)
	noisily _log cuadro col, titulo("Ley") ancho(11)
	noisily _log cuadro col, titulo("IVA") fmt(%10.3f)
	noisily _log cuadro col, titulo("Resultado") ancho(9)
	foreach k of local categs {
		local j = .
		local resto "`contrato'"
		while "`resto'" != "" {
			gettoken nombre resto : resto
			gettoken num resto : resto
			if "`nombre'" == "`k'" local j = `num'
		}
		local t = .
		local resto "`fijas'"
		while "`resto'" != "" {
			gettoken nombre resto : resto
			gettoken num resto : resto
			if "`nombre'" == "`k'" local t = `num'
		}
		if `j' >= . & `t' >= . {
			noisily _log aviso, tipo(IMPORTANTE) texto("IVACategorias: la categoría `k' no tiene renglón declarado en IVAT; el módulo se detiene") ref("`ref'") rojo
			exit 459
		}
		if `j' < . local t = IVAT[`j',1]
		if !inlist(`t', 1, 2, 3) {
			noisily _log aviso, tipo(IMPORTANTE) texto("IVACategorias: `k' toma el renglón `j' de IVAT, que vale `t' y no 1, 2 o 3; el módulo se detiene") ref("`ref'") rojo
			exit 459
		}
		quietly {
			if `t' == 2 {
				replace `generate' = `generate' + `gasto'*(1-prop)*IVAT[1,1]/100/(1+IVAT[1,1]/100) if categs == "`k'"
			}
			if `t' == 3 {
				replace `generate' = `generate' + `gasto'*IVAT[1,1]/100/(1+IVAT[1,1]/100) if categs == "`k'"
			}
			summarize `generate' [aw=factor] if categs == "`k'", meanonly
		}
		local iva_k = r(sum)
		if `t' == 3 local gravadas `gravadas' `k'

		local nomley "—"
		local res "—"
		if "`ley'" != "" {
			local ley_k = .
			local resto "`ley'"
			while "`resto'" != "" {
				gettoken nombre resto : resto
				gettoken num resto : resto
				if "`nombre'" == "`k'" local ley_k = `num'
			}
			if `ley_k' == `t' local res "igual"
			else {
				local res "DISTINTA"
				local ++difiere
			}
			if inlist(`ley_k', 1, 2, 3) local nomley "`nom`ley_k''"
			else local nomley "sin ley"
		}
		noisily _log cuadro fila "`k'" "`j'" "`nom`t''" "`nomley'" "`iva_k'/1e9" "`res'"
	}
	noisily _log cuadro print, titulo("IVA: renglón de IVAT y tratamiento que tomó cada categoría") unidad("`unidad'") ref("`ref'")
	return local gravadas "`gravadas'"
	return scalar difiere = `difiere'
	if `difiere' > 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto("IVACategorias: `difiere' categoría(s) tomaron un tratamiento distinto del de la ley; el módulo se detiene") ref("`ref'") rojo
		exit 459
	}
end
