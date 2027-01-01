****
**** SIMULADOR FISCAL CIEP
**** Ricardo Cantú Calderón
**** ricardocantu@ciep.mx
**** 12 de septiembre de 2026
****
clear all
macro drop _all
capture log close _all
set type double					// el resultado no depende de profile.do ni de la preferencia guardada en cada Stata (sin esto, un Stata nuevo arranca en float)
timer on 1



***
**# 0. SET UP
***

** 0.1 Directorios de trabajo (uno por computadora)
if "`c(username)'" == "ricardo" {						// Mac
	sysdir set SITE "/Users/ricardo/Library/CloudStorage/Dropbox-CIEP/Ricardo Cantú/CIEP_Simuladores/SimuladorCIEP/"
}
else {
	sysdir set SITE "/SIM/OUT/current/"
}
global SIMROOT = substr("`c(sysdir_site)'", 1, length("`c(sysdir_site)'") - 1)	// RAIZ DEL PROYECTO (sin diagonal final); SITE se conserva para el adopath
adopath ++ "${SIMROOT}/00_comandos"				// los comandos del repo, al frente del adopath
cd "${SIMROOT}/users/$id"


** Parámetros iniciales
scalar aniovp = 2027								// ANIO VALOR PRESENTE
scalar anioPE = 2027								// ANIO PAQUETE ECONÓMICO
scalar anioenigh = 2024								// ANIO ENIGH

global id = "{{idSession}}"							// IDENTIFICADOR DEL USUARIO — string POR DISEÑO (id alfanumérico de sesión: paths y nombres de archivo)
global paqueteEconomico "CGPE 2027"					// POLÍTICA FISCAL

** Opciones
global nographs "nographs"							// SUPRIMIR GRAFICAS
global output "output"								// ARCHIVO DE SALIDA (WEB)
global bootstrap "250"								// RÉPLICAS del escenario base que lee FiscalGap (SIM.do §0.2)
global idbase "ricardo"								// ESCENARIO BASE: users/ricardo/bootstraps/$bootstrap/*RECprom.dta (publicar-vps.sh Fase 3b-bis)
global algebra "algebra"							// v8.12 fase 2b: forma cerrada en FiscalGap §3 y GastoPC §3-6 (misma .ado que el batch). ENCENDIDO desde v8.12.0 (decisión 2026-10-18); "" = ruta micro de siempre

