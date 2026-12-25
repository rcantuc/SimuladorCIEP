******************************************
****                                  ****
****        PERFILES FISCALES         ****
****    INFORMACION POR INDIVIDUOS    ****
****                                  ****
******************************************
** §1 Propósito (procedencia: SIM.do §3.3 «Perfiles de la política económica actual (Paquete Económico)»; secciones §1–§8 de este archivo; README.md
**   «Opciones globales», bootstrap): perfiles de la política económica actual (Paquete Económico): reparte a las personas de la ENIGH armonizada los
**   agregados del PEF (§1 macros: educación, otros gastos, infraestructura) y de la LIF (§2) del año del Paquete, ajusta la población (§3) y el SCN (§4),
**   construye las variables de ingresos y gastos totales por persona (§5) y promedia las réplicas bootstrap de Simulador en
**   users/<id>/bootstraps/<bootstrap>/<var>RECprom.dta (§8), que es lo que lee FiscalGap (sin fallback: si falta, aborta con la receta).
** §6 Salidas (procedencia: README.md «Opciones globales», bootstrap; runbook §12 inventario «users/ricardo/bootstraps»):
**   | Archivo / JSON / figura | Qué contiene | Quién lo consume | Check de CI que lo protege |
**   | users/<id>/bootstraps/<bootstrap>/<var>RECprom.dta | promedio de las réplicas bootstrap de cada variable (perfil, incidencia, ciclo, proyección) | FiscalGap (sin fallback); viajan al VPS en la Fase 3b-bis de publicar-vps.sh | sin protección automática — gate humano (la corrida completa; FiscalGap aborta si faltan) |
**   | master/perfiles<anioPE>.dta | base por persona del año del Paquete | GastoPC, TasasEfectivasEntidad, SankeySF, CicloEntidad | sin protección automática — gate humano |
** §9 Específico de México (procedencia: 02_governance/metodo/cap0-requerimientos.md §0.3 «Reparto de sector a persona»):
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
noisily Simulador ingbrutotot if ingbrutotot != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ingbrutotot, hogar(folioviv foliohog) factor(factor)


** 5.5 (-) Consumo total **
Distribucion gastoanualTOT, relativo(gastoanualTOT) macro(`ConHog')
label var gastoanualTOT "Consumo total"
noisily Simulador gastoanualTOT if gastoanualTOT != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini gastoanualTOT, hogar(folioviv foliohog) factor(factor)


** 5.6 (*) Ingresos para el módulo ISR **
Distribucion ing_bruto_tax, relativo(ing_bruto_tax) macro(`=`Yl'+`MixK'')
label var ing_bruto_tax "Ingresos laborales"
noisily Simulador ing_bruto_tax if ing_bruto_tax != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ing_bruto_tax, hogar(folioviv foliohog) factor(factor)

