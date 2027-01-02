*******************************************
****                                   ****
****    LIBRO: CAPÍTULO DE INGRESOS    ****
****                                   ****
*******************************************
** §1 Propósito: las cifras del capítulo de Ingresos del libro: cuánto entra por concepto, cómo cambió desde 2015, cuánto paga cada decil y las
**   tasas efectivas al consumo. SIM.do no lo llama. Sustituye a legacy/Cap_Ingresos_30.do; los nombres de los escalares son los de ese archivo,
**   para no tocar el LaTeX. Las renuncias recaudatorias, que también venían ahí, están en Renuncias.do.
** §2 Entradas: LIF (Hacienda), PIBDeflactor y SCN (INEGI), y la base de personas que deja una corrida completa, master/perfiles<aniovp>.dta.
**   Los supuestos de PIB y deflactor son los globales de SIM.do §2; si faltan los de aniovp, el programa se detiene.
** §3 Definiciones:
**   Ingresos: sin deuda. El año es aniovp; se compara con el año inicial, declarado abajo.
**   Montos en pesos. Los del año inicial van en pesos de aniovp, con el deflactor del PIB: el mismo de Energia.do y PerfilDeVida.
**   Elasticidad: crecimiento real anual del concepto entre el del PIB, del año inicial a aniovp. La calcula LIF, con la inflación al consumidor.
**   Participaciones vale cero todos los años: no tiene elasticidad y su macro es un punto.
**   Reparto por decil: TasasEfectivas reparte lo que dice LIF, no el escenario de SIM.do §4, y PerfilDeVida da pesos por hogar, distribución y
**   porcentaje del ingreso bruto. Trabajo = ISR de asalariados y de personas físicas + cuotas; capital = ISR de personas morales + productos,
**   derechos y aprovechamientos; consumo = IVA + IEPS + ISAN + importaciones.
** §4 Diferencias con legacy/Cap_Ingresos_30.do, que tenía errores de captura:
**   VentasActualPIB, ParticipacionesActualPIB y TransferenciasActualPIB traían el valor de 2015; aquí, el de aniovp.
**   IVATasaEfec traía el IVA como % del PIB; aquí, su tasa efectiva.
**   Las cifras por impuesto incluían deuda, que caía sobre todo en OTROSK; aquí van sin deuda, como en TasasEfectivas.
** §5 Comprobaciones, siempre: los conceptos suman el total de LIF en los dos años; lo repartido entre personas es lo de LIF; TasasEfectivas
**   usa los mismos impuestos. Si algo no cierra, no exporta.
** §6 Salidas, solo con $export: statalatex_ingresos.tex (macros \…ing) y las gráficas de PerfilDeVida. Las bases de trabajo van a
**   users/$id/libro/: no toca las de la última corrida.
** Uso: run 01_modulos/libro/Ingresos.do   (usa el escalar aniovp). Con capture, que sea capture noisily: callado, scalarlatex exporta vacío

* Año inicial de la comparación. POR CONFIRMAR: el capítulo usa 2015 sin decir por qué; Elasticidades.do usa 2013 *
local inicio = 2015

local anio = scalar(aniovp)
foreach g in pib def {
	if "${`g'`anio'}" == "" {
		di as err "Ingresos.do: falta el supuesto `g'`anio'. Corre antes SIM.do hasta §2"
		exit 459
	}
}
capture confirm file "${SIMROOT}/master/perfiles`anio'.dta"
if _rc {
	di as err "Ingresos.do: falta master/perfiles`anio'.dta. La deja una corrida completa de SIM.do"
	exit 601
}
noisily _log modulo "Libro  ·  ingresos `inicio' y `anio', pesos de `anio'" ref("SHCP; INEGI")

* concepto en LIF | raíz de las macros | raíz en las participaciones | nombre en el cuadro *
local conceptos `""Impuestos Impuestos Impues Impuestos" "Cuotas Cuotas Cuotas Cuotas a la seguridad social" "Contrib_de_mejora Contrib Contrib Contribuciones de mejora" "Derechos Derechos Derechos Derechos" "Productos Productos Productos Productos" "Aprovechamientos Aprovechamientos Aprovecha Aprovechamientos" "Ventas Ventas Ventas Ventas de bienes y servicios" "Participaciones Participaciones Participa Participaciones" "Transferencias Transferencias Transf Transferencias""'
local impuestos ISRAS ISRPF CUOTAS ISRPM OTROSK FMP PEMEX CFE IMSS ISSSTE IVA IEPSNP IEPSP ISAN IMPORT


***************************
** 1 Ingresos por concepto
***************************
quietly PIBDeflactor, aniovp(`anio') nographs nooutput
quietly summarize deflator if anio == `inicio', meanonly
local deflactor = r(mean)
assert `deflactor' < .