if "$output" != "" {
	capture mkdir "${SIMROOT}/users/$id"
	quietly log using `"${SIMROOT}/users/$id/output.txt"', replace text name(output)
	quietly log off output
}



**/
**# 2. ECONOMÍA
***
* Horizonte macro 2026-2032 (v8.3.0): anioPE=2027 como base y anioPE+5=2032
* como fin de FiscalGap. Los 7 placeholders son los 7 inputs del marco del
* sitio (index.php) y los 7 valores de CRECPIB/CRECDEF en output.do —
* contrato POSICIONAL: mover el horizonte = mover los tres a la vez.
global pib2026 = {{CRECPIB2026}}
global pib2027 = {{CRECPIB2027}}
global pib2028 = {{CRECPIB2028}}
global pib2029 = {{CRECPIB2029}}
global pib2030 = {{CRECPIB2030}}
global pib2031 = {{CRECPIB2031}}
global pib2032 = {{CRECPIB2032}}

global def2026 = {{CRECDEF2026}}
global def2027 = {{CRECDEF2027}}
global def2028 = {{CRECDEF2028}}
global def2029 = {{CRECDEF2029}}
global def2030 = {{CRECDEF2030}}
global def2031 = {{CRECDEF2031}}
global def2032 = {{CRECDEF2032}}

global inf2026 = 3.8								// CRECIMIENTO ANUAL INFLACIÓN (CGPE 2027)
global inf2027 = 3.2								// <-- AGREGAR O QUITAR AÑOS
global inf2028 = 3.0
global inf2029 = 3.0
global inf2030 = 3.0
global inf2031 = 3.0
global inf2032 = 3.0



**/
**# 3. SISTEMA FISCAL
***

** 3.1 Ley de Ingresos de la Federación
noisily LIF if divLIF != 10, anio(`=anioPE') by(divSIM) $update $nographs 		///
	title("Ingresos presupuestarios") 					/// Cambiar título
	desde(2016) 							/// Año de inicio PROMEDIO
	min(0) 									/// Mínimo 0% del PIB (no negativo)
	rows(2)									//  Número de filas en la leyenda
rename divSIM divCODE
decode divCODE, g(divSIM) 
collapse (sum) recaudacion, by(anio divSIM) fast
save `"${SIMROOT}/users/$id/LIF.dta"', replace	


** 3.1.1 Parámetros: Ingresos **
* INVARIANTE (v8.1.0): params de interfaz NUMÉRICOS — se declaran SIN comillas
* y ambos flujos entregan numérico (local vía `escalar` en SIM.do, web vía este
* template). Un placeholder sin sustituir truena en SINTAXIS, visible — mejor
* que el missing silencioso del contrato string viejo. NO reintroducir real()
* ni comillas (consumidores: FiscalGap, SankeySF, TasasEfectivas, output.do).
scalar ISRASPIB       = {{INGRESOS0}}				// ISR (asalariados)
scalar ISRPFPIB       = {{INGRESOS1}}				// ISR (personas f{c i'}sicas)
scalar CUOTASPIB      = {{INGRESOS2}}				// Cuotas (IMSS)

scalar ISRPMPIB       = {{INGRESOS4}}				// ISR (personas morales)
scalar OTROSKPIB      = {{INGRESOS5}}				// Productos, derechos, aprovech.

scalar FMPPIB         = {{INGRESOS15}}				// Fondo Mexicano del Petróleo
scalar PEMEXPIB       = {{INGRESOS16}}				// Organismos y empresas (Pemex)
scalar CFEPIB         = {{INGRESOS17}}				// Organismos y empresas (CFE)
scalar IMSSPIB        = {{INGRESOS13}}				// Organismos y empresas (IMSS)
scalar ISSSTEPIB      = {{INGRESOS14}}				// Organismos y empresas (ISSSTE)

scalar IVAPIB         = {{INGRESOS7}}				// IVA
scalar ISANPIB        = {{INGRESOS8}}				// ISAN
scalar IEPSNPPIB      = {{INGRESOS9}}				// IEPS (no petrolero)
scalar IEPSPPIB       = {{INGRESOS10}}				// IEPS (petrolero)
scalar IMPORTPIB      = {{INGRESOS11}}				// Importaciones


** 3.1.2 Parámetros: ISR **
* Tarifa del ISR (matriz ISR) y tabla del subsidio para el empleo (matriz SE).
*   Qué hace: 01_modulos/ISR_Tarifa.do define las dos con sus valores por omisión; es el único lugar donde se escriben los límites y
*     las cuotas fijas (antes estaban aquí y otra vez en SIM.do §4.2). Después entra lo que la persona escribió en el formulario.
*   Qué significan los valores: las llaves ISRTASA0 a ISRTASA10 son la tasa de cada tramo de la tarifa, en por ciento (columna 4 de
*     ISR); las llaves SE0 a SE10, el subsidio anual de cada tramo, en pesos (columna 3 de SE). Sin comillas, como en 3.1.1: una
*     llave sin sustituir truena en sintaxis.
*   Cuándo cambió y quién lo aprobó: 29-dic-2026; método aprobado por Ricardo Cantú el 28-dic-2026.
*   Dónde se usa: ISR_Mod.do (3.1.6) y output.do (llaves ISRTASA, ISRCUFI e ISRSUBS).
run "${SIMROOT}/01_modulos/ISR_Tarifa.do"
matrix ISR[1,4]  = {{ISRTASA0}}
matrix ISR[2,4]  = {{ISRTASA1}}
matrix ISR[3,4]  = {{ISRTASA2}}
matrix ISR[4,4]  = {{ISRTASA3}}
matrix ISR[5,4]  = {{ISRTASA4}}
matrix ISR[6,4]  = {{ISRTASA5}}
matrix ISR[7,4]  = {{ISRTASA6}}
matrix ISR[8,4]  = {{ISRTASA7}}
matrix ISR[9,4]  = {{ISRTASA8}}
matrix ISR[10,4] = {{ISRTASA9}}
matrix ISR[11,4] = {{ISRTASA10}}

matrix SE[1,3]   = {{SE0}}
matrix SE[2,3]   = {{SE1}}
matrix SE[3,3]   = {{SE2}}
matrix SE[4,3]   = {{SE3}}
matrix SE[5,3]   = {{SE4}}
matrix SE[6,3]   = {{SE5}}
matrix SE[7,3]   = {{SE6}}
matrix SE[8,3]   = {{SE7}}
matrix SE[9,3]   = {{SE8}}
matrix SE[10,3]  = {{SE9}}
matrix SE[11,3]  = {{SE10}}

* Artículo 151, último párrafo (LISR) *
*            Ex. SS.MM.	Ex. 	% ing. gravable		% Informalidad PF	% Informalidad Salarios
matrix	DED	= 	({{DED0}},	{{DED1}}, 	{{DED2}}, 		{{DED3}})

* Artículo 9, primer párrafo (LISR) * 
*   Sin informalidad de personas morales: salió del formulario el 31-dic-2026; lo decidió Ricardo Cantú el 30-dic-2026 (SIM.do §4.3).
*           Tasa ISR PM.
matrix PM	= ({{ISRMORA0}})


** 3.1.3 Parámetros: IMSS e ISSSTE **
* CSS_IMSS: lo que pidió la persona. Los valores por omisión son las tasas de la ley del año del Paquete (SIM.do §4.4, 1-ene-2027); en los
*   renglones que dependen del salario de cada quien, la tasa media. ISR_Mod.do multiplica la cuota de ley por tasa pedida / tasa vigente. *
matrix CSS_IMSS = ///
///	PATRONES		TRABAJADORES			GOBIERNO FEDERAL
	({{CSSIMSS0}},		{{CSSIMSS1}},			{{CSSIMSS2}}	\   /// Enfermedad y maternidad, asegurados (Tgmasg*)
	{{CSSIMSS3}},		{{CSSIMSS4}},			{{CSSIMSS5}}	\   /// Enfermedad y maternidad, pensionados (Tgmpen*)
	{{CSSIMSS6}},		{{CSSIMSS7}},			{{CSSIMSS8}}	\   /// Invalidez y vida (Tinvyvida*)
	{{CSSIMSS9}},		{{CSSIMSS10}},			{{CSSIMSS11}}	\   /// Riesgos de trabajo (Triesgo*)
	{{CSSIMSS12}},		{{CSSIMSS13}},			{{CSSIMSS14}}	\   /// Guarderias y prestaciones sociales (Tguard*)
	{{CSSIMSS15}},		{{CSSIMSS16}},			{{CSSIMSS17}}	\   /// Retiro, cesantia en edad avanzada y vejez (Tcestyvej*)
	{{CSSIMSS18}},		{{CSSIMSS19}},			{{CSSIMSS20}})	    //  Cuota social, % de la UMA de quien la recibe (TcuotaSocIMSS*)

* Informe Financiero Actuarial ISSSTE 2021 *
matrix CSS_ISSSTE = ///
///	PATRONES		TRABAJADORES			GOBIERNO FEDERAL
	({{CSSISSSTE0}},	{{CSSISSSTE1}},			{{CSSISSSTE2}}	\   /// Seguro de salud, trabajadores en activo y familiares
	{{CSSISSSTE3}},		{{CSSISSSTE4}},			{{CSSISSSTE5}}	\   /// Seguro de salud, pensionados y familiares
	{{CSSISSSTE6}},		{{CSSISSSTE7}},			{{CSSISSSTE8}}	\   /// Riesgo de trabajo
	{{CSSISSSTE9}},		{{CSSISSSTE10}},		{{CSSISSSTE11}}	\   /// Invalidez y vida
	{{CSSISSSTE12}},	{{CSSISSSTE13}},		{{CSSISSSTE14}}	\   /// Servicios sociales y culturales
	{{CSSISSSTE15}},	{{CSSISSSTE16}},		{{CSSISSSTE17}}	\   /// Retiro, cesantia en edad avanzada y vejez
	{{CSSISSSTE18}},	{{CSSISSSTE19}},		{{CSSISSSTE20}}	\   /// Vivienda
	{{CSSISSSTE21}},	{{CSSISSSTE22}},		{{CSSISSSTE23}})	//  Cuota social

** 3.1.4 Parámetros: IVA **
matrix IVAT = ({{IVAT0}} \						///  1  Tasa general 
	{{IVAT1}}   \							///  2  Alimentos, input[1]: Tasa Cero, [2]: Exento, [3]: Gravado
	{{IVAT2}}  \							///  3  Alquiler, idem
	{{IVAT3}}  \							///  4  Canasta basica, idem
	{{IVAT4}}  \							///  5  Educacion, idem
	{{IVAT5}}  \							///  6  Consumo fuera del hogar, idem
	{{IVAT6}}  \							///  7  Mascotas, idem
	{{IVAT7}}  \							///  8  Medicinas, idem
	{{IVAT8}}  \							///  9  Toallas sanitarias, idem
	{{IVAT9}}  \							/// 10  Otros, idem
	{{IVAT10}}  \							/// 11  Transporte local, idem
	{{IVAT11}}  \							/// 12  Transporte foraneo, idem
	{{IVAT12}})							//  13  Evasion e informalidad IVA, input[0-100]

** 3.1.5 Parámetros: IEPS **
* Fuente: Ley del IEPS, Artículo 2.
*		Ad valorem	Específico
matrix IEPST = (26.5	,	0 		\			/// Cerveza y alcohol 14
		30.0	,	0 		\			/// Alcohol 14+ a 20
		53.0	,	0 		\			/// Alcohol 20+
		160.0	,	0.6166		\			/// Tabaco y cigarros
		30.0	,	0 		\			/// Juegos y sorteos
		3.0	,	0 		\			/// Telecomunicaciones
		25.0	,	0 		\			/// Bebidas energéticas
		0	,	1.5737		\			/// Bebidas saborizadas
		8.0	,	0 		\			/// Alto contenido calórico
		0	,	10.7037		\			/// Gas licuado de petróleo (propano y butano)
		0	,	21.1956		\			/// Combustibles (petróleo)
		0	,	19.8607		\			/// Combustibles (diésel)
		0	,	43.4269		\			/// Combustibles (carbón)
		0	,	21.1956		\			/// Combustibles (combustible para calentar)
		0	,	6.1752		\			/// Gasolina: magna
		0	,	5.2146		\			/// Gasolina: premium
		0	,	6.7865		)			// Gasolina: diésel

** 3.1.6 Submódulo ISR (web) **/
* {{moduloCambio}} y {{moduloCambioIva}}: flags string POR DISEÑO — se consumen
* en igualdad de strings; sin sustituir (o con el 0 default del PHP) el módulo
* queda apagado: degradación intencional, no error. Las reasignaciones *PIB de
* adentro son parte del contrato NUMÉRICO de 3.1.1: sin comillas.
if "1" == "{{moduloCambio}}" {
	noisily run "${SIMROOT}/01_modulos/ISR_Mod.do"
	scalar ISRAS = ISR_AS_Mod/100*scalar(pibY)
	scalar ISRASPIB  = round(ISR_AS_Mod, 0.001)			// NUEVA ESTIMACIÓN ISR ASALARIADOS
	scalar ISRPF = ISR_PF_Mod/100*scalar(pibY)
	scalar ISRPFPIB  = round(ISR_PF_Mod, 0.001)			// NUEVA ESTIMACIÓN ISR P. FÍSICAS
	scalar ISRPM = ISR_PM_Mod/100*scalar(pibY)
	scalar ISRPMPIB  = round(ISR_PM_Mod, 0.001)			// NUEVA ESTIMACIÓN ISR P. MORALES
	scalar CUOTAS = CUOTAS_Mod/100*scalar(pibY)
	scalar CUOTASPIB = round(CUOTAS_Mod, 0.001)			// NUEVA ESTIMACIÓN CUOTAS IMSS
}
** 3.1.7 Submódulo IVA (web) **
if "1" == "{{moduloCambioIva}}" {
	noisily run "${SIMROOT}/01_modulos/IVA_Mod.do"
	scalar IVA = IVA_Mod/100*scalar(pibY)
	scalar IVAPIB = round(IVA_Mod, 0.001)				// NUEVA ESTIMACIÓN IVA
}

** 3.1.8 Tasas Efectivas **/
noisily TasasEfectivas, anio(`=anioPE') enigh




**/
** 3.2 Presupuesto de Egresos de la Federación **
* v8.12 (O-1 del perfil 2026-10-18): aquí había una llamada a PEF dentro de un bloque
* comentario de bloque (barra-asterisco-asterisco abierto en esta sección y cerrado en el título de 3.2.1):
* nunca corría en el flujo web. FiscalGap (§7.1) llama a PEF por su cuenta, con cache.
* Se retira el código muerto para que el template no dé a entender que §3.2 corre.

** 3.2.1 Parámetros: Gasto **
scalar iniciaA     = {{iniciaA}} 				//    Inicial
scalar basica      = {{basica}} 				//    Educación b{c a'}sica
scalar medsup      = {{medsup}} 				//    Educación media superior
scalar superi      = {{superi}} 				//    Educación superior
scalar posgra      = {{posgra}} 				//    Posgrado
scalar eduadu      = {{eduadu}} 				//    Educación para adultos
scalar otrose      = {{otrose}} 				//    Otros gastos educativos
scalar invere      = {{invere}} 				//    Inversión en educación
scalar cultur      = {{cultur}} 				//    Cultura, deportes y recreación
scalar invest      = {{invest}} 				//    Ciencia y tecnología

** 2.3 Parámetros: Salud **
scalar ssa         = {{ssa}}					//    SSalud
scalar imssbien    = {{imssbien}}				//    IMSS-Bienestar
scalar imss        = {{imss}}					//    IMSS (salud)
scalar issste      = {{issste}}					//    ISSSTE (salud)
scalar pemex       = {{pemex}}					//    Pemex (salud)
scalar issfam      = {{issfam}}					//    ISSFAM (salud)
scalar invers      = {{invers}}					//    Inversión en salud

** 2.4 Parámetros: Pensiones **
scalar pam         = {{bienestar}}				//    Pensión Bienestar
scalar penimss     = {{penims}}					//    Pensión IMSS
scalar penisss     = {{peniss}}					//    Pensión ISSSTE
scalar penpeme     = {{penpeme}}				//    Pensión Pemex
scalar penotro     = {{penotr}}					//    Pensión CFE, LFC, ISSFAM, Ferronales

** 2.5 Parámetros: Energía **
scalar gascfe      = {{gascfe}}					//    Gasto en CFE 
scalar gaspemex    = {{gaspemex}}				//    Gasto en Pemex 
scalar gassener    = {{gassener}}				//    Gasto en SENER 
scalar gasinverf   = {{gasinverf}}				//    Gasto en inversión (energía)
scalar gascosdeue  = {{gascosdeue}}				//    Gasto en costo de la deuda (energía)

** 2.6 Parámetros: Otros gastos **
scalar gasinfra    = {{gasinfra}}				//    Gasto en Inversión 
scalar gasotros    = {{gasotros}}				//    Otros gastos 
scalar gasfeder    = {{gasfeder}}				//    Participaciones y Otras aportaciones 
scalar gascosto    = {{gascosto}}				//    Gasto en Costo de la deuda

** 2.7 Parámetros: Transferencas **
scalar IngBas      = {{IngBas}}					//    Ingreso b{c a'}sico
scalar ingbasico18 = {{ingbasico18}}				//    1: Incluye menores de 18 anios, 0: no
scalar ingbasico65 = {{ingbasico65}}				//    1: Incluye mayores de 65 anios, 0: no
scalar gasmadres   = {{gasmadres}}				//    Apoyo a madres trabajadoras
scalar gascuidados = {{gascuidados}}				//    Gasto en cuidados


** 3.2.2 Gasto per cápita **/
noisily GastoPC educacion salud pensiones energia resto transferencias, aniope(`=anioPE') aniovp(`=aniovp') cache	// v8.12 fase 2a: §2 desde users/$idbase/cache/ (Precache, SIM.do §5.1b)



**/
** 3.3 Saldo Histórico de Requerimientos Financieros del Sector Público **
**

* Marco de deuda CGPE 2027 (v8.3.0): mismas matrices y mismo horizonte
* 2026-2032 que SIM.do §6 — antes el template traia 2025-2031 y el loop
* leia la columna 1 como 2026 (desfase de un anio). *
* SHRFSP: Total, Interno, Externo (como % del PIB)
*                		2026  2027  2028  2029  2030  2031  2032
matrix shrfsp = 		(54.0, 55.0, 55.6, 56.1, 56.4, 56.5, 56.5)
matrix shrfspInterno = 	(42.5, 43.6, 44.4, 45.0, 45.5, 45.7, 45.9)
matrix shrfspExterno = 	(11.4, 11.4, 11.2, 11.1, 10.9, 10.8, 10.6)
* SHRFSP:      Total, PIDIREGAS, IPAB, FONADIN, Deudores, Banca, Adecuaciones, Balance (como % del PIB)
matrix rfsp =  (4.1, 0.10, 0.10, 0.10, 0.00,-0.10, 0.30, 3.6 \ 		/// 2026
				3.9, 0.15, 0.15, 0.00,-0.10,-0.10, 0.40, 3.4 \ 		/// 2027
				3.7, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 3.2 \ 		/// 2028
				3.6, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 3.1 \ 		/// 2029
				3.4, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 2.9 \ 		/// 2030
				3.2, 0.10, 0.10,-0.10, 0.00,-0.10, 0.50, 2.7 \ 		/// 2031
				3.1, 0.10, 0.10, 0.00, 0.00,-0.10, 0.40, 2.6) 		//  2032
* SHRFSP: Tipo de cambio (MXN/USD)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix tipoDeCambio = 	(17.6, 17.9, 18.1, 18.2, 18.3, 18.6, 18.6)
* Balance primario (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix balprimario = 	(-0.1, -0.5, -0.5, -0.5, -0.7, -0.9, -1.0)
* Costo de la deuda (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix costodeuda = 	(3.7,  4.04,  3.7,  3.6,  3.7,  3.7,  3.7)
* Ingresos (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix ingresos = 		(23.0,  23.2,  22.8,  22.8,  22.8,  22.8,  22.8)
* Gastos (como % del PIB)
*                      2026, 2027, 2028, 2029, 2030, 2031, 2032
matrix egresos = 		(26.6,  26.7,  26.0,  25.9,  25.7,  25.5,  25.4)

forvalues k = 2026(1)2032 {
	local j = `k' - 2026 + 1
	global shrfsp`k' = shrfsp[1,`j']
	global shrfspInterno`k' = shrfspInterno[1,`j']
	global shrfspExterno`k' = shrfspExterno[1,`j']
	global rfsp`k' = rfsp[`j',1]
	global rfspPIDIREGAS`k' = rfsp[`j',2]
	global rfspIPAB`k' = rfsp[`j',3]
	global rfspFONADIN`k' = rfsp[`j',4]
	global rfspDeudores`k' = rfsp[`j',5]
	global rfspBanca`k' = rfsp[`j',6]
	global rfspAdecuaciones`k' = rfsp[`j',7]
	global rfspBalance`k' = rfsp[`j',8]
	global tipoDeCambio`k' = tipoDeCambio[1,`j']
	global balprimario`k' = balprimario[1,`j']
	global costodeuda`k' = costodeuda[1,`j']
	global ingresos`k' = ingresos[1,`j']
	global egresos`k' = egresos[1,`j']
}


** 3.3.2 SHRFSP **/
scalar tasaEfectiva = {{DEUDA0}}
//noisily SHRFSP, anio(`=anioPE') ultanio(2008) $update $textbook $nographs



**/
**# 6. CICLO DE VIDA
***
use `"${SIMROOT}/users/$id/ingresos.dta"', clear
merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/users/$id/gastos.dta", nogen
capture merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/users/$id/isr_mod.dta", ///
	nogen replace update keepus(ISRAS_Sim ISRPF_Sim ISRPM_Sim CUOTAS_Sim)
capture merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/users/$id/iva_mod.dta", ///
	nogen replace update keepus(IVA_Sim)
save `"${SIMROOT}/users/$id/aportaciones.dta"', replace


** 7.1 (+) Impuestos y aportaciones
egen AlTrabajo = rsum(ISRPF_Sim ISRAS_Sim CUOTAS_Sim)
egen AlCapital = rsum(ISRPM_Sim OTROSK_Sim)
egen AlConsumo = rsum(IVA_Sim IEPSNP_Sim IEPSP_Sim ISAN_Sim IMPORT_Sim)

capture drop ImpuestosAportaciones
egen ImpuestosAportaciones = rsum(ISRPM_Sim ISRAS_Sim ISRPF_Sim CUOTAS_Sim IVA_Sim IEPSNP_Sim IEPSP_Sim ISAN_Sim IMPORT_Sim) // FMP_Sim OTROSK_Sim

** 7.2 (-) Gastos
replace Pensiones = Pensiones + Pensión_AM
capture drop ingconpension
egen double ingconpension = rsum(ingbrutotot Pensiones)	// libro27: el ingreso que ordena los deciles (Households.do §12)
label var ingconpension "Ingreso bruto más pensiones"
capture drop Transferencias
egen Transferencias = rsum(Pensiones IngBasico Educacion Salud OtrasInversiones)

** 7.3 (=) Aportaciones netas **
capture drop AportacionesNetas
g AportacionesNetas = ImpuestosAportaciones - Transferencias
label var AportacionesNetas "Ciclo de vida de las aportaciones netas"
//noisily Perfiles AportacionesNetas [fw=factor], aniovp(`=aniovp') aniope(`=anioPE') $nographs //boot(10)
noisily Simulador AportacionesNetas if AportacionesNetas != 0 [fw=factor], aniovp(`=aniovp') aniope(`=anioPE') $nographs reboot title("") bootstrap(1)	// FLAG-5 (v8.14): MISMA llamada que SIM.do §7.3 (if k != 0, bootstrap(1)); SIM.do es canonico, el web se alinea
save `"${SIMROOT}/users/$id/aportaciones.dta"', replace



**/
**# 7. DEUDA + FISCAL GAP + REDISTRIBUCIÓN
***

** 7.1 Brecha fiscal
noisily FiscalGap, anio(`=anioPE') end(`=anioPE+5') aniomin(2016) $nographs desde(2016) discount(8)


** 7.2 Sankey del sistema fiscal
foreach k in decil grupoedad sexo rural escol {
	noisily run "${SIMROOT}/01_modulos/visualizations/SankeySF.do" `k' `=anioPE'
}



**/
** 7.3 Identidad de sectores del PIB (v8.15.1, hotfix fix/cuadratura-web) **
* output.do imprime CUADRATURA con los diez Cuad*PIB que calcula Households.do §9.1, que el flujo web no corre.
* La identidad es invariante al usuario: Households.do la deja como producto en master/<anioenigh>/cuadratura.do
* (scalars en %21x: el double exacto) y aqui se carga antes de output.do. Sin el producto no se calcula
* (misma regla que el cache: sin fallback silencioso); viaja al VPS con master/<anio>/ completo (Gate 5-remoto).
* Incidente: publicar-vps.sh v8.15 revirtio por «CuadYLPIB not found» r(111) en el «Calcular» de humo.
capture confirm file "${SIMROOT}/master/`=anioenigh'/cuadratura.do"
if _rc {
	di as err "Web.Stata.do: no existe ${SIMROOT}/master/`=anioenigh'/cuadratura.do (producto de Households.do §9.1, v8.15.1): corre SIM.do hasta §3 para regenerarlo."
	exit 601
}
run "${SIMROOT}/master/`=anioenigh'/cuadratura.do"



***/
**** Touchdown!!!
****
if "$output" == "output" ///
	run "${SIMROOT}/01_modulos/output.do"
timer off 1
timer list 1
noisily di _newline(2) in g _dup(20) ":" "  " in y "TOUCH-DOWN!!!  " round(`=r(t1)/r(nt1)',.1) in g " segs  " _dup(20) ":"