Distribucion ing_subor, relativo(ing_subor) macro(`=`RemSal'+`ImpNetProduccionL'')
label var ing_subor "Remuneración de asalariados"
noisily Simulador ing_subor if ing_subor != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ing_subor, hogar(folioviv foliohog) factor(factor)

Distribucion ing_bruto_tpm, relativo(ing_bruto_tpm) macro(`=`ExNOpSoc'+`ImpNet'-`IngKPublicos'')
label var ing_bruto_tpm "Ingresos de capital privado"
noisily Simulador ing_bruto_tpm if ing_bruto_tpm != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ing_bruto_tpm, hogar(folioviv foliohog) factor(factor)


****************************/
** (+) IMPUESTOS laborales **

** (+) ISR Asalariados **
Distribucion ISRAS, relativo(ISR_asalariados) macro(`ISRAS')
label var ISRAS "ISR (sueldos y salarios)"
noisily Simulador ISRAS if ISRAS != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ISRAS, hogar(folioviv foliohog) factor(factor)

** (+) ISR Personas Físicas **
Distribucion ISRPF, relativo(ISR_PF) macro(`ISRPF')
label var ISRPF "ISR (personas f{c i'}sicas)"
noisily Simulador ISRPF if ISRPF != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ISRPF, hogar(folioviv foliohog) factor(factor)

** (+) Cuotas obrero-patronal IMSS **
Distribucion CUOTAS if formal2 == 1, relativo(cuotasTP) macro(`CUOTAS')
replace CUOTAS = 0 if CUOTAS == .
label var CUOTAS "Cuotas IMSS"
noisily Simulador CUOTAS if CUOTAS != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini CUOTAS, hogar(folioviv foliohog) factor(factor)

** (+) Impuestos laborales **
egen laboral = rsum(ISRAS ISRPF CUOTAS)
replace laboral = 0 if laboral == .
Distribucion Laboral, relativo(laboral) macro(`=`ISRAS'+`ISRPF'+`CUOTAS'')
label var Laboral "Impuestos laborales"
noisily Simulador Laboral if Laboral != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Laboral, hogar(folioviv foliohog) factor(factor)



*************************************/
** (+) IMPUESTOS al capital privado **

** (+) ISR Personas Morales **
Distribucion ISRPM, relativo(ISR_PM) macro(`ISRPM')
label var ISRPM "ISR (personas morales)"
noisily Simulador ISRPM if ISRPM != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ISRPM, hogar(folioviv foliohog) factor(factor)

** (+) Otros de capital **
Distribucion OTROSK, relativo(ISR_PM) macro(`OTROSK')
label var OTROSK "Productos, derechos, aprovechamientos..."
noisily Simulador OTROSK if OTROSK != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini OTROSK, hogar(folioviv foliohog) factor(factor)

** (+) Impuestos de capital privado **
Distribucion KPrivado, relativo(ISR_PM) macro(`=`OTROSK'+`ISRPM'')
label var KPrivado "Impuestos al capital privado"
noisily Simulador KPrivado if KPrivado != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini KPrivado, hogar(folioviv foliohog) factor(factor)



******************************/
** (+) IMPUESTOS al consumo **

** (+) IVA **
Distribucion IVA, relativo(IVA) macro(`IVA')
label var IVA "IVA"
noisily Simulador IVA if IVA != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini IVA, hogar(folioviv foliohog) factor(factor)

** (+) ISAN **
tempvar ISANH
g `ISANH' = ISAN
drop ISAN
Distribucion ISAN, relativo(`ISANH') macro(`ISAN')
label var ISAN "ISAN"
noisily Simulador ISAN if ISAN != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ISAN, hogar(folioviv foliohog) factor(factor)

** (+) IEPS (no petrolero) **
* 8.16b (ieps_relativo = micro; CUAD-1 §8 bis ficha 4, FLAG 26/34): el IEPS no petrolero se reparte ∝ IEPS micro por categoria (Expenditure §6:
* alcohol, tabaco, bebidas, alimentos, telecom, juegos) y el petrolero ∝ gasolinas + combustibles (base_iepsp, de consumption_categ_ieps_pc; como
* TasasEfectivasMicro). Con proxy (v8.15.3): ∝ bebidas alcoholicas y ∝ compra de vehiculos. Lo que sale de aqui es lo que llega a INCD*. *
if "$ieps_relativo" == "" global ieps_relativo "micro"
if "$ieps_relativo" == "micro" {
	capture confirm variable IEPS
	if _rc != 0 {
		noisily _log aviso, tipo(FLAG) texto("PerfilesSim: households.dta sin IEPS/base_iepsp (anterior a 8.16b); ieps_relativo cae a proxy") ref("CUAD-1 §4.0") rojo
		global ieps_relativo "proxy"
	}
}
local rel_iepsnp = cond("$ieps_relativo" == "micro", "IEPS", "gas_pc_BebA")
local rel_iepsp = cond("$ieps_relativo" == "micro", "base_iepsp", "gas_pc_Vehi")
if "$ieps_relativo" != "micro" noisily di as err "  FLAG PerfilesSim (ieps_relativo = $ieps_relativo): IEPS repartido ∝ `rel_iepsnp' / `rel_iepsp' (proxy de v8.15.3), no ∝ el bien gravado."
Distribucion IEPSNP, relativo(`rel_iepsnp') macro(`IEPSNP')
label var IEPSNP "IEPS (no petrolero) ∝ `rel_iepsnp'"
noisily Simulador IEPSNP if IEPSNP != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini IEPSNP, hogar(folioviv foliohog) factor(factor)

** (+) IEPS (petrolero) **
Distribucion IEPSP, relativo(`rel_iepsp') macro(`IEPSP')
label var IEPSP "IEPS (petrolero) ∝ `rel_iepsp'"
noisily Simulador IEPSP if IEPSP != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini IEPSP, hogar(folioviv foliohog) factor(factor)

** (+) Importaciones **
Distribucion IMPORT, relativo(Importaciones) macro(`IMPORT')
label var IMPORT "Importaciones"
noisily Simulador IMPORT if IMPORT != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini IMPORT, hogar(folioviv foliohog) factor(factor)

** (+) Impuestos al consumo **
egen consumo = rsum(IVA ISAN IEPSNP IEPSP IMPORT)
replace consumo = 0 if consumo == .
Distribucion Consumo, relativo(consumo) macro(`=`IEPSP'+`IEPSNP'+`IMPORT'+`ISAN'+`IVA'')
label var Consumo "Impuestos al consumo"
noisily Simulador Consumo if Consumo != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Consumo, hogar(folioviv foliohog) factor(factor)



*************************************
** (+) INGRESOS de capital público **

** (+) Fondo Mexicano del Petróleo **
Distribucion FMP, relativo(pob) macro(`=`FMP'')
label var FMP "FMP"
noisily Simulador FMP if FMP != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini FMP, hogar(folioviv foliohog) factor(factor)

** (+) IMSS **
Distribucion IMSS, relativo(pob) macro(`=`IMSS'')
label var IMSS "IMSS"
noisily Simulador IMSS if IMSS != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini IMSS, hogar(folioviv foliohog) factor(factor)

** (+) ISSSTE **
Distribucion ISSSTE, relativo(pob) macro(`=`ISSSTE'')
label var ISSSTE "ISSSTE"
noisily Simulador ISSSTE if ISSSTE != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ISSSTE, hogar(folioviv foliohog) factor(factor)

Distribucion Cuotas_ISSSTE, relativo(pob) macro(`=`Cuotas_ISSSTE'')
label var Cuotas_ISSSTE "Cuotas_ISSSTE"
noisily Simulador Cuotas_ISSSTE if Cuotas_ISSSTE != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Cuotas_ISSSTE, hogar(folioviv foliohog) factor(factor)

** (+) CFE **
Distribucion CFE, relativo(pob) macro(`=`CFE'')
label var CFE "CFE"
noisily Simulador CFE if CFE != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini CFE, hogar(folioviv foliohog) factor(factor)

** (+) PEMEX **
Distribucion PEMEX, relativo(pob) macro(`=`PEMEX'')
label var PEMEX "PEMEX"
noisily Simulador PEMEX if PEMEX != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini PEMEX, hogar(folioviv foliohog) factor(factor)

** (+) Impuestos y aportaciones **
capture drop ImpuestosAportaciones
egen ImpuestosAportaciones = rsum(ISRAS ISRPF CUOTAS ISRPM OTROSK IVA IEPSNP IEPSP ISAN IMPORT)
label var ImpuestosAportaciones "Impuestos y aportaciones"
noisily Simulador ImpuestosAportaciones if ImpuestosAportaciones != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini ImpuestosAportaciones, hogar(folioviv foliohog) factor(factor)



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
noisily Simulador Educacion if Educacion != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Educacion, hogar(folioviv foliohog) factor(factor)

** (-) Salud **
Distribucion Salud, relativo(gas_pc_Salu) macro(`Salud')
label var Salud "Salud"
noisily Simulador Salud if Salud != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap) //poblacion(defunciones)
noisily Gini Salud, hogar(folioviv foliohog) factor(factor)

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
noisily Simulador Pension_AM if Pension_AM != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Pension_AM, hogar(folioviv foliohog) factor(factor)

** (-) Pensiones **
capture drop ing_jubila_pub
g ing_jubila_pub = ing_jubila if jubilado == 1
replace ing_jubila_pub = 0 if ing_jubila_pub == .
*replace ing_jubila_pub = ing_jubila_pub + Pension_AM

capture drop Pensiones
Distribucion Pensiones, relativo(ing_jubila_pub) macro(`Pensiones')
replace Pensiones = Pensiones //+ Pension_AM
label var Pensiones "Pensiones"
noisily Simulador Pensiones if Pensiones != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Pensiones, hogar(folioviv foliohog) factor(factor)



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
noisily Simulador Otras_inversiones if Otras_inversiones != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Otras_inversiones, hogar(folioviv foliohog) factor(factor)

** (-) Otros gastos **
Distribucion Otros_gastos, relativo(pob) macro(`=`OtrosGastos'')
label var Otros_gastos "Otros gastos"
noisily Simulador Otros_gastos if Otros_gastos != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Otros_gastos, hogar(folioviv foliohog) factor(factor)

** (-) Energía **
Distribucion Energia, relativo(pob) macro(`=`Energía'')
label var Energia "Energia"
noisily Simulador Energia if Energia != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Energia, hogar(folioviv foliohog) factor(factor)

** (-) Otras Participaciones y Aportaciones **
Distribucion Federalizado, relativo(pob) macro(`=`Federalizado'')
label var Federalizado "Participaciones y otras aportaciones"
noisily Simulador Federalizado if Federalizado != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini Federalizado, hogar(folioviv foliohog) factor(factor)


** (=) Deuda **
Distribucion DEUDA, relativo(pob) macro(`=`DEUDA'')
label var DEUDA "Deuda"
noisily Simulador DEUDA if DEUDA != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini DEUDA, hogar(folioviv foliohog) factor(factor)


*****************************
** (-) Ingreso B{c a'}sico **
g IngBasico = 0.00000000000000000001
label var IngBasico "Ingreso b{c a'}sico"
noisily Simulador IngBasico if IngBasico != 0 [fw=factor], aniope(`1') aniovp(`1') reboot bootstrap($bootstrap)
noisily Gini IngBasico, hogar(folioviv foliohog) factor(factor)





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
	folio* numren edad sexo factor decil escol formal* ingbrutotot rural grupoedad /// Perfiles.ado
	disc* gas_pc_Salu asis_esc tipoesc nivel inst_* ing_jubila jubilado /// GastoPC.ado
	sbc cuotasTPF infonavit deduc_isr ing_bruto_tax *_tpm exen_tot prop* ing_subor // ISR_Mod.do (infonavit: FLAG-5 v8.14, cuotasTPF del web = batch)
save "${SIMROOT}/master/perfiles`1'.dta", replace




*****************************************************/
***                                               ***
**# 8 PROMEDIO DE RÉPLICAS (escenario base de FiscalGap) ***
***                                               ***
******************************************************
* Cada Simulador con bootstrap(B > 1) deja B réplicas por año en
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
