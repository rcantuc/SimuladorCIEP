****************************
***                      ***
***    4.2 MODULO IVA    ***
***                      ***
****************************
** §1 Propósito (procedencia: SIM.do §4.5 «Submódulo IVA (web)» y el bloque `if "`cambioiva'" == "1"` (NUEVA ESTIMACIÓN IVA); runbook §9.6 «Brecha simulación vs.
**   proyección LIF (IVA_Mod.do)»): submódulo IVA (web): cuando el formulario del sitio cambia la matriz IVAT (tasa general, tratamiento por rubro:
**   tasa cero / exento / gravado, y evasión e informalidad), recalcula el IVA por persona sobre master/<anioenigh>/categ_iva.dta y escribe
**   users/<id>/iva_mod.dta, que SIM.do §7 funde en el ciclo de vida. El IVA simulado del año del Paquete (potencial ENIGH a precios del Paquete
**   × (1 − informalidad)) no se fuerza a la recaudación proyectada de la LIF: la diferencia se declara como residuo documentado («brecha … pp»).
** §4 Decisiones (procedencia: SIM.do §4.5 matriz IVAT; runbook §9.6):
**   | Parámetro | Default | Alternativas | FLAG | Memo | Qué cambia si se mueve |
**   | IVAT[1] tasa general | 16 | la que fije el formulario | — | SIM.do §4.5 | base × tasa |
**   | IVAT[2..12] tratamiento por rubro (1 tasa cero, 2 exento, 3 gravado) | alimentos 1, alquiler 2, canasta básica 1, educación 2, consumo fuera del hogar 3, mascotas 3, medicinas 1, toallas sanitarias 1, otros 3, transporte local 2, transporte foráneo 3 | 1 / 2 / 3 por rubro | — | SIM.do §4.5 | qué rubros gravan |
**   | IVAT[13] evasión e informalidad (%) | la que mide Expenditure.do §5.3, a un decimal | input [0–100] | desde el 30-dic-2026 SIM.do §4.2 la lee de cada corrida completa; antes se copiaba a mano | runbook §9.6; Expenditure.do §5 «Informalidad %» | IVA potencial × (1 − informalidad) |
**   IVA por nombre (29-dic-2026; orden de Ricardo Cantú del 28-dic-2026, «Cambia los errores de ley»): cada categoría busca su renglón de IVAT por
**   nombre, con IVACategorias.ado, la misma rutina de Expenditure.do §5.2. El orden de IVAT no cambia: es el contrato del formulario y de output.txt.
**   Antes el renglón 11, transporte local, se aplicaba al transporte foráneo, y el 12 al local.
**   IVA de los exentos (misma orden): en un bien exento queda en el precio el IVA de los insumos, (1 − prop) × gasto × t / (1 + t); se usaba prop,
**   el valor agregado del último eslabón entre su producción (Expenditure.do §2.7 y §2.8).
**   Juegos con apuestas y sorteos (31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026): exentos (LIVA, artículo 9, fracción V). No tienen renglón en
**   IVAT ni en el formulario; IVACategorias.ado fija el tratamiento y aquí nadie lo cambia. Antes iban en «Otros» y pagaban la tasa general.
** §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md fila 8):
**   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
**   | Legislación fiscal parametrizable | Tarifas, umbrales, tasas y exenciones en forma de parámetros (tabla por año), no texto | LISR tarifas y subsidio al empleo; LIVA tasas y exenciones por bien; cuotas IMSS/ISSSTE/INFONAVIT por rango salarial |
timer on 93
local fecha : di %td_CY-N-D  date("$S_DATE", "DMY")
local anio = substr(`"`=trim("`fecha'")'"',1,4) // 								<-- anio base: HOY
noisily di _newline(2) in g "   MODULO: " in y "IVA"



