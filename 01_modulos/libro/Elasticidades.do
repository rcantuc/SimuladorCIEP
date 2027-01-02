************************************************
****                                        ****
****    LIBRO: ELASTICIDADES DE INGRESOS    ****
****                                        ****
************************************************
** §1 Propósito: el anexo del libro que dice cuánto cambiarían los ingresos si la economía creciera más o menos. SIM.do no lo llama. Sustituye a
**   legacy/Ejercicio_Elasticidades_Ingresos_beta.do; los nombres de los escalares son los de ese archivo, para no tocar el LaTeX.
** §2 Entradas: LIF (Hacienda) y PIBDeflactor (INEGI). Los supuestos de PIB y deflactor son los globales de SIM.do §2; si faltan los de aniovp,
**   el programa se detiene.
** §3 Definiciones:
**   Ingresos: sin deuda, del año aniovp, en millones de pesos.
**   Elasticidad: crecimiento real anual del concepto entre el del PIB, del año inicial a aniovp. La calcula LIF, también la del total, que el
**   archivo anterior traía escrita a mano.
**   Escenario = ingreso × (1 + elasticidad × puntos de crecimiento de más o de menos / 100).
**   El total usa su propia elasticidad: no es la suma de los conceptos.
**   Un concepto sin elasticidad no cambia en los escenarios y su macro es un punto: Participaciones, que vale cero, y Transferencias, que en
**   2013 no traía ingresos.
** §5 Comprobaciones, siempre: los conceptos suman el total de LIF. Si no cierra, no exporta.
** §6 Salidas, solo con $export: statalatex_anexos.tex (macros \…anex).
** Uso: run 01_modulos/libro/Elasticidades.do   (usa el escalar aniovp). Con capture, que sea capture noisily: callado, scalarlatex exporta vacío

* Supuestos del ejercicio. POR CONFIRMAR los tres: vienen del archivo anterior, sin fuente *
local inicio = 2013			// primer año para medir la elasticidad; Ingresos.do usa 2015
local base = 0				// puntos de crecimiento de más en el escenario base: la Ley de Ingresos ya trae el crecimiento de Hacienda
local puntos = 1			// puntos de crecimiento de más, optimista, y de menos, pesimista

local anio = scalar(aniovp)
foreach g in pib def {
	if "${`g'`anio'}" == "" {
		di as err "Elasticidades.do: falta el supuesto `g'`anio'. Corre antes SIM.do hasta §2"
		exit 459
	}
}
noisily _log modulo "Libro  ·  elasticidades de los ingresos, `inicio'-`anio'" ref("SHCP; INEGI")

* concepto en LIF | raíz de las macros | raíz de su elasticidad | nombre en el cuadro *
local conceptos `""Impuestos Impuestos Impuestos Impuestos" "Cuotas Cuotas Cuotas Cuotas a la seguridad social" "Contrib_de_mejora Contrib Contrib Contribuciones de mejora" "Derechos Derechos Derechos Derechos" "Productos Productos Productos Productos" "Aprovechamientos Aprovechamientos Aprove Aprovechamientos" "Ventas Ventas Ventas Ventas de bienes y servicios" "Participaciones Participaciones Partici Participaciones" "Transferencias Transferencias Trans Transferencias""'
foreach c of local conceptos {
	gettoken k : c
	capture scalar drop E`k'
}
capture scalar drop EIngresosTotales
quietly LIF if divPE != 1, by(divLIF) desde(`inicio') anio(`anio') min(0) nographs
foreach c of local conceptos {
	gettoken k : c
	foreach s in "" PIB Tot C {
		local `k'`s' = r(`k'`s')
	}
	assert ``k'' < .
}

* mxn exporta millones de pesos. custom: las elasticidades van con tres decimales, y el crecimiento con uno *
noisily _log cuadro clear
noisily _log cuadro col, titulo("Concepto") flex
noisily _log cuadro col, titulo("Elasticidad") fmt(%7.3f)
noisily _log cuadro col, titulo("Pesimista") fmt(%12.1fc) escala(1e6)
noisily _log cuadro col, titulo("Base") fmt(%12.1fc) escala(1e6)
noisily _log cuadro col, titulo("Optimista") fmt(%12.1fc) escala(1e6)
local suma = 0
foreach c in `conceptos' "Ingresos_sin_deuda IngresosTotales IngresosTot Total sin deuda" {
	gettoken k c : c
	gettoken raiz c : c
	gettoken elas rotulo : c
	local total = "`raiz'" == "IngresosTotales"
	local monto = scalar(Ingresos_sin_deuda)
	if !`total' local monto = ``k''
	local e = .
	capture local e = scalar(E`=cond(`total', "IngresosTotales", "`k'")')
	local ecalc = cond(`e' == ., 0, `e')
	escalar custom(%5.3f) Elas`elas' = `e'
	escalar mxn `raiz'Actual = `monto'
	escalar mxn `raiz'OptimSTR = `monto'*(1 + `ecalc'*(`base'+`puntos')/100)
	escalar mxn `raiz'PesiSTR = `monto'*(1 + `ecalc'*(`base'-`puntos')/100)
	if !`total' {
		local suma = `suma' + `monto'
		* Con el nombre que les ponía LIF *
		escalar custom(%20.0fc) `k' = ``k''
		escalar pctpib `k'PIB = ``k'PIB'
		escalar pct `k'Tot = ``k'Tot'
		escalar pct `k'C = ``k'C'
	}
	noisily _log cuadro fila "`=trim("`rotulo'")'" "`e'" "scalar(`raiz'PesiSTR)" "scalar(`raiz'Actual)" "scalar(`raiz'OptimSTR)"`=cond(`total', ", sep negrita", "")'
}
escalar custom(%20.1fc) crecimientoCGPESTR = `base'
noisily _log cuadro gate, texto("`anio': Σ conceptos = LIF sin deuda") a(`suma') b(scalar(Ingresos_sin_deuda)) unidad(bn)
noisily _log cuadro nota "El total usa su propia elasticidad: los escenarios de los conceptos no suman el del total."
noisily _log cuadro print, titulo("Ingresos `anio' con `puntos' punto más y menos de crecimiento") unidad("millones de pesos de `anio'") ref("SHCP; INEGI")
if "$LOG_GATES_OK" == "0" {
	di as err "Elasticidades.do: los conceptos no suman el total de LIF. No se exporta"
	exit 459
}
if "$export" != "" noisily scalarlatex, log(anexos) alt(anex)