foreach c of local conceptos {
	gettoken k : c
	capture scalar drop E`k'
}
foreach t in `inicio' `anio' {
	quietly LIF if divPE != 1, by(divLIF) desde(`=cond(`t' == `anio', `inicio', -1)') anio(`t') min(0) nographs
	foreach c of local conceptos {
		gettoken k : c
		foreach s in "" PIB Tot C {
			local `k'`s'`t' = r(`k'`s')
		}
		assert ``k'`t'' < . & ``k'PIB`t'' < . & ``k'Tot`t'' < .
	}
	local Total`t' = scalar(Ingresos_sin_deuda)
	local TotalPIB`t' = scalar(Ingresos_sin_deudaPIB)
}
local ETotal = scalar(EIngresosTotales)

* custom: el cuadro del libro lleva pesos completos con un decimal, y las elasticidades tres; el catálogo no tiene esos formatos *
escalar custom(%10.8f) Deflactorde2015 = `deflactor'		// los dos nombres traen su año desde el archivo anterior y no cambian:
escalar custom(%10.8f) Deflactora2026 = `deflactor'		// valen el año inicial en pesos de aniovp
noisily _log cuadro clear
noisily _log cuadro col, titulo("Concepto") flex
noisily _log cuadro col, titulo("`inicio'") fmt(%11.1fc) escala(1e6)
noisily _log cuadro col, titulo("`anio'") fmt(%11.1fc) escala(1e6)
noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
noisily _log cuadro col, titulo("% PIB") fmt(%7.3f)
noisily _log cuadro col, titulo("Diferencia") fmt(%7.3f)
noisily _log cuadro col, titulo("Elasticidad") fmt(%7.3f)
foreach t in `inicio' `anio' {
	local suma`t' = 0
	local parte`t' = 0
}
foreach c of local conceptos {
	gettoken k c : c
	gettoken raiz c : c
	gettoken par rotulo : c
	local e = .
	capture local e = scalar(E`k')
	escalar custom(%20.1fc) `raiz'`=cond("`raiz'" == "Impuestos", "", "Actual")'Inicio = ``k'`inicio''/`deflactor'
	escalar custom(%20.1fc) `raiz'Actual = ``k'`anio''
	escalar pctpib `raiz'InicioPIB = ``k'PIB`inicio''
	escalar pctpib `raiz'ActualPIB = ``k'PIB`anio''
	escalar pctpib Dif`raiz' = ``k'PIB`anio'' - ``k'PIB`inicio''
	escalar custom(%7.3fc) strE`raiz' = `e'
	escalar pct strPar`=cond("`raiz'" == "Cuotas", "", "Tot")'`par' = ``k'Tot`inicio''
	escalar pct strParTot`par'Final = ``k'Tot`anio''
	* Con el nombre que les ponía LIF *
	escalar custom(%20.0fc) `k' = ``k'`anio''
	escalar pctpib `k'PIB = ``k'PIB`anio''
	escalar pct `k'Tot = ``k'Tot`anio''
	escalar pct `k'C = ``k'C`anio''
	foreach t in `inicio' `anio' {
		local suma`t' = `suma`t'' + ``k'`t''
		local parte`t' = `parte`t'' + ``k'Tot`t''
	}
	noisily _log cuadro fila "`=trim("`rotulo'")'" "``k'`inicio''/`deflactor'" "``k'`anio''" "``k'PIB`inicio''" "``k'PIB`anio''" "``k'PIB`anio''-``k'PIB`inicio''" "`e'"
}
escalar custom(%20.1fc) IngresosTotalesActualInicio = `Total`inicio''/`deflactor'
escalar custom(%20.1fc) IngresosTotalesActual = `Total`anio''
escalar custom(%20.2fc) IngresosTotalesActualBill = `Total`anio''/1e12
escalar pctpib IngresosTotalesInicioPIB = `TotalPIB`inicio''
escalar pctpib IngresosTotalesActualPIB = `TotalPIB`anio''
escalar pctpib DifIngresosTotales = `TotalPIB`anio'' - `TotalPIB`inicio''
escalar custom(%20.0fc) totalIngresosIncial = `suma`inicio''		// «Incial», así en el LaTeX
escalar custom(%20.0fc) totalIngresosFinal = `suma`anio''
escalar pct strtotalIngresosIncialPart = `parte`inicio''
escalar pct strtotalIngresosFinalPart = `parte`anio''
escalar anio anioinicio = `inicio'
noisily _log cuadro fila "Total sin deuda" "`Total`inicio''/`deflactor'" "`Total`anio''" "`TotalPIB`inicio''" "`TotalPIB`anio''" "`TotalPIB`anio''-`TotalPIB`inicio''" "`ETotal'", sep negrita
noisily _log cuadro gate, texto("`inicio': Σ conceptos = LIF sin deuda") a(`suma`inicio'') b(`Total`inicio'') unidad(bn)
noisily _log cuadro gate, texto("`anio': Σ conceptos = LIF sin deuda") a(`suma`anio'') b(`Total`anio'') unidad(bn)
noisily _log cuadro nota "Deflactor del PIB: 1 peso de `anio' compra lo que `=strtrim(string(`deflactor', "%10.8f"))' pesos de `inicio'."
noisily _log cuadro print, titulo("Ingresos por concepto, `inicio' y `anio'") unidad("millones de pesos de `anio'; % del PIB") ref("SHCP; INEGI")
local cierra = "$LOG_GATES_OK" != "0"


**********************************
** 2 Quién paga, por decil de hogar
**********************************
* TasasEfectivas parte de LIF solo si no hay un escenario en memoria: los quince impuestos se apartan y se reponen al final. Van en locales
* (%21x, sin redondeo) porque scalarlatex exporta todo escalar que encuentre. Las bases van a users/$id/libro/ para no pisar las de la última corrida *
foreach k of local impuestos {
	local panel`k' ""
	capture local panel`k' = string(scalar(`k'PIB), "%21x")
	capture scalar drop `k'PIB
}
foreach g in id nographs textbook output {
	local antes_`g' "${`g'}"
}
capture noisily quietly {
	global id "`antes_id'/libro"
	global nographs "nographs"
	global textbook ""
	global output ""
	TasasEfectivas, anio(`anio') enigh
	global nographs "`antes_nographs'"

	use "${SIMROOT}/users/$id/ingresos.dta", clear
	egen double AlTrabajo = rsum(ISRPF_Sim ISRAS_Sim CUOTAS_Sim)
	egen double AlCapital = rsum(ISRPM_Sim OTROSK_Sim)
	egen double AlConsumo = rsum(IVA_Sim IEPSNP_Sim IEPSP_Sim ISAN_Sim IMPORT_Sim)
	label var AlTrabajo "Impuestos al trabajo"
	label var AlCapital "Impuestos al capital"
	label var AlConsumo "Impuestos al consumo"
	foreach k in AlTrabajo AlCapital AlConsumo {
		summarize `k' [fw=factor], meanonly
		local `k' = r(sum)
		PerfilDeVida `k' [fw=factor], aniovp(`anio') aniope(`anio') $nographs reboot nooutput
	}

	* Impuesto por impuesto, lo que usó TasasEfectivas y lo que dice LIF. Sin quitar la deuda, parte del financiamiento cae en OTROSK *
	foreach k of local impuestos {
		local `k'TEPIB = scalar(`k'PIB)
	}
	LIF if divPE != 1, by(divSIM) desde(`inicio') anio(`anio') min(0) nographs
	foreach k of local impuestos {
		foreach s in "" PIB Tot C {
			local `k'LIF`s' = r(`k'`s')
		}
	}
}
local rc = _rc
foreach g in id nographs textbook output {
	global `g' "`antes_`g''"
}
if `rc' {
	foreach k of local impuestos {
		if "`panel`k''" != "" escalar pctpib `k'PIB = `panel`k''
	}
	exit `rc'
}
* Con el nombre que les ponía LIF *
foreach k of local impuestos {
	escalar custom(%20.0fc) `k' = ``k'LIF'
	escalar pctpib `k'PIB = ``k'LIFPIB'
	escalar pct `k'Tot = ``k'LIFTot'
	escalar pct `k'C = ``k'LIFC'
}

* custom: el cuadro del libro lleva los pesos por hogar con un decimal *
foreach k in AlTrabajo AlCapital AlConsumo {
	foreach d in I II III IV V VI VII VIII IX X Nac {
		escalar custom(%20.1fc) str`k'`d' = scalar(`k'`d')
		escalar pct strDis`k'`d' = scalar(dis`k'`d')
		escalar pct strInc`k'`d' = scalar(inc`k'`d')
	}
}
noisily _log cuadro clear
noisily _log cuadro col, titulo("Decil") flex
foreach t in Trabajo Capital Consumo {
	noisily _log cuadro col, titulo("`t'") fmt(%11.1fc)
	noisily _log cuadro col, titulo("% total") fmt(%6.1f)
	noisily _log cuadro col, titulo("% ingreso") fmt(%6.1f)
}
foreach d in I II III IV V VI VII VIII IX X Nac {
	local celdas ""
	foreach k in AlTrabajo AlCapital AlConsumo {
		local celdas `"`celdas' "scalar(`k'`d')" "scalar(dis`k'`d')" "scalar(inc`k'`d')""'
	}
	noisily _log cuadro fila "`=cond("`d'" == "Nac", "Nacional", "`d'")'" `celdas'`=cond("`d'" == "Nac", ", sep negrita", "")'
}


*****************************
** 3 Tasas efectivas al consumo
*****************************
* custom: el libro cita las tasas con tres decimales; pct las daría con uno *
escalar pctpib ConHogIVAPIB = scalar(ConHogPIB)
escalar pctpib ConHogISANPIB = scalar(VehiPIB)
escalar pctpib ConHogIEPSNOPIB = scalar(TabaPIB) + scalar(BebAPIB) + scalar(Recre7132PIB)
escalar pctpib ConHogIEPSPPIB = scalar(ConsPriv21PIB)
escalar pctpib ConHogIGIPIB = scalar(ConHogPIB)
foreach par in "IVA IVA" "IEPSP IEPSP" "IEPSNP IEPSNP" "ISAN ISAN" "IGI IMPORT" {
	gettoken nombre k : par
	local k = trim("`k'")
	escalar pctpib `nombre'TasaPIB = scalar(`k'PIB)
	escalar custom(%7.3fc) `nombre'TasaEfec = scalar(`k'TE)
}
escalar pctpib ConsHogToTPIB = scalar(ingconsumoPIB)
escalar custom(%7.3fc) ConsHogTasaEfec = scalar(ingconsumoTE)
* Con el nombre que les ponía TasasEfectivas: …Por es hoy …TE *
foreach k in `impuestos' YlImp IngKPrivadoTot IngKPublicosTot ingconsumo {
	escalar custom(%7.3fc) `k'Por = scalar(`k'TE)
}
escalar pctpib IngKPrivadoTotPIB = scalar(IngKPrivadoPIB)
escalar pctpib IngKPublicosPIB = scalar(PEMEXPIB) + scalar(CFEPIB) + scalar(IMSSPIB) + scalar(ISSSTEPIB)
escalar custom(%7.3fc) IngKPublicosPor = scalar(IngKPublicosPIB)/scalar(CapIncImpPIB)*100


