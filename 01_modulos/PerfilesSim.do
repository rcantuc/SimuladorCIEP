******************************************
****                                  ****
****        PERFILES FISCALES         ****
****    INFORMACION POR INDIVIDUOS    ****
****                                  ****
******************************************
** §1 Propósito (procedencia: SIM.do §3.3 «Perfiles de la política económica actual (Paquete Económico)»; secciones §1–§8 de este archivo; README.md
**   «Opciones globales», bootstrap): perfiles de la política económica actual (Paquete Económico): reparte a las personas de la ENIGH armonizada los
**   agregados del PEF (§1 macros: educación, otros gastos, infraestructura) y de la LIF (§2) del año del Paquete, ajusta la población (§3) y el SCN (§4),
**   construye las variables de ingresos y gastos totales por persona (§5) y promedia las réplicas bootstrap de PerfilDeVida en
**   users/<id>/bootstraps/<bootstrap>/<var>RECprom.dta (§8), que es lo que lee FiscalGap (sin fallback: si falta, aborta con la receta).
** §4 Decisiones: salud_reparto (SIM.do §0.8; decisión de Ricardo, 27-dic-2026) = bolsillo (Salud ∝ gasto de bolsillo en salud, gas_pc_Salu) | uso (el
**   presupuesto de cada institución entre quienes se atendieron en ella: SaludUso.ado), igual que GastoPC §4 y NTA §4.5. El total es el del PEF con
**   los dos; cambia quién lo recibe y, con eso, los beneficiarios por edad y sexo que FiscalGap §5.2 proyecta. Por omisión, uso (decisión de
**   Ricardo, 28-dic-2026); bolsillo sigue como opción.
** §6 Salidas (procedencia: README.md «Opciones globales», bootstrap; runbook §12 inventario «users/ricardo/bootstraps»):
**   | Archivo / JSON / figura | Qué contiene | Quién lo consume | Check de CI que lo protege |
**   | users/<id>/bootstraps/<bootstrap>/<var>RECprom.dta | promedio de las réplicas bootstrap de cada variable (perfil, incidencia, ciclo, proyección) | FiscalGap (sin fallback); viajan al VPS en la Fase 3b-bis de publicar-vps.sh | sin protección automática — gate humano (la corrida completa; FiscalGap aborta si faltan) |
**   | master/perfiles<anioPE>.dta | base por persona del año del Paquete | GastoPC, TasasEfectivasEntidad, SankeySF, CicloEntidad | sin protección automática — gate humano |
** §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md §0.3 «Reparto de sector a persona»):
**   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
**   | Reparto de sector a persona | Toda partida de sector lleva una regla declarada; per cápita es el default honesto | Vigente desde 8.15b (CUAD-0 firmado): reglas propiedad / incidencia / per cápita con sello (principio B) |
if "`1'" == "" {
	clear all
	local 1 = 2026
	local anioenigh = 2024
	scalar anioenigh = 2024
}
else {
	if `1' >= 2024 {
		local anioenigh = 2024
	}
	if `1' >= 2022 & `1' < 2024 {
		local anioenigh = 2022
	}
	if `1' >= 2020 & `1' < 2022 {
		local anioenigh = 2020
	}
	if `1' >= 2018 & `1' < 2020 {
		local anioenigh = 2018
	}
	if `1' >= 2016 & `1' < 2018 {
		local anioenigh = 2016
	}
	if `1' >= 2013 & `1' < 2016 {
		local anioenigh = 2014
	}
	if `1' >= 2012 & `1' < 2013 {
		local anioenigh = 2012
	}
	if `1' >= 2010 & `1' < 2012 {
		local anioenigh = 2010
	}
}