*********************
** Microsimulacion **
*********************
* Precios de la ENIGH vigente (anioenigh) llevados al año del Paquete: hasta v8.7.2
* el año base estaba fijo en 2022 (ENIGH 2022), heredado del Paquete 2022 (v8.8.0). *
PIBDeflactor, nog nooutput
keep if anio == scalar(anioenigh) | anio == scalar(anioPE)
local lambda = lambda[1]
local deflator = deflator[1]
local pibY = pibY[_N]



* Households *
use "${SIMROOT}/master/`=anioenigh'/categ_iva.dta", clear


** 5.2. Cálculo del IVA **
** Cada categoría busca su renglón de IVAT por nombre, con la misma rutina que Expenditure.do §5.2 (IVACategorias.ado; orden de Ricardo
** Cantú, 28-dic-2026). Antes la lista iba en orden alfabético, con el transporte foráneo antes que el local, y el formulario los trae al
** revés: quien cambiaba el transporte local movía el foráneo. Sin ley(): el tratamiento de cada categoría es el que la persona escribió.
* El deflactor va sobre el gasto, que es lo que lee IVACategorias v1.1 (30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026); iba sobre el
* precio, que queda vacío donde la encuesta no trae cantidad. *
replace gas_pc_ = gas_pc_/`deflator'
noisily IVACategorias, generate(IVA) unidad("miles de millones de pesos de `=anioPE'") ref("IVA_Mod.do")
collapse (sum) IVA_Sim=IVA (max) factor, by(folioviv foliohog numren)
tabstat IVA_Sim [aw=factor], stat(sum) f(%20.0fc) save

replace IVA_Sim = IVA*(1-IVAT[13,1]/100)

* RESULTS IVA *
tabstat IVA_Sim [fw=factor], stat(sum) f(%20.0fc) save
tempname IVA_Sim
matrix `IVA_Sim' = r(StatTotal)
* Sin factor de ajuste: hasta v8.7.2 se multiplicaba por 4.249/4.495, calibración
* ad hoc del Paquete 2022 que cerraba contra la recaudación proyectada de entonces sin
* tocar la informalidad observada (IVAT[13]). La brecha simulación vs proyección LIF
* se declara como residuo documentado (CHANGELOG v8.8.0, runbook-deploys-ciep.md §9.4),
* nunca se absorbe con factores silenciosos. *
scalar IVA_Mod = `IVA_Sim'[1,1]/scalar(pibY)*100
noisily di _newline in g "   RESULTADOS IVA: " _col(33) in y %10.3fc IVA_Mod
capture confirm scalar IVAPIB
if _rc == 0 {
	noisily di in g "   IVA observado/proyectado (LIF): " _col(33) in y %10.3fc scalar(IVAPIB) in g "   brecha: " in y %6.3f IVA_Mod-scalar(IVAPIB) in g " pp (residuo documentado)"
}


/* RESULTS GASTO *
tabstat GastoTOT GastoTOTC GastoTOTE GastoTOTG GastoTOTEG [fw=factor], stat(sum) f(%20.0fc) save
tempname IVA2
matrix `IVA2' = r(StatTotal)

noisily di _newline in g " GASTO ANUAL: " _col(29) in y %10.3fc `IVA2'[1,1]/`pibY'*100
noisily di in g " GASTO 0%: " _col(29)  in y %10.3fc `IVA2'[1,2]/`pibY'*100
noisily di in g " GASTO EXENTO: " _col(29)  in y %10.3fc `IVA2'[1,3]/`pibY'*100
noisily di in g " GASTO EXENTO GRAVADO: " _col(29)  in y %10.3fc `IVA2'[1,5]/`pibY'*100
noisily di in g " GASTO GRAVADO: " _col(29)  in y %10.3fc `IVA2'[1,4]/`pibY'*100*/

keep folioviv foliohog numren IVA
save `"${SIMROOT}/users/$pais/$id/iva_mod.dta"', replace



************************/
**** Touchdown!!! :) ****
*************************
timer off 93
timer list 93
noisily di _newline(2) in g _dup(20) "." "  " in y round(`=r(t93)/r(nt93)',.1) in g " segs  " _dup(20) "."