*********************************
** 4 Comprobaciones y exportación
*********************************
local sumaLIF = 0
local sumaTE = 0
foreach k of local impuestos {
	local sumaLIF = `sumaLIF' + ``k'LIF'
	local sumaTE = `sumaTE' + ``k'TEPIB'
}
noisily _log cuadro gate, texto("Trabajo: repartido = LIF") a(`AlTrabajo') b(`ISRASLIF'+`ISRPFLIF'+`CUOTASLIF') unidad(bn)
noisily _log cuadro gate, texto("Capital: repartido = LIF") a(`AlCapital') b(`ISRPMLIF'+`OTROSKLIF') unidad(bn)
noisily _log cuadro gate, texto("Consumo: repartido = LIF") a(`AlConsumo') b(`IVALIF'+`IEPSNPLIF'+`IEPSPLIF'+`ISANLIF'+`IMPORTLIF') unidad(bn)
noisily _log cuadro gate, texto("Consumo, % PIB: TasasEfectivas = LIF") a(scalar(ingconsumoPIB)) b(`IVALIFPIB'+`IEPSNPLIFPIB'+`IEPSPLIFPIB'+`ISANLIFPIB'+`IMPORTLIFPIB') unidad(factor)
noisily _log cuadro gate, texto("Total, % PIB: TasasEfectivas = LIF") a(`sumaTE') b(`TotalPIB`anio'') unidad(factor)
noisily _log cuadro gate, texto("Total: Σ impuestos = Σ conceptos") a(`sumaLIF') b(`Total`anio'') unidad(bn)
noisily _log cuadro print, titulo("Impuestos por decil de hogares, `anio'") unidad("pesos por hogar al año; % del total; % del ingreso bruto") ref("SHCP; INEGI, ENIGH `=scalar(anioenigh)'")
local cierra = `cierra' & "$LOG_GATES_OK" != "0"
if `cierra' & "$export" != "" noisily scalarlatex, log(ingresos) alt(ing)

* Se repone el escenario que estaba en memoria, también si algo no cerró *
foreach k of local impuestos {
	if "`panel`k''" != "" escalar pctpib `k'PIB = `panel`k''
}
if !`cierra' {
	di as err "Ingresos.do: un total no coincide con LIF o con TasasEfectivas. No se exporta"
	exit 459
}