** Perfil y Gini de un grupo. Un grupo sin ningún valor distinto de cero (p. ej. DEUDA en las LIF 2013 y 2014) no tiene perfil: PerfilDeVida trona con
*  r(2000) sin beneficiarios. Se omite con una nota y se borran sus réplicas y su promedio si quedaron de otro año, para que §8 no los promedie y
*  FiscalGap no los lea como si fueran del año en curso. *
capture program drop _perfil_grupo
program define _perfil_grupo
	syntax varname, ANIO(integer)
	quietly count if `varlist' != 0 & `varlist' < .
	if r(N) == 0 {
		noisily _log aviso, tipo(Nota) texto("PerfilesSim: `varlist' vale cero en `anio'; sin PerfilDeVida ni Gini")
		foreach s in REC RECprom {
			capture erase `"${SIMROOT}/users/$id/bootstraps/$bootstrap/`varlist'`s'.dta"'
		}
		exit
	}
	noisily PerfilDeVida `varlist' if `varlist' != 0 [fw=factor], aniope(`anio') aniovp(`anio') reboot bootstrap($bootstrap)
	noisily Gini `varlist', hogar(folioviv foliohog) factor(factor)
end



**********************
***                ***
**# 1. Macros: PEF ***
***                ***
**********************
PEF, anio(`1') by(desc_funcion) min(0) nographs
local Cuotas_ISSSTE = r(Cuotas_ISSSTE)
local SSFederacion = r(Aportaciones_a_Seguridad_Social) //+ `Cuotas_ISSSTE'

** 1.1 Educación **
PEF if divCIEP == "Educación", anio(`1') by(desc_subfuncion) min(0) nographs
local Basica = r(educacion_basica)
local Media = r(educacion_media_superio)
local Superior = r(educacion_superior)
local Adultos = r(educacion_para_adultos)
local Posgrado = r(posgrado)
local OtrosEdu = r(Gasto_neto) - `Basica' - `Media' - `Superior' - `Adultos' - `Posgrado'

** 1.2 Otros gastos **
PEF, anio(`1') by(divCIEP) min(0) nographs
local PenBienestar = r(Pension_AM)
local OtrosGastos = r(Otros_gastos)
local Pensiones = r(Pensiones)
local Educacion = r(Educacion)
local Salud = r(Salud)
local Energía = r(Energia)
local Federalizado = r(Federalizado)

* salud_reparto = uso (SIM.do §0.8): presupuesto de salud por institución, con la misma partición que NTA.do §1 (sin inversión, que va en proporción a
* lo ya recibido, así que no cambia las partes). Sin el global, uso: el valor por omisión de SIM.do §0.8 desde el 28-dic-2026. *
if "$salud_reparto" == "" global salud_reparto "uso"
if !inlist("$salud_reparto", "bolsillo", "uso") {
	noisily _log aviso, tipo(IMPORTANTE) texto(`"PerfilesSim: salud_reparto = "$salud_reparto" no es bolsillo | uso"') ref("SIM.do §0.8") rojo
	exit 198
}
if "$salud_reparto" == "uso" {
	quietly PEF if anio == `1' & divCIEP == "Salud" & divSIM != "Inversión" & transf_gf == 0, anio(`1') base
	foreach par in "SalIMSS ramo==50" "SalISSSTE ramo==51" "SalPemDef inlist(ramo,52,7,13)" "SalSSA !inlist(ramo,50,51,52,7,13)" {
		gettoken nm cual : par
		quietly summarize gasto if `cual', meanonly
		local `nm' = r(sum)
	}
}

** 1.3 Infraestructura **
PEF if divCIEP == "Otras inversiones", anio(`1') by(entidad) min(0) nographs
local Aguas = r(Aguascalientes)
local BajaN = r(Baja_California)
local BajaS = r(Baja_California_Sur)
local Campe = r(Campeche)
local Coahu = r(Coahuila)
local Colim = r(Colima)
local Chiap = r(Chiapas)
local Chihu = r(Chihuahua)
local Ciuda = r(Ciudad_de_Mexico)
local Duran = r(Durango)
local Guana = r(Guanajuato)
local Guerr = r(Guerrero)
local Hidal = r(Hidalgo)
local Jalis = r(Jalisco)
local Estad = r(Estado_de_Mexico)
local Micho = r(Michoacan)
local Morel = r(Morelos)
local Nayar = r(Nayarit)
local Nuevo = r(Nuevo_Leon)
local Oaxac = r(Oaxaca)
local Puebl = r(Puebla)
local Quere = r(Queretaro)
local Quint = r(Quintana_Roo)
local SanLu = r(San_Luis_Potosi)
local Sinal = r(Sinaloa)
local Sonor = r(Sonora)
local Tabas = r(Tabasco)
local Tamau = r(Tamaulipas)
local Tlaxc = r(Tlaxcala)
local Verac = r(Veracruz)
local Yucat = r(Yucatan)
local Zacat = r(Zacatecas)
local InfraT = r(Gasto_neto)



**********************
***                ***
**# 2. Macros: LIF ***
***                ***
**********************
* Sin financiamiento (divLIF 10): con la LIF completa el grupo divSIM OTROSK
* absorbia el endeudamiento (~4% PIB; 2027: 2.22 vs 0.65 billones) y el perfil
* OTROSK —y con el AlCapital del Sankey— contaba la deuda como ingreso de
* capital (v8.3.0, 2026-09-12). Mismo filtro que FiscalGap §4.1: fuera el
* financiamiento, salvo divCIEP 8 (diferimiento de pagos), que es lo que
* queda en el grupo DEUDA para el perfil de abajo. *
LIF if divLIF != 10 | divCIEP == 8, anio(`1') by(divSIM) nographs min(0)
local recursos = r(divSIM)
* Niveles observados por grupo: r() de LIF (ya no escalares globales) *
foreach k of local recursos {
	local k7 = substr("`k'",1,7)
	if r(`k7') != . {
		local `k7' = r(`k7')
	}
}
local IngKPublicos = `FMP'+`PEMEX'+`CFE'+`IMSS'+`ISSSTE'



***************************
***                     ***
**# 3. Ajuste Población ***
***                     *** 
**************************
use if anio == `1' using `"${SIMROOT}/master/Poblaciontot.dta"', clear
local ajustepob = poblacion
noisily _log modulo "PerfilesSim  ·  perfiles de la política fiscal `1', ENIGH `anioenigh'" ref("CUAD-1 §4; runbook §9")
noisily _log linea "Población `1' (CONAPO): `=strtrim(string(`ajustepob', "%12.0fc"))' personas; factor de ajuste de la ENIGH a la población del año"



*************/
***        ***
**# 4. SCN ***
***        ***
**************
SCN, anio(`1') nographs
local PIN = scalar(PIN)
local ConHog = scalar(ConHog)
local Yl = scalar(Yl)
local MixK = scalar(MixK)
local RemSal = scalar(RemSal)
local ImpNetProduccionL = scalar(ImpNetProduccionL)
local ExNOpSoc = scalar(ExNOpSoc)
local ImpNet = scalar(ImpNet)



*********************************************/
***                                        ***
**# 5. Variables INGRESOS - GASTOS TOTALES ***
***                                        ***
**********************************************


** 5.3 Usar base de datos conciliada **
capture use "${SIMROOT}/master/`anioenigh'/households.dta", clear
if _rc != 0 {
	noisily run "${SIMROOT}/01_modulos/Expenditure.do" `anioenigh'
	noisily run `"${SIMROOT}/01_modulos/Households.do"' `anioenigh'
	use "${SIMROOT}/master/`anioenigh'/households.dta", clear	// Households.do deja en memoria la base de su último Sankey (r(111))
}
drop if folioviv == ""
capture drop ingconpension	// libro27: está en pesos de 2024; SIM.do §7 (y Web.Stata.do) la arman de nuevo en pesos del año

tabstat factor, stat(sum) f(%20.0fc) save
tempname pobenigh
matrix `pobenigh' = r(StatTotal)
replace factor = round(factor*`ajustepob'/`pobenigh'[1,1],1)
replace factor = round(factor,1)
capture g pob = 1


** 5.4 (+) Ingreso bruto **
Distribucion ingbrutotot, relativo(ingbrutotot) macro(`PIN')
label var ingbrutotot "Ingreso bruto total"
noisily _perfil_grupo ingbrutotot, anio(`1')


** 5.5 (-) Consumo total **
Distribucion gastoanualTOT, relativo(gastoanualTOT) macro(`ConHog')
label var gastoanualTOT "Consumo total"
noisily _perfil_grupo gastoanualTOT, anio(`1')


** 5.6 (*) Ingresos para el módulo ISR **
* ing_subor_isr: la remuneración de asalariados tal como sale de Households.do, en pesos del año de la encuesta, antes de llevarla al total del
*   Paquete en las líneas de abajo.
*   Por qué: ISR_Mod.do calcula el impuesto de ley de personas físicas como Households.do §11.2, sobre base_isr_pf, que está en esos pesos.
*   Cuándo cambió y quién lo aprobó: 30-dic-2026; encargo aprobado por Ricardo Cantú, con el método de personas físicas del 7-nov-2026.
*   Dónde se usa: solo ISR_Mod.do. Viaja con base_isr_pf en master/perfiles<año>.dta.
g double ing_subor_isr = ing_subor
label var ing_subor_isr "Remuneración de asalariados, pesos del año de la encuesta (ISR_Mod.do)"

Distribucion ing_bruto_tax, relativo(ing_bruto_tax) macro(`=`Yl'+`MixK'')
label var ing_bruto_tax "Ingresos laborales"
noisily _perfil_grupo ing_bruto_tax, anio(`1')

Distribucion ing_subor, relativo(ing_subor) macro(`=`RemSal'+`ImpNetProduccionL'')
label var ing_subor "Remuneración de asalariados"
noisily _perfil_grupo ing_subor, anio(`1')

Distribucion ing_bruto_tpm, relativo(ing_bruto_tpm) macro(`=`ExNOpSoc'+`ImpNet'-`IngKPublicos'')
label var ing_bruto_tpm "Ingresos de capital privado"
noisily _perfil_grupo ing_bruto_tpm, anio(`1')


****************************/
** (+) IMPUESTOS laborales **

** (+) ISR Asalariados **
Distribucion ISRAS, relativo(ISR_asalariados) macro(`ISRAS')
label var ISRAS "ISR (sueldos y salarios)"
noisily _perfil_grupo ISRAS, anio(`1')

** (+) ISR Personas Físicas **
Distribucion ISRPF, relativo(ISR_PF) macro(`ISRPF')
label var ISRPF "ISR (personas f{c i'}sicas)"
noisily _perfil_grupo ISRPF, anio(`1')

** (+) Cuotas obrero-patronal IMSS **
* La cifra de Hacienda se reparte como las cuotas que la ley cobra a cada quien, del patrón y del trabajador.
*   Qué hace: aplica CSS_IMSS_Ley.do a la base y los días de cada persona. De paso mide la tasa media de cada renglón del formulario del sitio
*     y la guarda en la característica IMSSTasas de master/perfiles<año>.dta: 21 números, los siete renglones por patrón, trabajador y
*     Gobierno Federal.
*   Qué significan los valores: los renglones de tasa única llevan la de la ley. Los que dependen del salario de cada quien (enfermedad y
*     maternidad de asegurados, y retiro, cesantía y vejez del patrón) llevan su cuota total entre la masa de salario base, en %, con dos
*     decimales. La cuota social lleva su total entre la UMA de los días de quien la recibe, en %, con dos decimales.
*   Pesos: los del año de la encuesta. La UMA, el salario mínimo y los factores de la cuota social los deja Households.do (§6).
*   Por qué: las tasas estaban escritas a mano en SIM.do §4.4 y eran las medias de 2021.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; orden de Ricardo Cantú del 28-dic-2026, aplicar la ley como está escrita.
*   Dónde se usa: CUOTAS, aquí; IMSSTasas, en SIM.do §4.4.
foreach k in IMSSUma IMSSSmg IMSSIsalud IMSSIretiro {
	local `k' : char _dta[`k']
	if real("``k''") >= . {
		noisily _log aviso, tipo(GATE) texto("PerfilesSim: households.dta de `anioenigh' es de una corrida anterior y no trae `k'; corre Households.do") rojo
		exit 459
	}
}
run "${SIMROOT}/01_modulos/CSS_IMSS_Ley.do" `1'		// la ley del año del Paquete
tempvar cotiza masa umas cuotasley
tempname Tmed tmasa
g byte `cotiza' = formal2 == 1
_cuotas_imss imssq1 imssq2 imssq3 imssq4 imssq5 imssq6 imssq7, base(sbc) dias(dias_cot) aplica(`cotiza') federal(`cotiza') ///
	uma(`IMSSUma') smg(`IMSSSmg') isalud(`IMSSIsalud') iretiro(`IMSSIretiro')
egen double `cuotasley' = rsum(imssq?P imssq?T)
Distribucion CUOTAS if formal2 == 1, relativo(`cuotasley') macro(`CUOTAS')
replace CUOTAS = 0 if CUOTAS == .

matrix `Tmed' = LSSPct \ (0, 0, 0)
g double `masa' = sbc*dias_cot if `cotiza'
summarize `masa' [fw=factor], meanonly
scalar `tmasa' = r(sum)
foreach celda in "1 1 P" "1 2 T" "1 3 F" "6 1 P" {
	local jq = word("`celda'", 1)
	local cq = word("`celda'", 2)
	local qq = word("`celda'", 3)
	summarize imssq`jq'`qq' [fw=factor], meanonly
	matrix `Tmed'[`jq',`cq'] = round(r(sum)/scalar(`tmasa')*100, .01)
}
g double `umas' = `IMSSUma'*dias_cot if imssq7F > 0 & imssq7F < .
summarize `umas' [fw=factor], meanonly
scalar `tmasa' = r(sum)
summarize imssq7F [fw=factor], meanonly
matrix `Tmed'[7,3] = round(r(sum)/scalar(`tmasa')*100, .01)
local tasas ""
forvalues j = 1/7 {
	forvalues c = 1/3 {
		local tasas "`tasas' `=strtrim(string(`Tmed'[`j',`c'], "%9.3f"))'"
	}
}
char _dta[IMSSTasas] "`=strtrim("`tasas'")'"
drop imssq?P imssq?T imssq?F
label var CUOTAS "Cuotas IMSS"
noisily _perfil_grupo CUOTAS, anio(`1')

** (+) Impuestos laborales **
egen laboral = rsum(ISRAS ISRPF CUOTAS)
replace laboral = 0 if laboral == .
Distribucion Laboral, relativo(laboral) macro(`=`ISRAS'+`ISRPF'+`CUOTAS'')
label var Laboral "Impuestos laborales"
noisily _perfil_grupo Laboral, anio(`1')



*************************************/
** (+) IMPUESTOS al capital privado **

** (+) ISR Personas Morales **
Distribucion ISRPM, relativo(ISR_PM) macro(`ISRPM')
label var ISRPM "ISR (personas morales)"
noisily _perfil_grupo ISRPM, anio(`1')

** (+) Otros de capital **
Distribucion OTROSK, relativo(ISR_PM) macro(`OTROSK')
label var OTROSK "Productos, derechos, aprovechamientos..."
noisily _perfil_grupo OTROSK, anio(`1')

** (+) Impuestos de capital privado **
Distribucion KPrivado, relativo(ISR_PM) macro(`=`OTROSK'+`ISRPM'')
label var KPrivado "Impuestos al capital privado"
noisily _perfil_grupo KPrivado, anio(`1')



******************************/
** (+) IMPUESTOS al consumo **

** (+) IVA **
Distribucion IVA, relativo(IVA) macro(`IVA')
label var IVA "IVA"
noisily _perfil_grupo IVA, anio(`1')

** (+) ISAN **
tempvar ISANH
g `ISANH' = ISAN
drop ISAN
Distribucion ISAN, relativo(`ISANH') macro(`ISAN')
label var ISAN "ISAN"
noisily _perfil_grupo ISAN, anio(`1')

** (+) IEPS (no petrolero) **
* ieps_relativo = producto (omisión): cada persona paga la parte que le toca de lo recaudado de cada producto, según lo que compra de él
*   (ieps_producto, Expenditure.do §6.2d). micro: un solo total ∝ el IEPS de ley de todas las categorías (IEPS), como hasta el 31-dic-2026; se
*   conserva para comparar. En los dos, el petrolero va ∝ gasolinas + diésel (base_iepsp), sin gas LP desde el 1-ene-2027, por decisión de Ricardo
*   Cantú (Households.do §12). proxy (v8.15.3): ∝ bebidas alcohólicas y ∝ compra de vehículos.
*   Por qué: con micro, cada producto pesa según lo que capta la encuesta y no según lo que se recauda.
*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú. Antes, 8.16b: CUAD-1 §8 bis ficha 4, FLAG 26/34.
*   Dónde se usa: IEPSNP e IEPSP de master/perfiles<año>.dta, de donde los leen TasasEfectivas.ado, el sitio, los Sankeys y FiscalGap (INCD*).
*   El mismo valor lo lee NTA.do §4. Sin la variable que pide, el módulo se detiene. *
if "$ieps_relativo" == "" global ieps_relativo "producto"
if !inlist("$ieps_relativo", "producto", "micro", "proxy") {
	noisily _log aviso, tipo(IMPORTANTE) texto(`"PerfilesSim: ieps_relativo = "$ieps_relativo" no es producto | micro | proxy"') ref("SIM.do §0.8b") rojo
	exit 198
}
local rel_iepsnp = cond("$ieps_relativo" == "producto", "ieps_producto", cond("$ieps_relativo" == "micro", "IEPS", "gas_pc_BebA"))
local rel_iepsp = cond("$ieps_relativo" == "proxy", "gas_pc_Vehi", "base_iepsp")
foreach v in `rel_iepsnp' `rel_iepsp' {
	capture confirm variable `v', exact
	if _rc != 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto("PerfilesSim: households.dta no trae `v', que pide ieps_relativo = $ieps_relativo; corre Expenditure.do y Households.do") rojo
		exit 459
	}
}
if "$ieps_relativo" != "producto" noisily _log aviso, tipo(FLAG) texto("PerfilesSim: ieps_relativo = $ieps_relativo: IEPS ∝ `rel_iepsnp' / `rel_iepsp', no por producto") ref("SIM.do §0.8b") rojo
Distribucion IEPSNP, relativo(`rel_iepsnp') macro(`IEPSNP')
label var IEPSNP "IEPS (no petrolero) ∝ `rel_iepsnp'"
noisily _perfil_grupo IEPSNP, anio(`1')

** (+) IEPS (petrolero) **
Distribucion IEPSP, relativo(`rel_iepsp') macro(`IEPSP')
label var IEPSP "IEPS (petrolero) ∝ `rel_iepsp'"
noisily _perfil_grupo IEPSP, anio(`1')

** (+) Importaciones **
Distribucion IMPORT, relativo(Importaciones) macro(`IMPORT')
label var IMPORT "Importaciones"
noisily _perfil_grupo IMPORT, anio(`1')

** (+) Impuestos al consumo **
egen consumo = rsum(IVA ISAN IEPSNP IEPSP IMPORT)
replace consumo = 0 if consumo == .
Distribucion Consumo, relativo(consumo) macro(`=`IEPSP'+`IEPSNP'+`IMPORT'+`ISAN'+`IVA'')
label var Consumo "Impuestos al consumo"
noisily _perfil_grupo Consumo, anio(`1')



*************************************
** (+) INGRESOS de capital público **

** (+) Fondo Mexicano del Petróleo **
Distribucion FMP, relativo(pob) macro(`=`FMP'')
label var FMP "FMP"
noisily _perfil_grupo FMP, anio(`1')

** (+) IMSS **
Distribucion IMSS, relativo(pob) macro(`=`IMSS'')
label var IMSS "IMSS"
noisily _perfil_grupo IMSS, anio(`1')

** (+) ISSSTE **
Distribucion ISSSTE, relativo(pob) macro(`=`ISSSTE'')
label var ISSSTE "ISSSTE"
noisily _perfil_grupo ISSSTE, anio(`1')

Distribucion Cuotas_ISSSTE, relativo(pob) macro(`=`Cuotas_ISSSTE'')
label var Cuotas_ISSSTE "Cuotas_ISSSTE"
noisily _perfil_grupo Cuotas_ISSSTE, anio(`1')

** (+) CFE **
Distribucion CFE, relativo(pob) macro(`=`CFE'')
label var CFE "CFE"
noisily _perfil_grupo CFE, anio(`1')

** (+) PEMEX **
Distribucion PEMEX, relativo(pob) macro(`=`PEMEX'')
label var PEMEX "PEMEX"
noisily _perfil_grupo PEMEX, anio(`1')

** (+) Impuestos y aportaciones **
capture drop ImpuestosAportaciones
egen ImpuestosAportaciones = rsum(ISRAS ISRPF CUOTAS ISRPM OTROSK IVA IEPSNP IEPSP ISAN IMPORT)
label var ImpuestosAportaciones "Impuestos y aportaciones"
noisily _perfil_grupo ImpuestosAportaciones, anio(`1')



**********************/
** (+) Gasto público **

** (-) Educacion **
replace nivel = "0" + nivel if length(nivel) == 1

* Educación básica *
if `anioenigh' == 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "03") & edad <= 18, stat(sum) f(%15.0fc) save
	matrix BasAlum = r(StatTotal)
	g educacion = `Basica'/BasAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "03") & edad <= 18
}
if `anioenigh' > 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad <= 18, stat(sum) f(%15.0fc) save
	matrix BasAlum = r(StatTotal)
	g educacion = `Basica'/BasAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad <= 18
}

* Educación media superior *
if `anioenigh' == 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "04" & nivel <= "06"), stat(sum) f(%15.0fc) save
	matrix MedAlum = r(StatTotal)
	replace educacion = `Media'/MedAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "04" & nivel <= "06")
}
if `anioenigh' > 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "08" & nivel <= "10"), stat(sum) f(%15.0fc) save
	matrix MedAlum = r(StatTotal)
	replace educacion = `Media'/MedAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "08" & nivel <= "10")
}

* Educación superior *
if `anioenigh' == 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "07" & nivel <= "08"), stat(sum) f(%15.0fc) save
	matrix SupAlum = r(StatTotal)
	replace educacion = `Superior'/SupAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "07" & nivel <= "08")
}
if `anioenigh' > 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "11" & nivel <= "12"), stat(sum) f(%15.0fc) save
	matrix SupAlum = r(StatTotal)
	replace educacion = `Superior'/SupAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "11" & nivel <= "12")
}

* Educación posgrado *
if `anioenigh' == 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & nivel == "09", stat(sum) f(%15.0fc) save
	matrix PosAlum = r(StatTotal)
	replace educacion = `Posgrado'/PosAlum[1,1] if asis_esc == "1" & tipoesc == "1" & nivel == "09"
}
if `anioenigh' > 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & nivel == "13", stat(sum) f(%15.0fc) save
	matrix PosAlum = r(StatTotal)
	replace educacion = `Posgrado'/PosAlum[1,1] if asis_esc == "1" & tipoesc == "1" & nivel == "13"
}


* Educación para adultos *
if `anioenigh' == 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "03") & edad > 18, stat(sum) f(%15.0fc) save
	matrix AduAlum = r(StatTotal)
	replace educacion = `Adultos'/AduAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "03") & edad > 18
}
if `anioenigh' > 2014 {
	tabstat factor if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad > 18, stat(sum) f(%15.0fc) save
	matrix AduAlum = r(StatTotal)
	replace educacion = `Adultos'/AduAlum[1,1] if asis_esc == "1" & tipoesc == "1" & (nivel >= "01" & nivel <= "07") & edad > 18
}

* Otros gastos educativos *
replace educacion = educacion + `OtrosEdu'/(BasAlum[1,1]+MedAlum[1,1]+SupAlum[1,1]+PosAlum[1,1]+AduAlum[1,1]) if educacion != 0
replace educacion = 0 if educacion == .

Distribucion Educacion, relativo(educacion) macro(`Educacion')
label var Educacion "Educación"
noisily _perfil_grupo Educacion, anio(`1')

** (-) Salud **
* salud_reparto = uso: el presupuesto de cada institución, según SaludUso.ado; bolsillo: ∝ gas_pc_Salu *
local relSalud "gas_pc_Salu"
if "$salud_reparto" == "uso" {
	noisily SaludUso, anio(`anioenigh')
	tempvar relSalud
	g double `relSalud' = `SalIMSS'*uso_imss + `SalISSSTE'*uso_issste + `SalSSA'*uso_ssa + `SalPemDef'*uso_pemdef
}
Distribucion Salud, relativo(`relSalud') macro(`Salud')
if "$salud_reparto" == "uso" {
	quietly summarize Salud [fw=factor], meanonly
	noisily _log gate, texto("Σ Salud por uso = PEF `1'") a(`=r(sum)') b(`Salud')
}
label var Salud "Salud"
noisily _perfil_grupo Salud, anio(`1') //poblacion(defunciones)

** (-) Pension Bienestar **
capture rename ing_PAM ing_pam
replace ing_pam = 0 if ing_pam == .
capture g discapacidad = disc_camin != "4" | disc_ver != "4" | disc_brazo != "4" | disc_apren != "4" | disc_oir != "4" | disc_vest != "4" | disc_habla != "4" | disc_act != "4"
if _rc != 0 {
	g discapacidad = 0
}

tabstat factor if (edad >= 65 |  discapacidad == 1) & ing_pam != 0, stat(sum) f(%20.0fc) save
matrix POBLACION68 = r(StatTotal)

capture drop Pension_AM
g Pension_AM = `PenBienestar'/POBLACION68[1,1] if (edad >= 65 |  discapacidad == 1) & ing_pam != 0
replace Pension_AM = 0 if Pension_AM == .
tabstat Pension_AM [fw=factor], stat(sum) f(%20.0fc)

Distribucion Pension_AM, relativo(ing_pam) macro(`PenBienestar')
label var Pension_AM "Pensi{c o'}n para adultos mayores"
noisily _perfil_grupo Pension_AM, anio(`1')

** (-) Pensiones **
capture drop ing_jubila_pub
g ing_jubila_pub = ing_jubila if jubilado == 1
replace ing_jubila_pub = 0 if ing_jubila_pub == .
*replace ing_jubila_pub = ing_jubila_pub + Pension_AM

capture drop Pensiones
Distribucion Pensiones, relativo(ing_jubila_pub) macro(`Pensiones')
replace Pensiones = Pensiones //+ Pension_AM
label var Pensiones "Pensiones"
noisily _perfil_grupo Pensiones, anio(`1')



**********************
** (-) Otros gastos **

** (-) Inversión **
g entidad = substr(folioviv,1,2)
destring entidad, replace
local j = 1
foreach k in Aguas BajaN BajaS Campe Coahu Colim Chiap Chihu Ciuda Duran Guana ///
	Guerr Hidal Jalis Estad Micho Morel Nayar Nuevo Oaxac Puebl Quere Quint ///
	SanLu Sinal Sonor Tabas Tamau Tlaxc Verac Yucat Zacat {

	tempvar factor_`k'
	g `factor_`k'' = factor if entidad == `j'
	Distribucion Infra_`k', relativo(`factor_`k'') macro(``k'')
	local ++j
}
egen infra_entidad = rsum(Infra_*)
Distribucion Otras_inversiones, relativo(infra_entidad) macro(`InfraT')
label var Otras_inversiones "Otras inversiones"
noisily _perfil_grupo Otras_inversiones, anio(`1')

** (-) Otros gastos **
Distribucion Otros_gastos, relativo(pob) macro(`=`OtrosGastos'')
label var Otros_gastos "Otros gastos"
noisily _perfil_grupo Otros_gastos, anio(`1')

** (-) Energía **
Distribucion Energia, relativo(pob) macro(`=`Energía'')
label var Energia "Energia"
noisily _perfil_grupo Energia, anio(`1')

** (-) Otras Participaciones y Aportaciones **
Distribucion Federalizado, relativo(pob) macro(`=`Federalizado'')
label var Federalizado "Participaciones y otras aportaciones"
noisily _perfil_grupo Federalizado, anio(`1')


** (=) Deuda **
Distribucion DEUDA, relativo(pob) macro(`=`DEUDA'')
label var DEUDA "Deuda"
noisily _perfil_grupo DEUDA, anio(`1')


*****************************
** (-) Ingreso B{c a'}sico **
g IngBasico = 0.00000000000000000001
label var IngBasico "Ingreso b{c a'}sico"
noisily _perfil_grupo IngBasico, anio(`1')





****************/
***           ***
*** 7. SANKEY ***
***           ***
/****************
foreach k in grupoedad sexo decil rural escol {
	run "Sankey.do" `k' `1'
}




***********************/
**# 7 DATOS ABIERTOS ***
/***********************
if "$nographs" == "" & "`nographs'" != "nographs" & `anio' == `1' {
	DatosAbiertos XNA0120_s, pibvp(`ISRAS')		//    ISR salarios
	DatosAbiertos XNA0120_f, pibvp(`ISRPF')		//    ISR PF
	DatosAbiertos XNA0120_m, pibvp(`ISRPM')		//    ISR PM
	DatosAbiertos XKF0114, pibvp(`CUOTAS')		//    Cuotas IMSS
	DatosAbiertos XAB1120, pibvp(`IVA')		//    IVA
	DatosAbiertos XNA0141, pibvp(`ISAN')		//    ISAN
	DatosAbiertos XAB2122, pibvp(`IEPSP')		//    IEPS petrolero
	DatosAbiertos XAB2213, pibvp(`IEPSNP')		//    IEPS no petrolero
	DatosAbiertos XNA0136, pibvp(`IMPORT')		//    Importaciones
	DatosAbiertos FMP_Derechos, pibvp(`FMP')	//    FMP_Derechos
	DatosAbiertos XAB2110, pibvp(`PEMEX')		//    Ingresos propios Pemex
	DatosAbiertos XOA0115, pibvp(`CFE')		//    Ingresos propios CFE
	DatosAbiertos XKF0179, pibvp(`IMSS')		//    Ingresos propios IMSS
	DatosAbiertos XOA0120, pibvp(`ISSSTE')		//    Ingresos propios ISSSTE
	DatosAbiertos OtrosIngresosC, pibvp(`OTROSK')	//    Ingresos propios ISSSTE
}





***********/
***      ***
*** SAVE ***
***      ***
************
capture drop __*
compress
keep ISRAS ISRPF CUOTAS ISRPM OTROSK FMP PEMEX CFE IMSS ISSSTE IVA IEPSNP IEPSP ISAN IMPORT /// Ingresos
	Pension* Educacion Salud IngBasico Pension_AM Otros_gastos Otras_inversiones Federalizado Energia infra_entidad /// Gastos
	folio* numren edad sexo factor decil escol formal* ingbrutotot rural grupoedad /// PerfilDeVida.ado
	disc* gas_pc_Salu asis_esc tipoesc nivel inst_* ing_jubila jubilado /// GastoPC.ado
	sbc dias_cot cuotasTPF infonavit deduc_isr ing_bruto_tax *_tpm exen_tot prop* ing_subor base_isr_pf ing_subor_isr // ISR_Mod.do (infonavit: FLAG-5 v8.14, cuotasTPF del web = batch; dias_cot: días cotizados, Households.do §6.1, 29-dic-2026; base_isr_pf e ing_subor_isr: ISR de personas físicas, 30-dic-2026)
save "${SIMROOT}/master/perfiles`1'.dta", replace




*****************************************************/
***                                               ***
**# 8 PROMEDIO DE RÉPLICAS (escenario base de FiscalGap) ***
***                                               ***
******************************************************
* Cada PerfilDeVida con bootstrap(B > 1) deja B réplicas por año en
* users/$id/bootstraps/B/<var>REC.dta (la réplica 0, muestra completa, no se guarda
* en ese archivo). FiscalGap no debe leer una réplica suelta ni promediar en cada
* llamada: aquí se colapsan UNA vez a su promedio por (modulo, anio, aniobase) y se
* guardan como <var>RECprom.dta en la misma carpeta (un collapse por variable; cero
* réplicas adicionales). Con B = 1 el promedio es la única pasada. *
if "$bootstrap" == "" {
	noisily _log aviso, tipo(IMPORTANTE) texto("PerfilesSim: falta la global bootstrap (SIM.do §0.2, global bootstrap 250)") rojo
	exit 198
}
local dirboot `"${SIMROOT}/users/$id/bootstraps/$bootstrap"'
local recs : dir `"`dirboot'"' files "*REC.dta", respectcase
preserve
local nprom 0
foreach f of local recs {
	use `"`dirboot'/`f'"', clear
	capture drop __*
	collapse (mean) estimacion contribuyentes poblacion montopc contribuyentes_*, by(modulo anio aniobase)
	g int replicas = $bootstrap
	label var replicas "R{c e'}plicas bootstrap promediadas"
	save `"`dirboot'/`=subinstr("`f'", "REC.dta", "RECprom.dta", 1)'"', replace
	local ++nprom
}
restore
noisily _log aviso, tipo(Salida) texto("promedio de réplicas (B = $bootstrap): `nprom' archivos *RECprom.dta en users/$id/bootstraps/$bootstrap/") ref("FiscalGap §4.2")
