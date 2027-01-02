******************************************************************
****                                                          ****
**** A.2. MACRO + MICRO HARMONIZATION: HOUSEHOLD EXPENDITURES ****
****                                                          ****
******************************************************************
****
**** 9. Especifico de Mexico (plantilla de capitulo §9; alimenta cap0; texto de CUAD-1 §9, 2026-11-07; sin cambio de codigo):
****   | Elemento                         | Que requiere genericamente                                   | Por que Mexico lo resuelve asi                                        |
****   | Consumo privado por finalidad    | Consumo final de hogares por COICOP con S.14 separado de las | INEGI publica la apertura por finalidad solo para «hogares e ISFLSH»  |
****   | (BIE 724600-724656)              | ISFLSH                                                       | en territorio (BIE 7246xx); la CSI separa S.14 de S.15 solo en el     |
****   |                                  |                                                              | total P.3 (23,381.329 vs 388.320): el ancla TT<k> es hogares + ISFLSH |
****   |                                  |                                                              | y la correccion a S.14 es un factor unico (CUAD-1 consumo_ancla)      |
****   | ENIGH tipo_gasto y claves 2018   | Encuesta de gasto con tipo (monetario, autoconsumo, regalos, | La ENIGH 2024 «nueva serie» cambio claves (6 digitos); §2.6 trabaja   |
****   |                                  | en especie, transferencias, alquiler imputado) y catalogo    | con clave_2018 via clave_iva.dta (construida por CIEP); gasto_anual   |
****   |                                  | estable                                                      | suma G1-G7 (G2 y G5 cuentan los regalos dos veces; G6 es D.63)        |
****   | Recaudacion por impuesto (LIF)   | Recaudacion observada por impuesto del anio de la encuesta  | LIF por divCIEP/divSIM; §1.2 lee IEPS no petrolero de divCIEP (24.075)|
****   |                                  |                                                              | y TasasEfectivas de divSIM (224.780): CUAD-1 iepsnp_macro             |
****   | Valor agregado del ultimo        | Proporcion del precio final que es valor agregado del        | Censo Economico (VACB/PBT por clase SCIAN, §2.7): base del IVA        |
****   | eslabon (Censo Economico)        | vendedor, para la base del IVA micro                         | micro; la «informalidad» de §5.3 (IVAT[13]) es el cociente micro/LIF  |
****
**** §4 Decisiones (sesión log-legible, 2026-11-09): los parámetros firmados del consumo y del IEPS se describen aquí; SIM.do §0.8b solo los
**** declara en una línea y §0.9 imprime el cuadro con FLAG si el valor no es el firmado. La primera alternativa es la firmada.
****   (SIM.do §0.8b, resumen de alternativas) consumo_ancla p3_s14 (Σ Cpriv = P.3 S.14, CSI_115 f.166; ISFLSH P.3 S.15 y vintage como filas de
****   sector) | conhog (BIE 724600 hogares + ISFLSH, v8.15.3); consumo_precios comprador (C a precios de comprador e impuestos a productos ∝
****   gasto como ingreso; único implementado) | basicos (8.17: C − D.21 + D.31 por categoría); iepsnp_macro divsim (IEPSNP de divSIM 224.780 =
****   no petrolero + salud) | divciep (24.075, v8.15.3); ieps_relativo producto (IEPSNP: lo recaudado de cada producto ∝ su IEPS de ley, §6.2d;
****   IEPSP ∝ gas_pc_Gasolinas, gasolinas y diésel; lo leen PerfilesSim.do §6 y NTA.do §4) | micro (IEPSNP ∝ IEPS micro de todas las
****   categorías, hasta el 31-dic-2026) | proxy (gas_pc_Vehi / gas_pc_BebA, v8.15.3).
****
**** Parametros de Cuadratura II (v8.16.0, 2026-11-08; CUAD-1 §4 firmado en §4.0, firma CUAD-1-2 §B). SIM.do §0.8b los declara; sueltos rige el
**** valor firmado. Cada valor distinto del firmado imprime FLAG:
****   consumo_ancla = p3_s14      «Σ Cpriv = P.3 S.14» — los 19 rubros se anclan a su serie BIE (hogares + ISFLSH en territorio) y el total se
****                               reancla con UN factor (TTp3 = (P.3 S.14 − compras netas) / ConHog) a P.3 del sector hogares (CSI_115 f.166);
****                               P.3 S.15 (ISFLSH) y el vintage BIE−CSI del consumo quedan como filas de sector. Alternativa conhog (v8.15.3).
****   consumo_precios = comprador «C a precios de comprador» — unico implementado; basicos (C − D.21 + D.31 por categoria) es de 8.17.
****   iepsnp_macro = divsim       «IEPS no petrolero macro = IEPSNP de divSIM (224.780)» — §1.2 suma IEPS (no petrolero) + IEPS (salud) de divCIEP;
****                               divciep (24.075, v8.15.3) comparaba el micro (alcohol, tabaco, bebidas, alimentos) contra el grupo que no lo contiene.
****   FLAG 20 (cerrado 8.16b)     Simulador.ado restaura la variable sin deflactar: la cache consumption_*_pc.dta ya no lleva 1/deflactor.
****   FLAG 33 (8.16b)             gastotarjetas (TB01-TB16, sin tipo_gasto) fuera de la base del consumo: es el pago de la tarjeta (flujo
****                               financiero), no el consumo del trimestre; el monto se declara (escalar ExpTarjetas).
****                               libro27 (entregable 5): las tarjetas se identifican con la clave del propio año: clave_2018 en la ENIGH 2024
****                               (§2.8 borra clave) y la clave de la ENIGH en las anteriores (TB01-TB16, que solo trae gastotarjetas.dta; 2014
****                               y 2016 no traen clave_2018 porque claveiva = *2014, y §2.9b tronaba con r(111)).
****   FLAG 47 (libro27, 25-dic-2026) las ENIGH 2014, 2018, 2020 y 2022 leen el catálogo clave_iva.dta de la ENIGH 2016 (792 claves, las mismas
****                               de esas encuestas: cruza 100 % de los registros de gasto). Hasta v8.19.4 leían el de su propio .zip, que es
****                               el de 2024 (claves nuevas) y cruzaba 0.5 %: el valor agregado del último eslabón (§2.7-§2.8, base del IVA de los
****                               bienes exentos) quedaba en el promedio para casi todos los bienes. Los .zip publicados no cambian. Límite:
****                               el catálogo trae tasas de 2014 y 2018 y no recoge cambios de ley posteriores, como la tasa cero a los productos de
****                               gestión menstrual desde 2022. Un cruce menor a 50 % imprime FLAG.
****   Fichas 5 y 6 (8.16b)        G2 (regalos otorgados) fuera: el consumo se cuenta en quien lo recibe (G5); predial R004 y tenencia R012 fuera
****                               del consumo (D.59; viven en OTROSK de la LIF); G009-G016 y R003 (gas LP, combustibles, gas natural) a 724614.
****   IEPS micro incompleto       el IEPS petrolero no se calcula aquí: de gasolinas y diésel, §6.2 solo lleva la cuota a combustibles fósiles. El IEPS
****                               micro cubre una fracción del IEPSNP macro (escalar IEPSNPCobertura); el ancla LIF manda en TasasEfectivas y el
****                               reparto va por producto (ieps_relativo, §6.2d).
****   IVA e IEPS según la ley     orden de Ricardo Cantú del 28-dic-2026, «Cambia los errores de ley»; cambió el 29-dic-2026.
****                               IEPS por nombre (§6): cada categoría busca su tasa y su cuota en IEPST por el nombre del renglón. Antes las
****                               categorías se recorrían en orden alfabético y la matriz en el suyo, y cada una tomaba lo de otra: la cerveza,
****                               la cuota de las bebidas saborizadas; el tabaco, 3 %; telecomunicaciones, nada. Una categoría sin tasa
****                               declarada detiene el módulo. La cuota de Combustibles va en pesos por litro: la del gas LP desde la ENIGH
****                               2024 (véase «Cantidades del IEPS») y 0.198607, la del diésel, en las anteriores (DOF 22-dic-2023). §6.2b
****                               imprime lo que tomó cada categoría, lo compara con la ley y se detiene si difiere.
****                               IVA por nombre (§5): cada categoría busca su renglón de IVAT por nombre, con IVACategorias.ado, la misma
****                               rutina de IVA_Mod.do. El orden de IVAT no cambia: es el contrato del formulario del sitio y de output.txt.
****                               El transporte local queda exento (LIVA, artículo 15, fracción V) y el foráneo, gravado; estaban cruzados.
****                               Las toallas sanitarias van a tasa cero desde la ENIGH 2022 y gravadas en las anteriores. La rutina compara
****                               el tratamiento que tomó cada categoría con el de la ley y se detiene si difiere.
****                               IVA de los exentos (§5): en un bien exento el último eslabón no causa IVA; lo que queda en el precio es el
****                               IVA de sus insumos. La rutina usa (1 − prop); usaba prop, el valor agregado del último eslabón entre su
****                               producción (§2.7 y §2.8).
****                               Límite declarado, sin cambiar: las cuotas de IEPST son las de 2024 en todas las encuestas.
****   Base del IEPS               decisión de Ricardo Cantú del 30-dic-2026; cambió el 30-dic-2026.
****                               Qué hace: la tasa se aplica al precio del productor, no al que paga el hogar. Al precio sin IVA se le quitan los
****                               márgenes de comercio y de transporte de su rama, con los Cuadros de Oferta y Utilización 2018 del INEGI
****                               (05_scripts/cou-margenes-2018.csv, consumo privado; §6.0).
****                               Por qué: el impuesto se causa cuando vende quien fabrica o importa, antes del margen de quien revende. Hasta
****                               entonces la base era prop, el valor agregado del último eslabón entre su producción, que no mide ese margen.
****                               prop ya no se usa en el IEPS; sigue en el IVA de los exentos (§5).
****                               Cigarros: la base es el precio de venta al detallista (LIEPS, artículo 11), solo se quita el margen de la
****                               tienda, y la cuota sale del precio antes de extraer la tasa (§6.2).
****                               Internet (LIEPS, artículo 8): el internet solo no paga. Del paquete con internet se exenta 30 %, el tope de
****                               la ley; es un supuesto, porque la encuesta no separa el recibo. El celular paga completo: la encuesta no
****                               separa los datos, y ese es un límite. El IVA de esos gastos no cambia.
****                               Compra del celular: sin IEPS desde el 31-dic-2026, decisión de Ricardo Cantú del 30-dic-2026 (§2.13).
****                               Supuestos: cerveza, vinos, destilados y energéticas llevan el mismo margen, el de la rama 3121, que también junta
****                               refrescos y agua; el margen de la tienda en los cigarros es 0.28 de la base (INSP). Alimentos: el IVA se quita
****                               solo a los que el módulo se lo cobra, en el precio y en el factor (31-dic-2026; decisión de Ricardo Cantú del
****                               30-dic-2026; §2.17b y §6.0). Hoy todos van a tasa cero en §2.12. Antes se quitaba 16 % a todos.
****                               Dónde se usa: IEPS (§6), que es el relativo del IEPS no petrolero en PerfilesSim.do §6 y NTA.do §4.
****   Cantidades del IEPS         orden de Ricardo Cantú del 28 y 29-dic-2026, corregir los errores de lectura de la ley; cambió el 30-dic-2026.
****                               Qué hace: la cuota se cobra por los litros y los cigarros comprados en el año (§2.16 y §6). La ENIGH da la
****                               cantidad de cada compra, en kilos o litros; se lleva al año en la proporción del gasto del registro.
****                               Por qué: §2.16 ponía cantidad = 1 en los registros sin frecuencia, casi todos, y la cuota se cobraba por
****                               número de compras. frecuencia solo se pregunta de lo que el hogar recibe sin comprarlo.
****                               Cigarros: la encuesta los da en kilos y se convierten con 1.25 gramos por cigarro. Gas LP: la encuesta no
****                               trae cantidad en ningún registro; los litros son el gasto entre el precio al público de la CRE.
****                               Dónde se usa: IEPS (§6), que es el relativo del IEPS no petrolero en PerfilesSim.do §6 y NTA.do §4. El IVA
****                               y la parte de tasa del IEPS se calculan con el gasto y no dependen de la cantidad. Antes se perdían en los
****                               registros con frecuencia y sin cantidad: su precio era gasto entre cero (0.005 % del IVA en la ENIGH 2024).
****                               POR CONFIRMAR: los concentrados y polvos para preparar bebidas (A219) vienen en kilos y la ley grava los
****                               litros que rinden, según el fabricante; se cuenta un litro por kilo, que subestima. La mezcla del gas LP.
****                               Límite: antes de 2024 no hay precio declarado del gas LP; su cantidad queda vacía y su cuota, en cero.
****   Claves de 2024 en el IEPS   orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley; cambió el 31-dic-2026.
****                               Qué hace: las claves de 2024 que la de 2018 lleva a otro producto toman su categoría de la descripción del
****                               INEGI (§2.9a-bis). Por qué: el hielo pagaba como cerveza y los juegos con apuestas no pagaban.
****                               Dónde se usa: categ_ieps (§2.13), el precio del gas LP (§2.16) y el IEPS (§6). El IVA no cambia.
****   Cereales y panadería        decisión de Ricardo Cantú del 31-dic-2026; cambió el 31-dic-2026.
****                               Qué hace: galletas dulces, pan dulce empaquetado, pasteles empaquetados y cereales para el desayuno pagan 8 %, en
****                               todas las encuestas (§2.13). Por qué: son alimentos preparados a base de cereales (LIEPS, artículo 2, fracción I,
****                               inciso J, numeral 8) y no pagaban. Dónde se usa: IEPS (§6). El IVA no cambia: siguen a tasa cero.
****   Clasificación del IVA       decisión de Ricardo Cantú del 31-dic-2026; cambió el 31-dic-2026.
****                               Qué hace: pagan la tasa general las comidas en restaurantes, para llevar y a domicilio, las bebidas distintas de
****                               la leche, la cerveza, el alcohol y el tabaco (§2.9a-ter y §2.12). Por qué: la ley los grava y el módulo los
****                               dejaba a tasa cero, dentro de «Canasta básica» y «Alimentos». El agua en compras de 10 litros o más y el hielo
****                               siguen a tasa cero. Dónde se usa: IVA (§5), la informalidad que lee SIM.do §4.2 y el formulario del sitio.
****                               Juegos con apuestas y sorteos: exentos (LIVA, artículo 9, fracción V); pagaban la tasa general (§2.12).
****   Reparto por producto        decisión de Ricardo Cantú del 31-dic-2026; cambió el 31-dic-2026.
****                               Qué hace: lo que Hacienda recaudó de cada producto en el año de la encuesta se reparte entre quienes lo compran,
****                               en proporción a su IEPS de ley de ese producto (§6.2d). La suma sigue siendo el mismo total.
****                               Por qué: el IEPS sirve aquí para estimar quién lo paga, no para llegar a lo recaudado con la ley. Con un solo
****                               total, cada producto pesaba según lo que capta la encuesta.
****                               Dónde se usa: ieps_producto, que leen PerfilesSim.do §6 y NTA.do §4 con ieps_relativo = producto.
****   Rubros y factor del IVA     decisión de Ricardo Cantú del 1-ene-2027; cambió el 1-ene-2027.
****                               Qué hace: cada clave de la encuesta va al rubro donde cuentas nacionales la cuenta, con el puente de
****                               05_scripts/enigh-rubros.csv (§2.0a y §2.11); sale de la base lo que no es consumo (§2.9b), y el gasto del IVA llega a
****                               cuentas nacionales con el factor de su rubro, no con el promedio (§3.0).
****                               Por qué: las claves de 2024 caían en el rubro de la clave de 2018 con el mismo número, y el IVA cobraba de más
****                               donde la encuesta capta bien el gasto.
****                               SUPUESTO: los servicios financieros no pagan IVA. El IVA de ley es un piso; §5.3 imprime el techo.
****                               Comida preparada (A198-A202): se queda en Alimentos. La encuesta ya registra en restaurantes más gasto que el INEGI.
****                               Dónde se usa: el consumo por rubro (§4), que leen Households.do y NTA.do; el IVA (§5) y la informalidad que lee
****                               SIM.do §4.2. El IEPS conserva su método y el factor promedio (§6).
****   Combustibles fósiles        decisión de Ricardo Cantú del 1-ene-2027; cambió el 1-ene-2027.
****                               Qué hace: el gas LP sale del reparto del IEPS petrolero, que queda según el gasto en gasolinas y diésel. Lo
****                               recaudado por la cuota a combustibles fósiles se reparte entre quienes compran gasolinas, diésel y gas LP, según
****                               los litros de cada uno por su cuota (§2.16, §6 y §6.2d).
****                               Por qué: el gas LP no paga la cuota de gasolinas y diésel (LIEPS, artículo 2, fracción I, inciso D); paga la de
****                               combustibles fósiles (inciso H), que Hacienda cuenta en el no petrolero y que también pagan gasolinas y diésel.
****                               La ley fija una cuota distinta por litro para cada combustible: por eso van los litros, y no el gasto.
****                               Dónde se usa: base_iepsp (Households.do §12) e ieps_producto.
****                               Límite: antes de la ENIGH 2024 no hay precios declarados, y sin litros ese reparto va según el gasto.
****
capture mkdir "${SIMROOT}/raw"
capture mkdir "${SIMROOT}/raw/ENIGH/"
capture mkdir "${SIMROOT}/raw/temp"
cd "${SIMROOT}/raw/ENIGH/"
if "`1'" == "" {
	local anioenigh = 2024
	local aniovp = 2024
	local claveiva = "*2018"
	capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
	if _rc != 0 {
		ensure_asset "2024.zip"
		unzipfile "${SIMROOT}/raw/ENIGH/2024.zip", replace
	}
}
timer on 15
else {
	if `1' >= 2024 {
		local anioenigh = 2024
		local claveiva = "*2018"
		capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
		if _rc != 0 {
			ensure_asset "2024.zip"
			unzipfile "${SIMROOT}/raw/ENIGH/2024.zip", replace
		}
	}
	if `1' >= 2022 & `1' < 2024 {
		local anioenigh = 2022
		local claveiva = "*2018"
		capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
		if _rc != 0 {
			ensure_asset "2022.zip"
			unzipfile "${SIMROOT}/raw/ENIGH/2022.zip", replace
		}
	}
	if `1' >= 2020 & `1' < 2022 {
		local anioenigh = 2020
		local claveiva = "*2018"
		capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
		if _rc != 0 {
			ensure_asset "2020.zip"
			unzipfile "${SIMROOT}/raw/ENIGH/2020.zip", replace
		}
	}
	if `1' >= 2018 & `1' < 2020 {
		local anioenigh = 2018
		local claveiva = "*2018"
		capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
		if _rc != 0 {
			ensure_asset "2018.zip"
			unzipfile "${SIMROOT}/raw/ENIGH/2018.zip", replace
		}
	}
	if `1' >= 2016 & `1' < 2018 {
		local anioenigh = 2016
		local claveiva = "*2014"
		capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
		if _rc != 0 {
			ensure_asset "2016.zip"
			unzipfile "${SIMROOT}/raw/ENIGH/2016.zip", replace
		}
	}
	if `1' >= 2013 & `1' < 2016 {
		local anioenigh = 2014
		local claveiva = "*2014"
		capture confirm file "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta"
		if _rc != 0 {
			ensure_asset "2014.zip"
			unzipfile "${SIMROOT}/raw/ENIGH/2014.zip", replace
		}
	}
}

** Catálogo de claves IVA/IEPS: antes de 2024 manda el de la ENIGH 2016 (mismas claves; FLAG 47); 2024 trae el suyo **
local aniocat = cond(`anioenigh' < 2024, 2016, `anioenigh')
capture confirm file "${SIMROOT}/raw/ENIGH/`aniocat'/clave_iva.dta"
if _rc != 0 {
	ensure_asset "`aniocat'.zip"
	unzipfile "${SIMROOT}/raw/ENIGH/`aniocat'.zip", replace
}

** Nombre completo del ponderador en concentrado.dta **
* Qué hace: pondera guarda cómo se llama el ponderador en la encuesta: factor, o factor_hog en la de 2016. Cada merge lo pide por ese nombre y
*   enseguida lo deja como factor, que es el nombre que usa todo el módulo.
* Por qué: el módulo pedía factor y Stata lo tomaba como abreviatura de factor_hog. §6 crea factor_ieps, la abreviatura quedaba con dos salidas y el
*   IEPS de la ENIGH 2016 se detenía con r(111).
* Cuándo cambió y quién lo aprobó: 31-dic-2026; orden de Ricardo Cantú del 28-dic-2026. Dónde se usa: §2.3, §2.9b, §3.3, §4, §5 y §6. *
local pondera "factor"
quietly describe using "${SIMROOT}/raw/ENIGH/`anioenigh'/concentrado.dta", varlist
local vars_concentrado "`r(varlist)'"
if !`: list pondera in vars_concentrado' local pondera "factor_hog"
if !`: list pondera in vars_concentrado' {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure: concentrado.dta de la ENIGH `anioenigh' no trae factor ni factor_hog; el módulo se detiene") ref("Expenditure.do §2.3") rojo
	exit 111
}


** 0.0 Parametros de Cuadratura II (8.16b): sueltos rige el valor firmado; distinto del firmado = FLAG **
if "$consumo_ancla" == "" global consumo_ancla "p3_s14"
if "$consumo_precios" == "" global consumo_precios "comprador"
if "$iepsnp_macro" == "" global iepsnp_macro "divsim"
if "$ieps_relativo" == "" global ieps_relativo "producto"
if !inlist("$consumo_ancla", "p3_s14", "conhog") {
	noisily _log aviso, tipo(IMPORTANTE) texto(`"Expenditure: consumo_ancla = "$consumo_ancla" no es p3_s14 | conhog"') ref("CUAD-1 §4.0") rojo
	exit 198
}
if !inlist("$iepsnp_macro", "divsim", "divciep") {
	noisily _log aviso, tipo(IMPORTANTE) texto(`"Expenditure: iepsnp_macro = "$iepsnp_macro" no es divsim | divciep"') ref("CUAD-1 §4.0") rojo
	exit 198
}
if "$consumo_precios" != "comprador" {
	noisily _log aviso, tipo(FLAG) texto("Expenditure: consumo_precios = $consumo_precios; solo comprador está implementado en 8.16b (basicos es de 8.17), se sigue con comprador") ref("CUAD-1 §4.0") rojo
	global consumo_precios "comprador"
}
if "$consumo_ancla" != "p3_s14" noisily _log aviso, tipo(FLAG) texto("Expenditure: consumo_ancla = $consumo_ancla ancla el consumo a ConHog BIE (hogares + ISFLSH), no a P.3 S.14; no compara con el baseline") ref("CUAD-1 §4.0") rojo
if "$iepsnp_macro" != "divsim" noisily _log aviso, tipo(FLAG) texto("Expenditure: iepsnp_macro = $iepsnp_macro compara el IEPS micro contra IEPS no petrolero de divCIEP, sin IEPS salud") ref("CUAD-1 §4.0") rojo

** 0.1 Directorios y log files **
capture log close expenditures
capture mkdir "${SIMROOT}/raw/temp/`anioenigh'"
log using "${SIMROOT}/raw/temp/`anioenigh'/expenditures.smcl", replace name(expenditures)


** 0.2 Texto introductorio **
noisily _log modulo "Expenditure  ·  gasto de los hogares, ENIGH `anioenigh'" ref("CUAD-1 §4; header §4 Decisiones")





**********************************
***                            ***
***  1. DATOS MACROECONóMICOS  ***
***                            ***
**********************************

** 1.1 Sistema de Cuentas Nacionales **
SCN, anio(`anioenigh') nographs
local PIB = scalar(PIB)
local ConHog = scalar(ConHog)
* Servicios financieros, dentro de Bienes y servicios diversos (DiveT). SCN.ado no los deja como escalar y se leen de su base.
*   Qué significa: consumo de hogares e ISFLSH en servicios financieros (BIE, serie 724656), pesos del año de la encuesta.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. Dónde se usa: el factor del IVA (§3.0) y su techo (§5.3). *
preserve
use anio ServF using "${SIMROOT}/master/SCN.dta" if anio == `anioenigh', clear
local ServF = cond(_N == 1, ServF[1], .)
restore
if !(`ServF' > 0 & `ServF' < scalar(DiveT)) {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §1.1: master/SCN.dta no trae los servicios financieros de `anioenigh'; sin ellos no hay factor del IVA y el módulo se detiene") ref("BIE") rojo
	exit 459
}


** 1.2 SHCP: Datos Abiertos **
LIF, anio(`anioenigh') by(divCIEP) nographs min(0)
* Por grupo LIF devuelve r(); los IEPS por producto (Tabacos, Juegos, ...)
* son escalares de "Returns Extras" y siguen globales. *
local IVA = r(IVA)
* 8.16b (CUAD-1 §8 bis ficha 2; iepsnp_macro): el IEPS no petrolero macro es IEPSNP de divSIM = IEPS (no petrolero) + IEPS (salud) de divCIEP;
* el micro de §6 (alcohol, tabaco, bebidas, alimentos) es casi todo «salud», y compararlo contra 24.075 tapaba que esta incompleto. *
local IEPSNP_divciep = r(IEPS__no_petrolero_)
local IEPSNP_salud = r(IEPS__salud_)
if "$iepsnp_macro" == "divsim" local IEPSNP = `IEPSNP_divciep' + `IEPSNP_salud'
else local IEPSNP = `IEPSNP_divciep'
local IepsGasolinas = r(IEPS__petrolero_)
local IepsTabaco = scalar(Tabacos)
local IepsJuegos = scalar(Juegos)
local IepsTelecom = scalar(Telecom)
local IepsBebidasEner = scalar(Energiza)
local IepsBebidasSabor = scalar(Saboriza)
local IepsAltoContCal = scalar(AlimNoBa)
local IepsCombustibles = scalar(Fosiles)
local IepsAlcohol_20 = scalar(Alcohol)*0.2
local IepsAlcohol_20_ = scalar(Alcohol)*0.2
local IepsCervezas = scalar(Alcohol)*0.6


** 1.3 Población **
Poblacion, anio(`anioenigh') nographs
tabstat poblacion if anio == `anioenigh', stat(sum) save f(%15.0fc)
local pobtotNacional = r(StatTotal)[1,1]




**********************************
***                            ***
***  2. DATOS MICROECONóMICOS  ***
***                            ***
**********************************
** 2.0a. Puente de claves a rubros de cuentas nacionales **
* Qué hace: lee de 05_scripts/enigh-rubros.csv las claves cuyo rubro corrige §2.11, con el rubro que les da hoy la letra y el número de la clave y el
*   que les toca. Solo toma los renglones del catálogo de la encuesta: 2024, o 2016 para las de 2014 a 2022 (FLAG 47).
* Por qué: §2.11 clasifica por la letra de la clave de 2018, y 206 claves de 2024 caían en un rubro que no es el suyo: la limpieza y los textiles
*   del hogar, en Diversos; el mantenimiento de la vivienda, en Artículos para el hogar. Cada rubro tiene su propio factor a cuentas
*   nacionales, así que el rubro decide con cuál se multiplica el gasto. Las seis de comida preparada no se mueven: se quedan en Alimentos.
* Qué lo detiene: que falte el archivo, que no traiga el catálogo de la encuesta, una clave repetida o un rubro que no existe. No se usa el
*   puente de otro catálogo: las claves de 2016 y las de 2024 no son las mismas.
* Encuestas de 2016 a 2022: usan el puente del catálogo de 2016, que es el suyo. Con la base completa de cada una, toda clave con gasto está en el
*   catálogo, ningún registro queda sin rubro y el IVA cierra con el consumo. Lo que su catálogo no separa se queda donde estaba: los servicios
*   financieros van en «Otros gastos diversos», N010. La de 2014 usa el mismo catálogo y no se probó.
* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. Dónde se usa: §2.9a-quater y §2.11. *
local rubros "Alim BebN BebA Taba Vest Calz Alqu Agua Elec HogaT SaluT Vehi FTra STra ComuT RecrT EducT RestT DiveT"		// en el orden de la etiqueta categ de §2.11
local f_puente "${SIMROOT}/05_scripts/enigh-rubros.csv"
capture confirm file "`f_puente'"
if _rc != 0 {
	capture findfile enigh-rubros.csv
	if _rc != 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.0a: falta 05_scripts/enigh-rubros.csv; sin él no hay rubros y el módulo se detiene") ref("Expenditure.do §2.0a") rojo
		exit 601
	}
	local f_puente "`r(fn)'"
}
quietly checksum "`f_puente'"
local sello_puente = strtrim(string(r(checksum), "%20.0f"))		// va en la marca de §2.0: si el archivo cambia, las bases guardadas se rehacen
import delimited using "`f_puente'", delimiters(";") varnames(nonames) stringcols(_all) encoding("UTF-8") clear
quietly count if v1 == "catalogo" & v2 == "clave" & v4 == "anterior" & v5 == "nuevo"
local puente_cols = r(N)
quietly keep if v1 == "`aniocat'"
if `puente_cols' != 1 | _N == 0 {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.0a: enigh-rubros.csv no trae las claves del catálogo `aniocat', que usa la ENIGH `anioenigh'; el módulo se detiene y no usa las de otro año") ref("Expenditure.do §2.0a") rojo
	exit 459
}
g str12 clave = v2		// con los renglones de comentario, import lee la columna como strL, y merge no acepta strL en la llave
rename (v4 v5) (anterior nuevo)
g byte puente_de = .
g byte puente_a = .
local i = 0
foreach k of local rubros {
	local ++i
	quietly replace puente_de = `i' if anterior == "`k'"
	quietly replace puente_a = `i' if nuevo == "`k'"
}
quietly replace puente_a = 0 if nuevo == "Fuera"				// no es consumo: §2.9b
quietly replace puente_a = -1 if nuevo == "Financiero"			// servicio financiero: sigue en Diversos y no entra en la base del IVA, §3.0
quietly count if clave == "" | puente_de == . | puente_a == . | puente_a == puente_de
local puente_malas = r(N)
quietly duplicates report clave
if `puente_malas' > 0 | r(unique_value) != _N {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.0a: enigh-rubros.csv trae claves repetidas o rubros que no existen en el catálogo `aniocat'; el módulo se detiene") ref("Expenditure.do §2.0a") rojo
	exit 459
}
local puente_n = _N
keep clave puente_de puente_a
tempfile puente
quietly save `puente'

** 2.0. Vigencia de los archivos guardados **
* Qué hace: preconsumption.dta y consumption_*_pc.dta se reutilizan solo si llevan la marca de la regla de cantidades de §2.16, de las
*   categorías del IEPS de §2.13 y del puente de rubros de §2.0a, con el sello de su archivo; si no, se rehacen.
* Por qué: un archivo anterior trae cantidad = 1 en casi todos los registros, y la cuota del IEPS volvería a contar compras, o no separa los
*   paquetes con internet ni los alimentos por rama, y §6 se detendría.
* La clasificación del IVA (§2.12) lleva su propia marca, regla_iva, que es regla_cant y algo más. Un cambio del IVA rehace preconsumption.dta y
*   consumption_categ_iva_pc.dta; los archivos del consumo y del IEPS no leen esa clasificación y siguen vigentes si llevan regla_cant.
* Cuándo cambió y quién lo aprobó: 31-dic-2026; órdenes de Ricardo Cantú del 28 al 31-dic-2026. El puente y los litros de gasolinas y diésel,
*   1-ene-2027; decisiones de Ricardo Cantú del 1-ene-2027. Dónde se usa: aquí y en §3. *
local regla_cant "cantidad anual en litros y cigarros, con gasolinas y diésel; IEPS por rama con helados en 3115, internet en paquete, sin compra de celular, claves de 2024 por su descripción, cereales gravados y gas LP de vehículos con el gas LP; puente de rubros `sello_puente', sin lo que no es consumo, 1-ene-2027"
local regla_iva "`regla_cant'; IVA: restaurantes, bebidas, alcohol y tabaco gravados, juegos exentos, 31-dic-2026"
* Cuotas a combustibles fósiles de gasolinas y de diésel, pesos por litro.
*   Qué hace: 16.3677 centavos las gasolinas y 19.8607 el diésel (LIEPS, artículo 2, fracción I, inciso H; acuerdo de actualización para 2024, artículo
*     quinto, DOF 22-dic-2023, leído en copias del acuerdo). Solo esa: la cuota propia de gasolinas y diésel (inciso D) es el IEPS petrolero.
*   Por qué: pagan las dos cuotas, y Hacienda cuenta la de fósiles en el no petrolero. Hasta el 31-dic-2026, el módulo no la calculaba.
*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú del 1-ene-2027. Dónde se usa: los litros de §2.16, IEPST (§6) y §6.2d. *
local cuota_gasolinas = 0.163677
local cuota_diesel = 0.198607
capture use "${SIMROOT}/raw/temp/`anioenigh'/preconsumption.dta" in 1, clear
local pre_vigente = (_rc == 0)
local pre_cant = `pre_vigente'
if `pre_vigente' {
	local pre_cant = (strpos(`"`: char _dta[regla_cantidad]'"', "`regla_cant'") == 1)
	local pre_vigente = (`"`: char _dta[regla_cantidad]'"' == "`regla_iva'")
}
if !`pre_vigente' {
	capture confirm file "${SIMROOT}/raw/temp/`anioenigh'/pre_iva.dta"
	if _rc != 0 {

		** 2.1. Base de datos de gastos de los hogares **
		use "${SIMROOT}/raw/ENIGH/`anioenigh'/gastospersona.dta", clear
		append using "${SIMROOT}/raw/ENIGH/`anioenigh'/gastohogar.dta"
		append using "${SIMROOT}/raw/ENIGH/`anioenigh'/gastotarjetas.dta"
		append using "${SIMROOT}/raw/ENIGH/`anioenigh'/erogaciones.dta"

		** 2.2. Gasto anual **
		egen gasto_anual = rsum(gas_nm_tri gasto_tri)
		replace gasto_anual = gasto_anual*4
		format gasto_anual %10.2fc

		** 2.3. Variables sociodemograficas **
		merge m:1 (folioviv foliohog) using "${SIMROOT}/raw/ENIGH/`anioenigh'/concentrado.dta", ///
			nogen keepus(`pondera')
		merge m:1 (folioviv) using "${SIMROOT}/raw/ENIGH/`anioenigh'/vivienda.dta", ///
			nogen keepus(ubica_geo tenencia)
		capture rename factor_hog factor

		** 2.4. Gasto en educación *
		replace inscrip = 0 if inscrip == .
		replace colegia = 0 if colegia == .
		capture replace material = 0 if material == .

		if `anioenigh' < 2024 {
			** 2.5. Deducciones personales del ISR **
			g deduc_gasto_colegi1 = gasto_anual if clave == "E001"
			g deduc_gasto_colegi2 = gasto_anual if clave == "E002"
			g deduc_gasto_colegi3 = gasto_anual if clave == "E003"
			g deduc_gasto_colegi4 = gasto_anual if clave == "E007"
			g deduc_gasto_colegi5 = gasto_anual if clave == "E004"
			g deduc_STrans_escolar = gasto_anual if clave == "E013"
			g deduc_honor_medicos = gasto_anual if (clave >= "J001" & clave <= "J003") ///
				| (clave >= "J007" & clave <= "J008") | (clave >= "J011" & clave <= "J012") ///
				| (clave >= "J016" & clave <= "J019") | (clave >= "J039" & clave <= "J041")
			g deduc_segur_medicos = gasto_anual if clave == "J071"
			g deduc_gasto_funerar = gasto_anual if clave == "N002"
			g deduc_gasto_donativ = gasto_anual if clave == "N014"
		}

		if `anioenigh' >= 2024 {
			** 2.5. Deducciones personales del ISR **
			g deduc_gasto_colegi1 = gasto_anual if clave == "174111" | clave == "174112" ///
				| clave == "133011" | clave == "133012" | clave == "101011" | clave == "101012"
			g deduc_gasto_colegi2 = gasto_anual if clave == "101021" | clave == "102022"
			g deduc_gasto_colegi3 = gasto_anual if clave == "102001" | clave == "102002"
			g deduc_gasto_colegi4 = gasto_anual if clave == "104011" | clave == "104012"
			g deduc_gasto_colegi5 = gasto_anual if clave == "103001" | clave == "103002"
			g deduc_STrans_escolar = gasto_anual if clave == "073230"
			g deduc_honor_medicos = gasto_anual if clave == "062194" | clave == "062192" ///
				| clave == "064103" | clave == "064202" | clave == "063103" | clave == "063104" ///
				| clave == "063106" | clave == "062193" | clave == "062191" | clave == "062210" ///
				| clave == "062291" | clave == "062292" | clave == "064101" | clave == "064102" ///
				| clave == "064201" | clave == "063101" | clave == "063105" | clave == "063200" ///
				| clave == "063102"
			g deduc_segur_medicos = gasto_anual if clave == "121202" | clave == "121201"
			g deduc_gasto_funerar = gasto_anual if clave == "139092"
			g deduc_gasto_donativ = gasto_anual if clave == "173417"
		}

		** 2.6. Unión de claves de IVA y IEPS **
		merge m:1 (clave) using "${SIMROOT}/raw/ENIGH/`aniocat'/clave_iva.dta", ///
			nogen keepus(descripcion `claveiva' clase_de_actividad*) keep(matched master)
		encode iva201, gen(tiva)
		compress
		save "${SIMROOT}/raw/temp/`anioenigh'/pre_iva.dta", replace
	}

	** 2.7. Valor agregado del último eslabón — Censo Económico **
	*  VA ratio = VACB / PBT (Valor Agregado Censal Bruto / Producción Bruta Total)
	*  Mide qué fracción del precio final es valor creado en el sector. Se usa en el IVA de los exentos (§5); en el IEPS, hasta el 30-dic-2026.
	capture confirm file "${SIMROOT}/raw/temp/`anioenigh'/va_por_clase_actividad.dta"
	if _rc != 0 {
		use "${SIMROOT}/raw/ENIGH/`anioenigh'/censo_eco_municipios.dta", clear
		rename codigo clase_de_actividad

		collapse (sum) A111A A131A, by(clase_de_actividad)

		gen double va_ratio = A131A / A111A
		replace va_ratio = . if A111A <= 0
		replace va_ratio = 0 if va_ratio < 0 & !missing(va_ratio)
		replace va_ratio = 1 if va_ratio > 1 & !missing(va_ratio)

		keep clase_de_actividad va_ratio
		summ va_ratio, detail
		save "${SIMROOT}/raw/temp/`anioenigh'/va_por_clase_actividad.dta", replace
	}

	** 2.8. Merge jerárquico: VA ratio → registros de gasto **
	capture confirm file "${SIMROOT}/raw/temp/`anioenigh'/pre_iva_final.dta"
	if _rc != 0 {
		* Construir lookup tables jerárquicos (6→5→4→3→2 dígitos)
		use "${SIMROOT}/raw/temp/`anioenigh'/va_por_clase_actividad.dta", clear
		tostring clase_de_actividad, replace
		tempfile LU6 LU5 LU4 LU3 LU2
		forvalues n = 6(-1)2 {
			preserve
			gen code = substr(clase_de_actividad, 1, `n')
			bys code: egen double va_mean = mean(va_ratio)
			duplicates drop code, force
			keep code va_mean
			save `LU`n'', replace
			restore
		}

		use "${SIMROOT}/raw/temp/`anioenigh'/pre_iva.dta", clear

		forvalues k = 1/6 {
			gen double va`k' = .
			foreach n in 6 5 4 3 2 {
				tostring clase_de_actividad`k', replace force
				gen code = substr(clase_de_actividad`k', 1, `n')
				merge m:1 code using `LU`n'', keep(master match) nogen
				replace va`k' = va_mean if missing(va`k') & !missing(va_mean)
				drop code va_mean
			}
		}

		save "${SIMROOT}/raw/temp/`anioenigh'/pre_iva_final.dta", replace
	}

	use "${SIMROOT}/raw/temp/`anioenigh'/pre_iva_final.dta", clear
	order folioviv-porcentaje_ieps201 *1 *2 *3 *4 *5 *6
	* FLAG 47 (libro27): cruce de la clave del año con clave_iva.dta (descripcion viene del catálogo) *
	quietly count if descripcion != ""
	local cruce_iva = r(N)/_N*100
	if `cruce_iva' < 50 noisily _log aviso, tipo(FLAG) num(47) texto("ENIGH `anioenigh': clave_iva.dta (`aniocat') cruza `=strtrim(string(`cruce_iva', "%5.1f"))' % del gasto; valor agregado = promedio") ref("Expenditure.do header, FLAG 47") rojo
	else noisily _log linea "ENIGH `anioenigh': catálogo clave_iva.dta de la ENIGH `aniocat', cruza `=strtrim(string(`cruce_iva', "%5.1f"))' % de los registros de gasto"

	** 2.9a Marcas para las categorías del IEPS que la clave de 2018 no separa **
	* Qué hace: paq_internet = 1 en los paquetes que incluyen internet; reposteria = 1 en «Otros productos de repostería».
	* Por qué: se marcan antes de soltar la clave de 2024, porque la de 2018 junta en R010 dos paquetes con internet y el de teléfono y televisión,
	*   que no lo trae, y en A209 las golosinas y la repostería. Antes de 2024, R010 es «Paquete de internet y teléfono»; R011, «Paquete de
	*   internet, teléfono y televisión de paga», y la repostería no tiene clave aparte. Descripciones: clave_iva.dta de 2016 y de 2024.
	* Cuándo cambió y quién lo aprobó: 30-dic-2026; decisión de Ricardo Cantú. Dónde se usa: §2.13. *
	g byte paq_internet = 0
	g byte reposteria = 0
	if `anioenigh' >= 2024 {
		replace paq_internet = 1 if inlist(clave, "083401", "083403", "083404", "083405")
		replace reposteria = 1 if clave == "011893"
	}
	else replace paq_internet = 1 if inlist(clave, "R010", "R011")

	** 2.9a-bis Claves de 2024 cuya clave de 2018 no corresponde al producto **
	* Qué hace: ieps_2024 guarda la categoría del IEPS (los números de §2.13) de las claves de 2024 que la clave de 2018 clasifica mal. Vacía, manda
	*   la de 2018. Antes de 2024 queda vacía siempre.
	* Por qué: el INEGI abrió claves nuevas, y al llevarlas a la de 2018 unas cayeron en un producto distinto. Descripciones: INEGI, ENIGH 2024,
	*   «Catálogo para gastos del hogar» (2025).
	* Sin IEPS (12): no son cerveza ni bebida alcohólica, y pagaban como tales.
	*   011862, hielo: iba a A224, cerveza.
	*   012400, bebidas a base de cacao y chocolate: iba a A223, coñac y brandy.
	*   012907, otras bebidas no alcohólicas (soya con jugo, coctel de tomate y jarabes): iba a A225, anís.
	*   POR CONFIRMAR: 012400 y 012907 causan la cuota de las bebidas saborizadas en lo que lleve azúcares añadidos (LIEPS, artículos 2, fracción I,
	*   inciso G, y 3, fracción XVIII). La encuesta no dice cuáles los llevan.
	* 021303, «Cerveza light y sin alcohol», sigue en cerveza: incluye la de bajo contenido alcohólico, que paga 26.5 %, y la ley define la cerveza sin
	*   pedir un mínimo de alcohol (LIEPS, artículo 3, fracción II). La clave no separa la que no lleva alcohol. POR CONFIRMAR.
	* Juegos con apuestas y sorteos (5): 094700, juegos de azar. Iba a E029, centros nocturnos, y §2.13 busca E031: no pagaba. La clave de 2024 mide el
	*   cargo por el servicio, lo pagado menos los premios, que es la base de la ley (LIEPS, artículo 18).
	* Resto del cruce, solo lo que contradice la ley o la descripción:
	*   012603, refrescos de dieta: sin IEPS. En 2024 la cuota solo gravaba azúcares (LIEPS, artículo 3, fracción XVIII); los edulcorantes, desde 2026.
	*   011795, papas congeladas: sin IEPS. No son botana; iban con las papas fritas en bolsa, A106.
	*   011191, botanas elaboradas con cereales, y 181167, semillas tostadas, saladas o enchiladas: pagan 8 % como botanas (LIEPS, artículo 2, fracción
	*     I, inciso J, numeral 1), en la rama 3119 (15). No pagaban: iban a A022 y A146.
	*   045221, gas LP por tubería: paga la cuota del gas LP (10). Iba a R003, gas natural, que no paga.
	*   072230, otros combustibles para vehículos, gas LP el primero que nombra el INEGI: paga la cuota del gas LP (10) y no la de gasolinas y diésel.
	*     Iba a F009, diésel. 1-ene-2027; decisión de Ricardo Cantú de ese día, sacar el gas LP del petrolero. Antes de 2024, F009 los junta.
	*   Hasta 14 grados, 26.5 % (17; LIEPS, artículo 2, fracción I, inciso A, numeral 1). Pagaban 30 %: 021211, vino de uva; 021220, sidra; 181148,
	*     pulque y fermentados de maíz, y 181149, rompope. Pagaban 53 %: 021212, champagne, y 021902, bebidas preparadas con alcohol. Grados:
	*     NOM-199-SCFI-2017. El vino de uva puede pasar de 14 grados; la encuesta no lo separa y se toma el de mesa.
	* Límite: las encuestas anteriores a 2024 traen las mismas tasas de vino, sidra, pulque y rompope, y las botanas de cereal sin IEPS; no se tocaron.
	* Cuándo cambió y quién lo aprobó: 31-dic-2026; orden de Ricardo Cantú del 28-dic-2026, corregir los errores de lectura de la ley.
	* Dónde se usa: §2.13, y el precio del gas LP de §2.16. El IVA usa categ_iva y no cambia. *
	g byte ieps_2024 = .
	if `anioenigh' >= 2024 {
		replace ieps_2024 = 12 if inlist(clave, "011862", "012400", "012907", "012603", "011795")
		replace ieps_2024 = 5 if clave == "094700"
		replace ieps_2024 = 15 if inlist(clave, "011191", "181167")
		replace ieps_2024 = 10 if inlist(clave, "045221", "072230")
		replace ieps_2024 = 17 if inlist(clave, "021211", "021212", "021220", "021902", "181148", "181149")
	}

	** 2.9a-ter Claves de 2024 cuyo IVA no es el de su clave de 2018 **
	* Qué hace: iva_2024 guarda la categoría del IVA (los números de §2.12) de esas claves. Vacía, manda la de 2018. Antes de 2024 queda vacía siempre.
	* Por qué: las mismas claves mal cruzadas de §2.9a-bis, vistas en el IVA.
	*   011862, hielo: tasa cero (LIVA, artículo 2-A, fracción I, inciso c). Su clave de 2018 es la de la cerveza.
	*   011925, otros alimentos para bebé: tasa cero, son alimentos. Comparten clave de 2018 con los jugos para bebé, que pagan.
	*   012902, agua con sabor: paga, es agua compuesta (mismo inciso). Comparte clave de 2018 con el agua natural.
	*   094700, juegos de azar: exento (§2.12). Su clave de 2018 es la de los centros nocturnos, que pagan.
	*   POR CONFIRMAR, siguen a tasa cero, en «Canasta básica»: 011911, alimentos preparados, enlatados, congelados o empacados, listos para
	*     consumirse, y 011892, gelatina preparada. La ley grava lo preparado para consumirse donde se vende, para llevar o a domicilio, y la
	*     Resolución Miscelánea Fiscal deja fuera lo envasado al vacío o en atmósfera modificada (reglas 4.3.6 y 4.3.7 en 2016). La clave junta las
	*     dos cosas. Comparten clave de 2018 con las hamburguesas, los tacos y los guisados, que pagan.
	* Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026. Dónde se usa: §2.12. *
	g byte iva_2024 = .
	if `anioenigh' >= 2024 {
		replace iva_2024 = 1 if inlist(clave, "011862", "011925")
		replace iva_2024 = 3 if inlist(clave, "011892", "011911")
		replace iva_2024 = 11 if clave == "012902"
		replace iva_2024 = 12 if clave == "094700"
	}

	** 2.9a-quater Puente de rubros, con la clave del propio año **
	* Qué hace: une a cada registro el rubro de §2.0a. Se hace aquí porque la línea siguiente suelta la clave de 2024.
	* Qué lo detiene: una clave con gasto que no está en el catálogo de la encuesta. Sin su descripción no se sabe a qué rubro va.
	* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. Dónde se usa: §2.9b y §2.11. *
	merge m:1 clave using `puente', keep(master match) keepusing(puente_de puente_a) nogen
	quietly count if descripcion == "" & gasto_anual > 0 & gasto_anual < .
	if r(N) > 0 {
		local sin_cat = r(N)
		quietly levelsof clave if descripcion == "" & gasto_anual > 0 & gasto_anual < ., local(claves_sin) clean
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.9a-quater: `sin_cat' registros con gasto de la ENIGH `anioenigh' no están en el catálogo `aniocat': `claves_sin'. El módulo se detiene") ref("enigh-rubros.csv") rojo
		exit 459
	}

	if `anioenigh' >= 2024 drop clave // Quedarnos con la clave_2018

	** 2.9b Lo que la ENIGH registra y el SCN no cuenta como P.3 de los hogares (8.16b; CUAD-1 §8 bis fichas 5 y 6, FLAG 33; firma §B) **
	*   gastotarjetas (claves TB01-TB16, sin tipo_gasto): el pago de la tarjeta es un flujo financiero, no el consumo del trimestre: fuera.
	*   G2 (regalos otorgados a otros hogares): el consumo se cuenta una sola vez, en quien lo recibe (G5): fuera.
	*   Los montos se declaran (escalares ExpTarjetas, ExpRegalosG2) y van a la nota del cuadro de anclas de §4. En pre_iva_final.dta las filas de
	*   gastotarjetas traen el factor vacio: se toma de concentrado solo para medirlas. *
	* libro27 (entregable 5): la clave TB del propio año (clave_2018 en 2024; la clave de la ENIGH antes) *
	capture confirm variable clave_2018, exact
	if `anioenigh' >= 2024 & _rc == 0 g byte exp_tarjeta = substr(clave_2018, 1, 2) == "TB"
	else g byte exp_tarjeta = substr(clave, 1, 2) == "TB"
	g byte exp_g2 = tipo_gasto == "G2"
	* Lo que no es consumo, marcado «Fuera» en enigh-rubros.csv (§2.0a).
	*   Qué hace: saca la construcción y ampliación de la vivienda; las ayudas a parientes y a otros, los donativos, las indemnizaciones y las
	*     contribuciones para obras públicas; las pérdidas y robos; los pagos financieros y la compra de activos, y los pagos con tarjeta TR01 a TR15.
	*   Por qué: cuentas nacionales no los cuenta en el consumo de los hogares, y aquí se multiplicaban por el factor de un rubro y pagaban IVA. Los TR
	*     son pagos de tarjeta, como los TB; no salían porque la línea de arriba solo busca TB.
	*   Los donativos siguen siendo deducibles: deduc_fuera guarda las deducciones del ISR de estos renglones y §2.19 las regresa a deducciones.dta.
	*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027.
	*   Dónde se usa: la base de §3, §4 y §5. Los montos, escalares ExpConstruccion, ExpTransferencias y ExpTarjetasTR, van a la nota del cuadro de §4.
	*   Las cuentas de transferencias no cambian: NTA.do lee ayudas y donativos de la encuesta, no de esta base. *
	g byte exp_fuera = puente_a == 0 & !exp_tarjeta & !exp_g2
	tempfile deduc_fuera
	preserve
	keep if exp_fuera
	collapse (sum) deduc_*, by(folioviv foliohog numren)
	save `deduc_fuera'
	restore
	preserve
	keep if exp_tarjeta | exp_g2 | exp_fuera
	g byte exp_clase = cond(substr(clave, 1, 2) == "TR", 1, cond(substr(clave, 1, 1) == "K", 2, 3)) if exp_fuera
	drop factor
	merge m:1 (folioviv foliohog) using "${SIMROOT}/raw/ENIGH/`anioenigh'/concentrado.dta", nogen keepus(`pondera') keep(master match)
	capture rename factor_hog factor
	tabstat gasto_anual if exp_tarjeta [aw=factor], stat(sum) save
	local exp_tarjetas = r(StatTotal)[1,1]
	tabstat gasto_anual if exp_g2 [aw=factor], stat(sum) save
	local exp_g2 = r(StatTotal)[1,1]
	forvalues j = 1/3 {
		quietly summarize gasto_anual [aw=factor] if exp_clase == `j', meanonly
		local exp_c`j' = r(sum)
	}
	restore
	escalar mxn ExpTarjetas = `exp_tarjetas'
	escalar mxn ExpRegalosG2 = `exp_g2'
	escalar mxn ExpTarjetasTR = `exp_c1'
	escalar mxn ExpConstruccion = `exp_c2'
	escalar mxn ExpTransferencias = `exp_c3'
	noisily _log aviso, tipo(Nota) texto("fuera del consumo, bn: construcción `=strtrim(string(`exp_c2'/1e9, "%12.3fc"))'; ayudas y finanzas `=strtrim(string(`exp_c3'/1e9, "%12.3fc"))'; tarjetas TR `=strtrim(string(`exp_c1'/1e9, "%12.3fc"))'") ref("§2.9b")
	noisily _log aviso, tipo(FLAG) num(33) texto("gasto con tarjeta TB01-TB16 fuera de la base del consumo: `=strtrim(string(`exp_tarjetas'/1e9, "%12.3fc"))' bn MXN `anioenigh', flujo financiero") ref("CUAD-1 §8 bis")
	noisily _log aviso, tipo(Nota) texto("regalos otorgados G2 fuera de la base: `=strtrim(string(`exp_g2'/1e9, "%12.3fc"))' bn; el consumo se cuenta en quien lo recibe, G5") ref("CUAD-1 ficha 5")
	drop if exp_tarjeta | exp_g2 | exp_fuera
	drop exp_tarjeta exp_g2 exp_fuera

	egen proporcion = rowmean(va1 va2 va3 va4 va5 va6)

	summ proporcion [aw=factor]
	replace proporcion = r(mean) if missing(proporcion)

	* Mostrar proporción promedio ponderada
	noisily _log linea "Proporción de valor agregado del último eslabón (VACB/PBT, Censo Económico): `=strtrim(string(r(mean), "%8.4f"))'"

	** 2.9. Estado y ubicación geográfica ***
	g estado = substr(folioviv,1,2)
	replace ubica_geo = substr(ubica_geo,1,5)
	destring ubica_geo estado, replace

	* Frontera norte *
	g front = estado==2 | estado==3 ///
		| ubica_geo==05002 | ubica_geo==05012 | ubica_geo==05013 | ubica_geo==05014 ///
		| ubica_geo==05022 | ubica_geo==05023 | ubica_geo==05025 | ubica_geo==05038 ///
		| ubica_geo==08005 | ubica_geo==08015 | ubica_geo==08028 | ubica_geo==08035 ///
		| ubica_geo==08037 | ubica_geo==08042 | ubica_geo==08052 | ubica_geo==08053 ///
		| ubica_geo==19005 | ubica_geo==26002 | ubica_geo==26004 | ubica_geo==26017 ///
		| ubica_geo==26019 | ubica_geo==26027 | ubica_geo==26035 | ubica_geo==26039 ///
		| ubica_geo==26043 | ubica_geo==26048 | ubica_geo==26055 | ubica_geo==26059 ///
		| ubica_geo==26060 | ubica_geo==26070 | ubica_geo==28007 | ubica_geo==28014 ///
		| ubica_geo==28015 | ubica_geo==28022 | ubica_geo==28024 | ubica_geo==28025 ///
		| ubica_geo==28027 | ubica_geo==28032 | ubica_geo==28033 | ubica_geo==28040 ///
	/* Frontera sur */ ///
		| estado== 23      | ubica_geo==04010 | ubica_geo==04011 | ubica_geo==07006 ///
		| ubica_geo==07010 | ubica_geo==07015 | ubica_geo==07019 ///
		| ubica_geo==07034 | ubica_geo==07035 | ubica_geo==07036 | ubica_geo==07041 ///
		| ubica_geo==07053 | ubica_geo==07055 | ubica_geo==07057 ///
		| ubica_geo==07059 | ubica_geo==07052 | ubica_geo==07070 | ubica_geo==07087 ///
		| ubica_geo==07089 | ubica_geo==07099 | ubica_geo==07102 ///
		| ubica_geo==07105 | ubica_geo==07114 | ubica_geo==07115 | ubica_geo==07116 ///
		| ubica_geo==20079 | ubica_geo==27001 | ubica_geo==27017


	** 2.10. Variables auxiliares **
	g letra = substr(clave,1,1)
	g letra2 = substr(clave,2,1)
	replace letra2 = "" if letra2 != "R" & letra2 != "B"

	g num = substr(clave,2,.) if letra2 != "R" & letra2 != "B"
	replace num = substr(clave,3,.) if letra2 == "R" | letra2 == "B"
	destring num, replace
	replace num = num - 900 if letra == "T" & (letra2 != "R" & letra2 != "B")

	g rentab = tenencia == "1" | tenencia == "3"


	** 2.11. SNA categorías **
	g categ = 1 if letra == "A" & num <= 214
	replace categ = 1 if letra == "T" & num == 1
	replace categ = 2 if letra == "A" & num >= 215 & num <= 222
	replace categ = 3 if letra == "A" & num >= 223 & num <= 238
	replace categ = 4 if letra == "A" & num >= 239 & num <= 241
	replace categ = 5 if letra == "H" & num <= 83
	replace categ = 5 if letra == "T" & num == 9
	replace categ = 6 if letra == "H" & num >= 84 & num <= 122
	replace categ = 7 if letra == "G" & num <= 4
	replace categ = 7 if letra == "G" & num >= 101
	replace categ = 7 if letra == "R" & num >= 3 & num <= 4
	replace categ = 8 if letra == "R" & num == 2
	replace categ = 9 if letra == "R" & num == 1
	replace categ = 10 if letra == "G" & num >= 5 & num <= 16
	replace categ = 10 if letra == "R" & num == 13
	replace categ = 10 if letra == "K"
	replace categ = 10 if letra == "T" & num == 7
	replace categ = 10 if letra == "T" & num == 12
	replace categ = 11 if letra == "J"
	replace categ = 11 if letra == "T" & num == 11
	replace categ = 12 if letra == "M" & num >= 7 & num <= 9
	replace categ = 13 if letra == "F" & num >= 7
	replace categ = 13 if letra == "R" & num == 12
	replace categ = 14 if letra == "B"
	replace categ = 14 if letra == "M" & num <= 6
	replace categ = 14 if letra == "T" & num == 2
	replace categ = 14 if letra == "T" & num == 14
	replace categ = 15 if letra == "F" & num <= 6
	replace categ = 15 if letra == "R" & num >= 5 & num <= 11
	replace categ = 15 if letra == "T" & num == 6
	replace categ = 16 if letra == "E" & num >= 8
	replace categ = 16 if letra == "L" & num <= 26
	replace categ = 16 if letra == "T" & num == 5
	replace categ = 16 if letra == "T" & num == 13
	replace categ = 17 if letra == "E" & num <= 7
	replace categ = 18 if letra == "A" & num >= 242 & num <= 247
	replace categ = 18 if letra == "N" & num >= 3 & num <= 5
	replace categ = 19 if letra == "C"
	replace categ = 19 if letra == "D"
	replace categ = 19 if letra == "H" & num >= 123
	replace categ = 19 if letra == "I"
	replace categ = 19 if letra == "L" & num >= 27
	replace categ = 19 if letra == "M" & num >= 10 & num <= 18
	replace categ = 19 if letra == "N" & num <= 2
	replace categ = 19 if letra == "N" & num >= 6
	replace categ = 19 if letra == "T" & num == 3
	replace categ = 19 if letra == "T" & num == 4
	replace categ = 19 if letra == "T" & num == 8
	replace categ = 19 if letra == "T" & num == 10
	replace categ = 19 if letra == "T" & num == 15
	replace categ = 19 if categ == .

	* 8.16b (CUAD-1 §8 bis ficha 6; firma §B): COICOP 04.5 y D.59. Gas LP, combustibles solidos y otros combustibles (G009-G016) y gas natural
	* (R003) son «electricidad, gas y otros combustibles» (BIE 724614), no articulos para el hogar ni alquileres: TT<Elec> 4.91 media clasificacion,
	* no subreporte. Predial (R004) y tenencia (R012) son D.59 (impuestos corrientes sobre la propiedad), no consumo: salen de la base y quedan
	* declarados (escalares ExpPredialD59, ExpTenenciaD59); la LIF los lleva en OTROSK (per capita en el fiscal). *
	replace categ = 9 if letra == "G" & num >= 9 & num <= 16
	replace categ = 9 if letra == "R" & num == 3
	g byte exp_d59 = letra == "R" & (num == 4 | num == 12)
	tabstat gasto_anual if exp_d59 & num == 4 [aw=factor], stat(sum) save
	local exp_predial = r(StatTotal)[1,1]
	tabstat gasto_anual if exp_d59 & num == 12 [aw=factor], stat(sum) save
	local exp_tenencia = r(StatTotal)[1,1]
	escalar mxn ExpPredialD59 = `exp_predial'
	escalar mxn ExpTenenciaD59 = `exp_tenencia'
	noisily _log aviso, tipo(Nota) texto("predial R004 `=strtrim(string(`exp_predial'/1e9, "%12.3fc"))' y tenencia R012 `=strtrim(string(`exp_tenencia'/1e9, "%12.3fc"))' bn fuera del consumo: D.59, viven en OTROSK de la LIF") ref("CUAD-1 ficha 6")
	drop if exp_d59
	drop exp_d59

	* Puente de rubros (§2.0a).
	*   Qué hace: la clave que está en enigh-rubros.csv toma el rubro del archivo; las demás conservan el de arriba. Antes comprueba que el rubro de
	*     arriba sea el que el archivo llama «anterior»; si no, el archivo ya no corresponde a este código y el módulo se detiene.
	*   Por qué: con el rubro equivocado, el gasto se multiplica por el factor de otro rubro.
	*   Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027.
	*   Dónde se usa: los 19 gas_pc_ de §3 y §4, que leen Households.do, NTA.do, TasasEfectivasMicro.ado y los Sankeys; y el factor del IVA, §3.0. *
	quietly count if puente_a < . & puente_de != categ
	if r(N) > 0 {
		local mal_puente = r(N)
		quietly levelsof clave if puente_a < . & puente_de != categ, local(claves_mal) clean
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.11: en `mal_puente' registros el rubro anterior de enigh-rubros.csv no es el de este código: `claves_mal'. El módulo se detiene") ref("enigh-rubros.csv") rojo
		exit 459
	}
	quietly count if inrange(puente_a, 1, 19)
	local puente_reg = r(N)
	quietly summarize gasto_anual [aw=factor] if inrange(puente_a, 1, 19), meanonly
	noisily _log linea "Puente de rubros, catálogo `aniocat': `puente_n' claves; cambian `=strtrim(string(`puente_reg', "%12.0fc"))' registros, `=strtrim(string(r(sum)/1e9, "%12.3fc"))' bn de la encuesta"
	replace categ = puente_a if inrange(puente_a, 1, 19)
	g byte financiero = puente_a == -1
	drop puente_de puente_a

	label define categ2 1 "Alimentos" /// Alimentos
		2 "Bebidas no alcohólicas" /// Bebidas no alcohólicas
		3 "Bebidas alcohólicas" /// Bebidas alcohólicas
		4 "Tabaco" /// Tabaco
		5 "Prendas de vestir" /// Prendas de vestir
		6 "Calzado" /// Calzado
		7 "Alquileres y vivienda" /// Alquileres y vivienda
		8 "Agua" /// Agua
		9 "Electricidad" /// Electricidad
		10 "Artículos para el hogar" /// Artículos para el hogar
		11 "Salud" /// Salud
		12 "Adquisición de vehículos" /// Adquisición de vehículos
		13 "Transporte personal" /// Transporte personal
		14 "Servicios de transporte" /// Servicios de transporte
		15 "Comunicaciones" /// Comunicaciones
		16 "Recreación y cultura" /// Recreación y cultura
		17 "Educación" /// Educación
		18 "Restaurantes y hoteles" /// Restaurantes y hoteles
		19 "Otros diversos" // Otros diversos

	label define categ 1 "Alim" /// Alimentos
		2 "BebN" /// Bebidas no alcohólicas
		3 "BebA" /// Bebidas alcohólicas
		4 "Taba" /// Tabaco
		5 "Vest" /// Prendas de vestir
		6 "Calz" /// Calzado
		7 "Alqu" /// Alquileres efectivos
		8 "Agua" /// `Agua'
		9 "Elec" /// Electricidad
		10 "HogaT" /// Artículos para el hogar
		11 "SaluT" /// Salud
		12 "Vehi" /// Adquisición de vehículos
		13 "FTra" /// Transporte personal
		14 "STra" /// Servicios de transporte
		15 "ComuT" /// Comunicaciones
		16 "RecrT" /// Recreación y cultura
		17 "EducT" /// Educación
		18 "RestT" /// Restaurantes y hoteles
		19 "DiveT" // Otros diversos
	label values categ categ


	** 2.12 IVA categorías **
	* Comidas, bebidas, alcohol y tabaco. Claves de 2018; las de 2024 que no les corresponden van en §2.9a-ter.
	*   Qué hace: pasan a pagar la tasa general.
	*     «Fuera del hogar» (2): pizzas, carnitas, pollo rostizado, barbacoa y otros alimentos preparados (A198 a A202), y desayunos, comidas, cenas,
	*       entrecomidas y eventos (A243 a A247). La ley grava los alimentos preparados para consumirse donde se venden, también para llevar y a
	*       domicilio (LIVA, artículo 2-A, fracción I, último párrafo). A200, A202 y A243 a A245 estaban en «Canasta básica».
	*     «Otros» (11), gravado:
	*       Bebidas distintas de la leche, aunque sean alimentos, con los jugos, néctares y concentrados (artículo 2-A, fracción I, inciso b,
	*         numeral 1): jugos para bebé (A197), agua mineral (A216), aguas preparadas y jugos naturales (A217), jugos envasados (A218), refrescos
	*         (A220), energéticas (A221) y otras (A222). Concentrados y polvos para preparar bebidas (A219): numerales 1 y 2.
	*       Cerveza y alcohol (A223 a A238): mismo numeral 1.
	*       Tabaco (A239 a A241): no es alimento ni está en el artículo 2-A; paga la tasa general (artículo 1).
	*     Agua natural (A215): a tasa cero solo en envases de 10 litros o más (inciso c). Supuesto: la encuesta no trae el envase, y se usan los litros
	*       de la compra. Mediana del precio por litro en la ENIGH 2024: 12 pesos o más en compras de menos de 5 litros, 1 peso desde 18.
	*   Por qué: estaban a tasa cero y la ley los grava. Van en «Otros» y no en un renglón nuevo para no cambiar IVAT, el contrato del formulario.
	*   Límite: antes de 2024, A222 junta el hielo, que va a tasa cero, con otras bebidas; paga completa.
	*   POR CONFIRMAR, siguen a tasa cero: yogurt y bebidas de leche (A091; la Suprema Corte grava el yogurt para beber y la clave lo junta con el
	*     sólido), leche de soya y otras leches (A081), preparaciones de bebidas a base de café (012203, con A177), té soluble (A179) y los chicles,
	*     que pagan (numeral 5) y van con los dulces (A209).
	*   La ley y la regla se consultaron en páginas que las reproducen, no en el documento oficial.
	*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026. Dónde se usa: §5, §2.17b y §6.0. *
	local agua_litros = 10
	g categ_iva = 1 if letra == "A"
	replace categ_iva = 2 if letra == "A" & ((num >= 198 & num <= 202) | (num >= 243 & num <= 247))
	replace categ_iva = 3 if letra == "A" & ((num == 1 | num == 4 | num == 9 | num == 10 | num == 12 | num == 13 | num == 19 | num == 25 | num == 34 | num == 38 | num == 42 | num == 48 | num == 55 | num == 57 | num == 58 | num == 59 | num == 62 | num == 66 | num == 75 | num == 85 | num == 87 | num == 91 | num == 93 | num == 95 | num == 102 | num == 112 | num == 115 | num == 116 | num == 117 | num == 118 | num == 124 | num == 137 | num == 154 | num == 158 | num == 160 | num == 166 | num == 173))
	replace categ_iva = 4 if (letra == "L" & (num == 029)) | (letra == "A" & (num == 213 | num == 214))
	replace categ_iva = 5 if letra == "J" & ((num == 9 | (num >= 20 & num <= 38) | num == 42 | (num >= 44 & num <= 59) | num == 64))
	replace categ_iva = 6 if letra == "B"
	replace categ_iva = 7 if (letra == "M" & num == 1) | (letra == "B" & num == 6)
	replace categ_iva = 8 if letra == "E" & (num >= 1 & num <= 7)
	replace categ_iva = 9 if letra == "G" & ((num >= 1 & num <= 3) | (num >= 101 & num <= 106))
	replace categ_iva = 10 if letra == "D" & num == 15
	replace categ_iva = 11 if letra == "A" & (num == 197 | inrange(num, 216, 241))
	replace categ_iva = cond(cantidad >= `agua_litros' & cantidad < ., 3, 11) if letra == "A" & num == 215
	* Juegos con apuestas y sorteos (12).
	*   Qué hace: la lotería y los juegos de azar (E031; 094700 en la ENIGH 2024) quedan exentos, en su propia categoría.
	*   Por qué: la ley exenta los billetes y comprobantes para participar en loterías, rifas, sorteos y juegos con apuestas (LIVA, artículo 9,
	*     fracción V). Iban en «Otros», a la tasa general. No tienen renglón en IVAT ni en el formulario del sitio: IVACategorias.ado fija el
	*     tratamiento, exento, para no cambiar ese contrato.
	*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026. Dónde se usa: §5 y el IEPS (§6.0). *
	replace categ_iva = 12 if letra == "E" & num == 31
	replace categ_iva = 11 if categ_iva == . //& tiva != .
	replace categ_iva = iva_2024 if iva_2024 < .		// claves de 2024 que no siguen a la de 2018 (§2.9a-ter)
	drop iva_2024

	label define categ_iva 1 "Alimentos" ///
		2 "FueraHog" ///
		3 "CanastaBas" ///
		4 "Mascotas" ///
		5 "Medicinas" ///
		6 "TransporteLoc" ///
		7 "TransporteFor" ///
		8 "Educación" ///
		9 "Alquiler" ///
		10 "Mujer" ///
		11 "Otros" ///
		12 "Juegos"
	label values categ_iva categ_iva

	label define categ_iva2 1 "Otros alimentos" ///
		2 "Fuera del hogar" ///
		3 "Canasta básica" ///
		4 "Mascotas" ///
		5 "Medicinas" ///
		6 "Transporte local" ///
		7 "Transporte foráneo" ///
		8 "Educación" ///
		9 "Alquiler y vivienda" ///
		10 "Productos femeninos" ///
		11 "Otros gastos" ///
		12 "Juegos y sorteos"

	** 2.13 IEPS categorías **
	g categ_ieps = 1 if (letra == "A" & (num == 224))
	replace categ_ieps = 2 if (letra == "A" & num == 225 | num == 226 | num == 227 | num == 228 | num == 231 | num == 232 | num == 234)
	replace categ_ieps = 3 if (letra == "A" & (num == 223 | num == 229 | num == 230 | num == 233 | num == 235 | num == 236 | num == 237 | num == 238))
	replace categ_ieps = 4 if (letra == "A" & (num >= 239 & num <= 241))
	replace categ_ieps = 5 if (letra == "E" & num == 031)
	* Telecom, sin la compra del teléfono celular.
	*   Qué hace: F002 queda sin IEPS. Es «Equipo telefónico móvil (teléfono celular)», 081200, en la ENIGH 2024 y «Teléfonos celulares: pago
	*     inicial y equipo» en las anteriores. Siguen pagando la recarga (F003; 083201) y el plan (R007; 083202).
	*   Por qué: el impuesto grava los servicios de telecomunicaciones, no los aparatos (LIEPS, artículo 2, fracción II, inciso C).
	*   Límite: antes de 2024 la clave junta el equipo con el pago inicial del plan, y sale completa.
	*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 30-dic-2026. Dónde se usa: §6. Su IVA no cambia (§2.12). *
	replace categ_ieps = 6 if (letra == "F" & (num == 1 | num == 3)) ///
		| (letra == "K" & num == 3) | (letra == "R" & ((num >= 5 & num <= 7) | (num >= 9 & num <= 11)))
	replace categ_ieps = 7 if (letra == "A" & num == 221)
	replace categ_ieps = 8 if (letra == "A" & (num == 219 | num == 220))
	replace categ_ieps = 9 if (letra == "A" & ((num >= 180 & num <= 182) | num == 206 | num == 207 | num == 209))
	replace categ_ieps = 10 if (letra == "G" & (num >= 9 & num <= 11))
	replace categ_ieps = 11 if (letra == "F" & (num >= 7 & num <= 9))		// gasolinas y diésel: la base del petrolero (Households.do §12)

	* Paquetes con internet y alimentos por rama.
	*   Qué hace: separa de Telecom los paquetes con internet, que pagan solo por la parte gravada, y parte los alimentos de alto contenido
	*     calórico en categorías por rama de los Cuadros de Oferta y Utilización, porque cada rama tiene su margen (§6.0).
	*     3113, dulces: chocolates (A180 a A182), cajetas (A206), ates, jaleas y crema de cacahuate (A207) y golosinas (A209).
	*     3115, lácteos: helados, nieves y paletas de hielo (A208). Desde el 31-dic-2026.
	*     3118, panadería: otros productos de repostería (clave 011893, solo desde la ENIGH 2024). Con el pan dulce y los pasteles empaquetados, abajo.
	*     3119, otras alimentarias: papas (A106) y flanes y gelatinas (A205). En 2024, también las botanas de cereal y de semillas (§2.9a-bis).
	*   Internet solo (R008; 083301 en la ENIGH 2024) y cibercafé (F006): sin IEPS, como ya estaban (LIEPS, artículo 8).
	*   Cuándo cambió y quién lo aprobó: 30-dic-2026, y los helados el 31-dic-2026; decisiones de Ricardo Cantú del 30-dic-2026. Dónde se usa: §6.
	*   El IVA usa categ_iva y no cambia. *
	replace categ_ieps = 13 if categ_ieps == 6 & paq_internet
	replace categ_ieps = 14 if categ_ieps == 9 & reposteria
	replace categ_ieps = 15 if (letra == "A" & (num == 106 | num == 205))
	replace categ_ieps = 16 if (letra == "A" & num == 208)

	* Alimentos preparados a base de cereales.
	*   Qué hace: pagan 8 % en todas las encuestas. Cada producto toma el margen de su rama (§6.0):
	*     3118, panadería: pan dulce empaquetado (A014; 011138 en la ENIGH 2024) y pasteles y pastelillos empaquetados (A017; 01113A), con la repostería.
	*     3118, galletas dulces (A010; 011135): categoría aparte, porque en el IVA son «Canasta básica» (§2.12) y las demás, «Alimentos», y §2.17b pide
	*       una sola categoría del IVA por cada una del IEPS. Las dos van a tasa cero.
	*     3112, molienda: cereales para el desayuno (A021; 011140).
	*   Por qué: la ley grava los de 275 kilocalorías o más por cada 100 gramos (LIEPS, artículo 2, fracción I, inciso J, numeral 8). Sin etiqueta se
	*     presume que las tienen. No están en la lista de alimentos de consumo básico de la Resolución Miscelánea Fiscal 2024, regla 5.1.4 (5.1.5 en
	*     las de 2018 a 2021), que exceptúa pan no dulce, galletas saladas, cereales sin azúcares y cereales para niños de corta edad.
	*   Claves: son el mismo producto en los catálogos de gastos del INEGI de 2016, 2018, 2020 y 2024. Las encuestas de 2014 y 2022 leen el de 2016 (FLAG 47).
	*   POR CONFIRMAR, siguen sin IEPS: pan dulce a granel (A013; 011137) y pasteles a granel (A016; 011139). Con la ENIGH 2024 darían 5.540 y 0.743
	*     miles de millones de pesos.
	*   POR CONFIRMAR: los cereales sin azúcares están exceptuados y la clave A021 no los separa; pagan todos.
	*   Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 31-dic-2026. Dónde se usa: §2.17b y §6. El IVA no cambia. *
	replace categ_ieps = 14 if (letra == "A" & (num == 14 | num == 17))
	replace categ_ieps = 18 if (letra == "A" & num == 10)
	replace categ_ieps = 19 if (letra == "A" & num == 21)
	replace categ_ieps = 12 if categ_ieps == .
	replace categ_ieps = ieps_2024 if ieps_2024 < .		// claves de 2024 mal cruzadas (§2.9a-bis)
	drop paq_internet reposteria ieps_2024

	label define categ_ieps 1 "Cervezas" ///
		2 "Alcohol 20" ///
		3 "Alcohol 20+" ///
		4 "Tabaco" ///
		5 "Juegos" ///
		6 "Telecom" ///
		7 "BebidasEner" ///
		8 "BebidasSabor" ///
		9 "AltoCal3113" ///
		10 "Combustibles" ///
		11 "Gasolinas" ///
		12 "Sin IEPS" ///
		13 "TelecomPaq" ///
		14 "AltoCal3118" ///
		15 "AltoCal3119" ///
		16 "AltoCal3115" ///
		17 "Alcohol 14" ///
		18 "AltoCal3118CB" ///
		19 "AltoCal3112"
	label values categ_ieps categ_ieps


	** 2.15. Informalidad **
	g informal = lugar_comp == "01" | lugar_comp == "02" | lugar_comp == "03" | lugar_comp == "17"	// Informalidad


	** 2.16. Cálculo de la cantidad anual **
	* Qué hace: cantidad = cantidad reportada × gasto_anual / gasto del registro: litros en bebidas, cigarros en tabaco, kilos en alimentos. Si el
	*   registro no trae cantidad, se estima con el gasto entre el precio mediano del producto; si el producto no tiene precio, queda vacía.
	* Por qué: la ENIGH anota la cantidad y el gasto de la misma compra, y gasto_tri es ese gasto llevado al trimestre: la cantidad del año
	*   guarda la misma proporción. frecuencia solo se pregunta de lo recibido sin comprar («¿Con qué frecuencia lo recibe?»).
	* Unidades. Bebidas: litros (manual del entrevistador, columna de equivalencia en kilogramos o litros). Cigarros: kilos; 1.25 gramos por
	*   cigarro, el factor de Jiménez-Ruiz et al. (2008), Tobacco Control 17(2):105-110, para la ENIGH, igual a los 25 gramos por cajetilla de 20
	*   del catálogo de códigos del INEGI (2005 y 2006). El INEGI anota 1 gramo por cigarro suelto: con ese factor habría 25 % más cigarros.
	*   Puros y otros tabacos: un cigarro por cada 0.75 gramos (LIEPS, artículo 2, fracción I, inciso C).
	* Gas LP (G009): sin cantidad en ningún registro. Precio al público, promedio ponderado nacional al 30-sep-2024 con IVA, centro del
	*   levantamiento: CRE, «Precios al público de gas LP reportados por los distribuidores» (Precios_GLP_20240930.xlsx), consultado el 30-dic-2026.
	* Gasolinas (F007, magna; F008, premium) y diésel (F009): tampoco traen cantidad en ninguna encuesta de 2016 a 2024. Los litros son el gasto entre el
	*   precio promedio nacional al público del 30-sep-2024, con impuestos, el mismo día que el del gas LP: 23.918, 25.353 y 25.478 pesos por litro
	*   (Infobae, nota del 30-sep-2024; Onexpo, edición 298, con datos de PETROIntelligence, da 23.91, 25.35 y 25.47; consultadas el 1-ene-2027).
	*   Por qué hacen falta: la cuota a combustibles fósiles se cobra por litro (§6). Solo pesa la razón entre precios, no su nivel.
	*   POR CONFIRMAR con el archivo de precios de la CRE, que no se pudo abrir. Cambió el 1-ene-2027; decisión de Ricardo Cantú del 1-ene-2027.
	* Cuándo cambió y quién lo aprobó: 30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026. Hasta entonces cantidad = 1 si faltaba frecuencia.
	* Dónde se usa: cant_pc_ en §3 y la cuota del IEPS en §6. *
	local gramos_cigarro = 1.25
	local gramos_tabaco = 0.75
	local precio_glp = 10.3877584063596
	local precio_magna = 23.918
	local precio_premium = 25.353
	local precio_diesel = 25.478

	recast double cantidad
	replace cantidad = cantidad*1000/`gramos_cigarro' if letra == "A" & num == 239
	replace cantidad = cantidad*1000/`gramos_tabaco' if letra == "A" & (num == 240 | num == 241)

	egen double gasto_reg = rowtotal(gasto gasto_nm)
	replace cantidad = . if cantidad <= 0 | gasto_reg <= 0
	replace cantidad = cantidad*gasto_anual/gasto_reg

	g double precio_reg = gasto_anual/cantidad if gasto_anual > 0
	egen double precio_prod = median(precio_reg), by(clave)
	* El gas LP por tubería (045221, clave R003; 31-dic-2026) y el de vehículos (072230, clave F009; 1-ene-2027) toman el mismo precio. Es un supuesto:
	* no se tiene uno aparte. Desde la ENIGH 2024, la categoría 10 solo trae gas LP. *
	if `anioenigh' >= 2024 {
		replace precio_prod = `precio_glp' if categ_ieps == 10 & precio_prod == .
		replace precio_prod = `precio_magna' if categ_ieps == 11 & num == 7 & precio_prod == .
		replace precio_prod = `precio_premium' if categ_ieps == 11 & num == 8 & precio_prod == .
		replace precio_prod = `precio_diesel' if categ_ieps == 11 & num == 9 & precio_prod == .
	}
	g byte cant_estimada = cantidad == . & precio_prod < . & gasto_anual > 0
	replace cantidad = gasto_anual/precio_prod if cant_estimada

	quietly count if gasto_anual > 0
	local n_reg = r(N)
	quietly count if cant_estimada
	local n_est = r(N)
	quietly count if cantidad == . & gasto_anual > 0
	noisily _log linea "Cantidad anual: `=strtrim(string(`n_reg', "%12.0fc"))' registros con gasto; `=strtrim(string(`n_est', "%12.0fc"))' estimados con el precio; `=strtrim(string(r(N), "%12.0fc"))' vacíos"
	noisily _log cuadro clear
	noisily _log cuadro col, titulo("Producto con cuota") flex
	noisily _log cuadro col, titulo("Unidad") ancho(8)
	noisily _log cuadro col, titulo("Registros") fmt(%9.0fc)
	noisily _log cuadro col, titulo("Estimados") fmt(%9.0fc)
	noisily _log cuadro col, titulo("Vacíos") fmt(%9.0fc)
	noisily _log cuadro col, titulo("Precio mediano") fmt(%9.2fc)
	noisily _log cuadro col, titulo("Millones") fmt(%12.1fc)
	foreach k in 4 8 10 11 {
		levelsof num if categ_ieps == `k' & gasto_anual > 0, local(nums)
		foreach n of local nums {
			local cond "categ_ieps == `k' & num == `n' & gasto_anual > 0"
			quietly levelsof clave if `cond', local(cl) clean
			quietly count if `cond'
			local c_reg = r(N)
			quietly count if `cond' & cant_estimada
			local c_est = r(N)
			quietly count if `cond' & cantidad == .
			local c_vac = r(N)
			quietly summarize precio_prod if `cond', meanonly
			local c_pre = r(mean)
			quietly summarize cantidad [aw=factor] if `cond', meanonly
			local c_mil = r(sum)/1e6
			local uni = cond(`k' == 4, "cigarros", "litros")
			noisily _log cuadro fila "`: label categ_ieps `k'', `cl'" "`uni'" "`c_reg'" "`c_est'" "`c_vac'" "`c_pre'" "`c_mil'"
		}
	}
	noisily _log cuadro print, titulo("Cantidad anual de los productos con cuota de IEPS, antes de cuentas nacionales") unidad("pesos de `anioenigh' por unidad; millones de unidades") ref("Expenditure.do §2.16")
	drop gasto_reg precio_reg precio_prod

	* Diésel en litros de gasolina.
	*   Qué hace: cada litro de diésel cuenta cuota_diesel/cuota_gasolinas, 1.2134 litros de gasolina. Así, litros por la cuota de las gasolinas da la cuota
	*     que causa cada uno.
	*   Por qué: gasolinas y diésel van en una sola categoría, que lleva una sola cuota, y la del diésel es mayor. En una categoría propia, el diésel se
	*     repartía dentro de cada hogar con el perfil por edad de 589 registros: le tocaba a menores de 5 años y movía 0.9 % del IEPS petrolero.
	*   El cuadro de arriba trae los litros tal cual. El gasto no cambia.
	*   Cuándo cambió y quién lo aprobó: 1-ene-2027; encargo aprobado por Ricardo Cantú ese día. Dónde se usa: §6.2, la cuota de Gasolinas. *
	replace cantidad = cantidad*`cuota_diesel'/`cuota_gasolinas' if categ_ieps == 11 & num == 9
}
else use letra num categ categ_iva categ_ieps financiero cantidad gasto_anual factor using "${SIMROOT}/raw/temp/`anioenigh'/preconsumption.dta", clear


** 2.17. Prueba: la cantidad de los productos con cuota no es un número de compras **
* Qué hace: por producto con cuota (tabaco, bebidas saborizadas, gas LP, gasolinas y diésel), si más de la mitad de los registros con gasto tiene
*   cantidad 1, el módulo se detiene. Corre en cada corrida, antes de guardar la base nueva o sobre la ya guardada.
* Por qué: una cantidad 1 repetida es una compra contada como un litro o un cigarro; así dieron los refrescos 0.2 miles de millones de IEPS.
* Cuándo cambió y quién lo aprobó: 30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026. Dónde se usa: protege la cuota de §6.2. *
local cant_probados = 0
foreach k in 4 8 10 11 {
	quietly levelsof num if categ_ieps == `k' & gasto_anual > 0, local(nums)
	foreach n of local nums {
		quietly count if categ_ieps == `k' & num == `n' & gasto_anual > 0
		local n_reg = r(N)
		quietly count if categ_ieps == `k' & num == `n' & gasto_anual > 0 & cantidad == 1
		local n_uno = r(N)
		local ++cant_probados
		if `n_uno' > `n_reg'/2 {
			noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.17: `n_uno' de `n_reg' registros de `: label categ_ieps `k'' (`n') tienen cantidad 1; el módulo se detiene") ref("LIEPS, artículo 2") rojo
			exit 459
		}
	}
}
noisily _log linea "Prueba de §2.17: `cant_probados' productos con cuota de IEPS, ninguno con más de la mitad de sus registros en cantidad 1"

** 2.17b. Categoría del IVA de cada categoría del IEPS **
* Qué hace: guarda, en ivade_<categoría del IEPS>, la categoría del IVA (§2.12) de sus productos. Si una categoría del IEPS junta productos de dos
*   categorías del IVA, el módulo se detiene: no habría un solo tratamiento que aplicarle. Se salta la que §6.2 no calcula: sin IEPS (12).
* Por qué: §6.0 quita el IVA solo a lo que el módulo grava, con la misma clasificación con la que §5.2 lo cobra.
* Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú del 30-dic-2026, para los alimentos de alto contenido calórico. Ese mismo
*   día pasó a todas las categorías, por decisión suya del 31-dic-2026. Dónde se usa: §6.0. *
foreach k of numlist 1/11 13/19 {
	quietly levelsof categ_iva if categ_ieps == `k' & gasto_anual > 0 & gasto_anual < ., local(ivas)
	local n_ivas : word count `ivas'
	if `n_ivas' == 0 continue
	local ieps_k = strtoname("`: label categ_ieps `k''")
	if `n_ivas' > 1 {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §2.17b: `ieps_k' junta `n_ivas' categorías del IVA; el módulo se detiene") ref("LIVA, artículo 2-A") rojo
		exit 459
	}
	local ivade_`ieps_k' = strtoname("`: label categ_iva `ivas''")
}

** 2.17c. Gasto de la encuesta por rubro **
* Qué hace: suma el gasto de la encuesta de cada rubro, en pesos del año, y el de los servicios financieros. Corre sobre la base nueva o la guardada.
* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. Dónde se usa: §3.0. *
local i = 0
foreach k of local rubros {
	local ++i
	quietly summarize gasto_anual [aw=factor] if categ == `i', meanonly
	local gasto_`k' = r(sum)
}
quietly summarize gasto_anual [aw=factor] if financiero, meanonly
local gasto_fin = r(sum)

if !`pre_vigente' {

	** 2.18. Guardar pre-base **
	char _dta[regla_cantidad] "`regla_iva'"
	capture drop __*
	compress
	sort folioviv foliohog numren clave

	save "${SIMROOT}/raw/temp/`anioenigh'/preconsumption.dta", replace


	** 2.19. Deducciones personales del ISR **
	collapse (sum) deduc_*, by(folioviv foliohog numren)
	append using `deduc_fuera'		// las de los renglones que §2.9b sacó del consumo: los donativos (1-ene-2027)
	replace numren = "01"
	collapse (sum) deduc_*, by(folioviv foliohog numren)

	capture mkdir "${SIMROOT}/master/`anioenigh'"
	save "${SIMROOT}/master/`anioenigh'/deducciones.dta", replace
}





********************************************************
***                                                  ***
***  3. Integración consumo de hogares + individuos  ***
***                                                  ***
********************************************************
** 3.0. Factor a cuentas nacionales por rubro, para el IVA **
* Qué hace: FIVA guarda, por rubro, cuántas veces cabe el gasto de la encuesta en el de cuentas nacionales: serie del BIE × TTp3 / gasto de la
*   encuesta. Es el mismo factor que §4.1 aplica al consumo. §3.1 y §3.2 lo aplican a cada registro antes de sumar por categoría del IVA, porque una
*   categoría junta varios rubros.
* Por qué: el IVA usaba el factor promedio de todo el consumo, 2.44 en 2024, y el consumo, uno por rubro. Con el promedio, a lo que la encuesta capta
*   bien, como restaurantes y colegiaturas, se le cobraba IVA de más, y a lo que capta poco, como el transporte, de menos.
* Diversos: su factor sale sin los servicios financieros, ni en cuentas nacionales ni en la encuesta. Son más de la mitad del rubro en cuentas
*   nacionales y la encuesta casi no los capta; con ellos, el jabón y los seguros cargarían un consumo que no es suyo. En el consumo no cambian: siguen
*   dentro de Diversos y el consumo cierra igual.
* SUPUESTO: los servicios financieros no pagan IVA. Están exentos los intereses de créditos y algunas comisiones (LIVA, artículo 15, fracción X), pero
*   otras comisiones sí pagan, y no hay dato para separarlas. El IVA de ley de §5 es por eso un piso. §5.3 imprime el techo: si todos pagaran la
*   tasa general.
* Límite: antes de 2024 los servicios financieros no tienen clave propia en la encuesta; van en «Otros gastos diversos», N010, y se quedan en la base.
* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. Hasta entonces, el factor promedio en §5.1.
* Dónde se usa: consumption_categ_iva_pc.dta, y de ahí §5, categ_iva.dta y el submódulo IVA del sitio. El IEPS conserva el factor promedio (§6.1).
* TTp3: razón del consumo del sector hogares entre el de hogares e ISFLSH (consumo_ancla = p3_s14; §4.1). Se calcula aquí desde el 1-ene-2027; antes en §4.1. *
local ConHogS14 = .
local ConISFLSH = .
capture local ConHogS14 = scalar(ConHogS14)
capture local ConISFLSH = scalar(ConISFLSH)
local ComprasN = scalar(ComprasN)
scalar TTp3 = 1
if "$consumo_ancla" == "p3_s14" {
	if `ConHogS14' == . {
		noisily _log aviso, tipo(FLAG) texto("Expenditure: SCN no dejó ConHogS14 (P.3 S.14 de CSI_115); el consumo queda anclado a ConHog BIE (conhog)") ref("CUAD-1 §4.0") rojo
		global consumo_ancla "conhog"
	}
	else scalar TTp3 = (`ConHogS14' - `ComprasN')/`ConHog'
}
matrix FIVA = J(19, 1, .)
matrix rownames FIVA = `rubros'
local marca_fiva ""
local i = 0
foreach k of local rubros {
	local ++i
	local ancla_iva = scalar(`k')
	local base_iva = `gasto_`k''
	if "`k'" == "DiveT" {
		local ancla_iva = `ancla_iva' - `ServF'
		local base_iva = `base_iva' - `gasto_fin'
	}
	matrix FIVA[`i', 1] = `ancla_iva'/`base_iva'*scalar(TTp3)
	if !(FIVA[`i', 1] > 0 & FIVA[`i', 1] < .) {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §3.0: `k' no tiene gasto en la encuesta o serie en cuentas nacionales; no hay factor y el módulo se detiene") ref("Expenditure.do §3.0") rojo
		exit 459
	}
	local marca_fiva "`marca_fiva' `=strtrim(string(FIVA[`i', 1], "%12.8f"))'"		// ocho decimales: el orden de la suma mueve los últimos
}

foreach categ in categ categ_iva categ_ieps {
	capture use "${SIMROOT}/master/`anioenigh'/consumption_`categ'_pc.dta" in 1, clear
	local pc_vigente = (_rc == 0) & `pre_cant'
	local regla_esta "`regla_cant'"
	* Solo este archivo depende de la clasificación del IVA (§2.0) y, desde el 1-ene-2027, de los factores: si cambia cuentas nacionales, se rehace *
	if "`categ'" == "categ_iva" local regla_esta "`regla_iva'; factor por rubro:`marca_fiva'"
	if `pc_vigente' local pc_vigente = (`"`: char _dta[regla_cantidad]'"' == "`regla_esta'")
	if !`pc_vigente' {

		** 3.1 Consumo de los individuos **
		use "${SIMROOT}/raw/temp/`anioenigh'/preconsumption.dta", clear
		drop if gasto_anual == 0 | numren == ""
		if "`categ'" == "categ_iva" {		// a cuentas nacionales, por rubro y sin servicios financieros (§3.0)
			drop if financiero
			recast double gasto_anual cantidad
			replace gasto_anual = gasto_anual*FIVA[categ, 1]
			replace cantidad = cantidad*FIVA[categ, 1]
		}
		collapse (sum) gas_ind=gasto_anual cant_ind=cantidad (mean) prop=proporcion, by(folioviv foliohog numren `categ')

		decode `categ', gen(categs)
		replace categs = strtoname(categs)
		drop `categ'

		levelsof categs, local(categs) clean

		* Toda categoría observada en la muestra debe existir para todo individuo:
		* 0 si no la consumió, y prop = media global si no tiene observación. Antes
		* se lograba con reshape wide -> long -> wide (el long creaba las celdas
		* faltantes); aquí se crea la misma rejilla en un solo reshape. La media de
		* prop es idéntica: el reshape long solo agregaba filas con prop missing.
		tabstat prop, stat(mean) f(%20.3fc) save
		tempname propmean
		scalar `propmean' = r(StatTotal)[1,1]	// escalar, no local: conserva la precisión double
		reshape wide gas_ind cant_ind prop, i(folioviv foliohog numren) j(categs) string
		foreach v of varlist gas_ind* cant_ind* {
			replace `v' = 0 if `v' == .
		}
		foreach v of varlist prop* {
			replace `v' = scalar(`propmean') if `v' == .
		}

		tempfile gastoindividuos
		save `gastoindividuos'


		** 3.2 Consumo de los hogares **
		use "${SIMROOT}/raw/temp/`anioenigh'/preconsumption.dta", clear
		drop if gasto_anual == 0 | numren != ""
		if "`categ'" == "categ_iva" {		// igual que en 3.1
			drop if financiero
			recast double gasto_anual cantidad
			replace gasto_anual = gasto_anual*FIVA[categ, 1]
			replace cantidad = cantidad*FIVA[categ, 1]
		}
		collapse (sum) gas_hog=gasto_anual cant_hog=cantidad (mean) prop=proporcion, by(folioviv foliohog `categ')

		decode `categ', gen(categs)
		replace categs = strtoname(categs)
		drop `categ'

		levelsof categs, local(categs) clean

		* Misma rejilla completa hogar x categoría que en 3.1 (ver nota ahí)
		tabstat prop, stat(mean) f(%20.3fc) save
		tempname propmean
		scalar `propmean' = r(StatTotal)[1,1]	// escalar, no local: conserva la precisión double
		reshape wide gas_hog cant_hog prop, i(folioviv foliohog) j(categs) string
		foreach v of varlist gas_hog* cant_hog* {
			replace `v' = 0 if `v' == .
		}
		foreach v of varlist prop* {
			replace `v' = scalar(`propmean') if `v' == .
		}


		** 3.3 Consumo de los hogares + individuos **
		merge 1:m (folioviv foliohog) using "${SIMROOT}/raw/ENIGH/`anioenigh'/poblacion.dta", ///
			nogen keepus(numren edad sexo) keep(master match)
		merge m:1 (folioviv foliohog) using "${SIMROOT}/raw/ENIGH/`anioenigh'/concentrado.dta", ///
			nogen keepus(`pondera') keep(master match)
		capture rename factor_hog factor
		egen tot_integ = count(factor), by(folioviv foliohog)
		egen long hhid = group(folioviv foliohog)	// id numérico del hogar para perfilpc (se borra antes de guardar)

		foreach k of varlist *hog* {
			if "`k'" == "foliohog" | "`k'" == "factor_hog" continue
			replace `k' = `k'/tot_integ
		}

		merge 1:1 (folioviv foliohog numren) using `gastoindividuos', nogen keepus(*_ind* prop*) keep(master match)
		capture merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/master/`anioenigh'/households.dta", ///
			nogen keepus(decil) keep(master match)
		if _rc != 0 {
			local nohouseholds = "nohouseholds"
		}

		** 3.4 Gasto per cápita **
		noisily _log linea "Categorías del consumo: `categs'"
		local convlog				// bitácora de convergencia de perfilpc: variable, iteraciones, convergió, criterio
		foreach k of local categs {
			foreach vars in cant_ gas_ {
				* Categorías *
				if "`vars'" == "gas_" {
					local title = "Gasto"
				}
				if "`vars'" == "cant_" {
					local title = "Cantidad"
				}

				* Categorías: Consumo *
				if "`k'" == "Alim" {
					local label = "Alimentos"
				}
				if "`k'" == "BebN" {
					local label = "Bebidas no alcohólicas"
				}
				if "`k'" == "BebA" {
					local label = "Bebidas alcohólicas"
				}
				if "`k'" == "Taba" {
					local label = "Tabaco"
				}
				if "`k'" == "Vest" {
					local label = "Prendas de vestir"
				}
				if "`k'" == "Calz" {
					local label = "Calzado"
				}
				if "`k'" == "Alqu" {
					local label = "Alquileres efectivos"
				}
				if "`k'" == "Agua" {
					local label = "Agua"
				}
				if "`k'" == "Elec" {
					local label = "Electricidad"
				}
				if "`k'" == "HogaT" {
					local label = "Artículos para el hogar"
				}
				if "`k'" == "SaluT" {
					local label = "Salud"
				}
				if "`k'" == "Vehi" {
					local label = "Adquisición de vehículos"
				}
				if "`k'" == "FTra" {
					local label = "Transporte personal"
				}
				if "`k'" == "STra" {
					local label = "Servicios de transporte"
				}
				if "`k'" == "ComuT" {
					local label = "Comunicaciones"
				}
				if "`k'" == "RecrT" {
					local label = "Recreación y cultura"
				}
				if "`k'" == "EducT" {
					local label = "Educación"
				}
				if "`k'" == "RestT" {
					local label = "Restaurantes y hoteles"
				}
				if "`k'" == "DiveT" {
					local label = "Otros diversos"
				}

				* Categorías: IVA *
				if "`k'" == "Alimentos" {
					local label = "Otros alimentos"
				}
				if "`k'" == "FueraHog" {
					local label = "Fuera del hogar"
				}
				if "`k'" == "CanastaBas" {
					local label = "Canasta básica"
				}
				if "`k'" == "Mascotas" {
					local label = "Mascotas"
				}
				if "`k'" == "Medicinas" {
					local label = "Medicinas"
				}
				if "`k'" == "TransporteLoc" {
					local label = "Transporte local"
				}
				if "`k'" == "TransporteFor" {
					local label = "Transporte foráneo"
				}
				if "`k'" == "Educación" {
					local label = "Educación"
				}
				if "`k'" == "Alquiler" {
					local label = "Alquiler y vivienda"
				}
				if "`k'" == "Mujer" {
					local label = "Productos femeninos"
				}
				if "`k'" == "Otros" {
					local label = "Otros gastos"
				}

				* Categorías: IEPS *
				if "`k'" == "Cervezas" {
					local label = "Cervezas"
				}
				if "`k'" == "Alcohol_14" {
					local label = "Alcohol hasta 14 grados"
				}
				if "`k'" == "Alcohol_20" {
					local label = "Alcohol 20"
				}
				if "`k'" == "Alcohol_20_" {
					local label = "Alcohol 20+"
				}
				if "`k'" == "Tabaco" {
					local label = "Tabaco"
				}
				if "`k'" == "Juegos" {
					local label = "Juegos y sorteos"
				}
				if "`k'" == "Telecom" {
					local label = "Telecomunicaciones"
				}
				if "`k'" == "BebidasEner" {
					local label = "Bebidas energéticas"
				}
				if "`k'" == "BebidasSabor" {
					local label = "Bebidas saborizadas"
				}
				if "`k'" == "TelecomPaq" {
					local label = "Paquetes con internet"
				}
				if "`k'" == "AltoCal3112" {
					local label = "Alto contenido calórico: cereales"
				}
				if "`k'" == "AltoCal3118CB" {
					local label = "Alto contenido calórico: galletas"
				}
				if "`k'" == "AltoCal3113" {
					local label = "Alto contenido calórico: dulces"
				}
				if "`k'" == "AltoCal3115" {
					local label = "Alto contenido calórico: helados"
				}
				if "`k'" == "AltoCal3118" {
					local label = "Alto contenido calórico: panadería"
				}
				if "`k'" == "AltoCal3119" {
					local label = "Alto contenido calórico: otros"
				}
				if "`k'" == "Combustibles" {
					local label = "Combustibles"
				}
				if "`k'" == "Gasolinas" {
					local label = "Gasolinas"
				}
				if "`k'" == "Sin_IEPS" {
					local label = "Sin IEPS"
				}


				* Gasto por hogar *
				capture replace `vars'hog`k' = 0 if `vars'hog`k' == .
				if _rc != 0 {
					g `vars'hog`k' = 0
				}
				quietly tabstat `vars'hog`k' [fw=factor], stat(sum) f(%20.0fc) save
				noisily _log linea "`vars'hog`k': Σ `=strtrim(string(r(StatTotal)[1,1]/1e9, "%14.3fc"))' bn"

				* Outliers *
				capture tabstat `vars'hog`k' if `vars'hog`k' != 0, stat(p99 p95) save
				if _rc != 0 {
					g hogar_outlier = 0
				}
				else {
					g hogar_outlier = `vars'hog`k' >= r(StatTotal)[1,1] & r(StatTotal)[1,1] != r(StatTotal)[2,1]
				}

				* Gasto por individuo *
				capture replace `vars'ind`k' = 0 if `vars'ind`k' == .
				if _rc != 0 {
					g `vars'ind`k' = 0
				}
				quietly tabstat `vars'ind`k' [fw=factor], stat(sum) f(%20.0fc) save
				noisily _log linea "`vars'ind`k': Σ `=strtrim(string(r(StatTotal)[1,1]/1e9, "%14.3fc"))' bn"

				* Outliers *
				capture tabstat `vars'ind`k' if `vars'ind`k' != 0, stat(p99 p95) save
				if _rc != 0 {
					g ind_outlier = 0
				}
				else {
					g ind_outlier = `vars'ind`k' >= r(StatTotal)[1,1] & r(StatTotal)[1,1] != r(StatTotal)[2,1]
				}

				g `vars'pc_`k' = `vars'hog`k' //+ `vars'ind`k'
				local label = "`title' en `label'"
				label var `vars'pc_`k' "`label'"

				* Perfil original *
				g o`vars'pc_`k' = `vars'pc_`k'
				label var o`vars'pc_`k' "`label' (original)"
				* Sin gráficas si la variable es toda cero: los servicios, la ropa y la vivienda no traen cantidad en la ENIGH (§2.16) *
				quietly count if o`vars'pc_`k' != 0 & o`vars'pc_`k' < .
				local con_datos = r(N) > 0
				if "`nohouseholds'" == "" & "$nographs" != "nographs" & `con_datos' {
					//noisily Perfiles ``vars'pc_`k'' [fw=factor] ///
					//	if ``vars'pc_`k'' != 0 & hogar_outlier == . & ind_outlier == ., ///
					//	aniope(`anioenigh')
					noisily Simulador o`vars'pc_`k' [fw=factor] ///
						if o`vars'pc_`k' != 0 & hogar_outlier == 0 & ind_outlier == 0, ///
						aniope(`anioenigh') ///
						title("`label'") reboot boot($bootstrap)
				}

				* Iteraciones: reparto intra-hogar por perfil edad-sexo (punto fijo en Mata,
				* perfilpc.ado). Hasta v8.4.x: 25 iteraciones fijas con redondeo a centavos
				* (220 tabstat + 440 replace por iteración, ~7 min por variable); ese modo
				* sigue disponible con `legacy iter(25)`. Ahora: redondeo a 6 cifras
				* significativas e iteración hasta que la fracción del gasto que cambia de
				* celda edad-sexo baja de 1e-6 (cada variable itera lo que necesita; 100-600).
				* equiv() conserva la variable equivalencias`k' que dejaba el bloque anterior.
				* Nota metodológica en el encabezado de perfilpc.ado. Las gráficas (pirámide
				* per cápita, pirámide del gasto total, convergencia) quedan en memoria y en
				* users/$id/graphs/ para seguir el reparto iteración a iteración.
				local pgraf
				if "$nographs" != "nographs" & `con_datos' local pgraf grafica(`vars'`k'_`anioenigh') title("`label'")	// gráficas `vars'`k'_`anioenigh'_{pc,tot,conv}
				noisily perfilpc `vars'pc_`k', hogar(`vars'hog`k') integrantes(tot_integ) factor(factor) ///
					hhid(hhid) equiv(equivalencias`k') `pgraf'
				local convlog `"`convlog' "`vars'`k'" `=r(iter)' `=r(converged)' `=r(relL1)'"'
				replace `vars'pc_`k' = `vars'pc_`k' + `vars'ind`k'
				*noisily tabstat `vars'pc_`k' `vars'hog`k' `vars'ind`k' [fw=factor], stat(sum) f(%20.0fc)

				quietly count if `vars'pc_`k' != 0 & `vars'pc_`k' < .
				local con_datos = r(N) > 0
				if "`nohouseholds'" == "" & "$nographs" != "nographs" & `con_datos' {
					//noisily Perfiles `vars'pc_`k' [fw=factor] ///
					//	if `vars'pc_`k' != 0 & hogar_outlier == . & ind_outlier == ., ///
					//	aniope(`anioenigh') ///
					//	title(`title' en `k')
					noisily Simulador `vars'pc_`k' [fw=factor] ///
						if `vars'pc_`k' != 0 & hogar_outlier == 0 & ind_outlier == 0, ///
						aniope(`anioenigh') ///
						title("`label'") reboot boot($bootstrap)
				}
				capture g preci`k' = gas_pc_`k'/cant_pc_`k'
				capture drop *outlier
			}
			quietly tabstat preci`k' gas_pc_`k' cant_pc_`k' [fw=factor], stat(mean) f(%10.2fc) save
			noisily _log linea "`k': precio medio `=strtrim(string(r(StatTotal)[1,1], "%10.2fc"))', gasto per cápita `=strtrim(string(r(StatTotal)[1,2], "%10.2fc"))', cantidad per cápita `=strtrim(string(r(StatTotal)[1,3], "%10.2fc"))'"
		}

		** 3.4.1 Resumen de convergencia del reparto intra-hogar (una gráfica por grupo) **
		* Cuántas iteraciones necesitó cada variable para que la fracción del gasto que
		* cambia de celda edad-sexo bajara de la tolerancia; en rojo las que llegaron a
		* maxiter sin converger. Queda en memoria (conv_`categ'_`anioenigh') y en users/$id/graphs/.
		if "$nographs" != "nographs" {
			preserve
			clear
			local nconv : word count `convlog'
			qui set obs `=`nconv'/4'
			qui gen str32 variable = ""
			qui gen int iteraciones = .
			qui gen byte convergio = .
			qui gen double criterio = .
			forvalues r = 1/`=`nconv'/4' {
				qui replace variable    = `"`: word `=4*`r'-3' of `convlog''"' in `r'
				qui replace iteraciones = `: word `=4*`r'-2' of `convlog'' in `r'
				qui replace convergio   = `: word `=4*`r'-1' of `convlog'' in `r'
				qui replace criterio    = `: word `=4*`r'' of `convlog'' in `r'
			}
			qui gen int it_ok = iteraciones if convergio
			qui gen int it_no = iteraciones if !convergio
			qui count if !convergio
			local nno = r(N)
			if `nno' == 0 local notaconv "Todas las variables convergieron."
			else local notaconv "`nno' variable(s) sin converger: revisar su gr{c a'}fica _conv."
			graph hbar (asis) it_ok it_no, over(variable, sort(iteraciones) descending label(labsize(vsmall))) ///
				stack bar(1, color("255 153 0")) bar(2, color(cranberry)) ///
				ytitle("Iteraciones hasta converger") ///
				title("Convergencia del reparto intra-hogar: `categ', ENIGH `anioenigh'") ///
				subtitle("Criterio: fracci{c o'}n del gasto que cambia de celda edad-sexo {&le} 1e-6; perfil redondeado a 6 cifras significativas", size(small)) ///
				legend(order(1 "Convergi{c o'}" 2 "No convergi{c o'} (maxiter)") rows(1)) ///
				note("`notaconv'", size(vsmall)) ///
				name(conv_`categ'_`anioenigh', replace)
			qui graph export "${SIMROOT}/users/$id/graphs/conv_`categ'_`anioenigh'.png", replace name(conv_`categ'_`anioenigh')
			restore
		}

		** 3.5 Coeficientes de consumo por edades **
		g alfa = 1 if edad != .
		replace alfa = alfa - .6*(20-edad)/16 if edad >= 5 & edad <= 20
		replace alfa = .4 if edad <= 4

		** Guardar pre-base individuos **
		capture drop __*
		drop hhid
		compress
		char _dta[regla_cantidad] "`regla_esta'"
		sort folioviv foliohog numren
		capture mkdir "${SIMROOT}/master/`anioenigh'"
		save "${SIMROOT}/master/`anioenigh'/consumption_`categ'_pc.dta", replace
	}
}





*****************************/
***                        ***
***  4. Aggregated values  ***
***                        ***
******************************
use "${SIMROOT}/master/`anioenigh'/consumption_categ_pc.dta", replace
merge m:1 (folioviv foliohog) using "${SIMROOT}/raw/ENIGH/`anioenigh'/concentrado.dta", nogen keepus(`pondera')
capture rename factor_hog factor
order folioviv foliohog numren
drop *_hog* *_ind*

egen gastpc = rsum(gas_pc*)
label var gastpc "Gasto total per cápita"

Gini gastpc, hogar(folioviv foliohog) factor(factor)
local gini_gastpc = r(gini_gastpc)
escalar pctpib ginigastopc = `gini_gastpc'

scalar MTot = 0
*local scnname = "Alim BebN BebA Taba Vest Calz Alqu Agua Elec HogaT SaluT Vehi FTra STra ComuT RecrT EducT RestT DiveT"
local scnname = "Agua Alim Alqu BebA BebN Calz ComuT DiveT EducT Elec FTra HogaT RecrT RestT STra SaluT Taba Vehi Vest"
tokenize `scnname'
local scnvalue = 1
foreach k of varlist prop* {
	local varname = substr("`k'",5,11)
	rename `k' prop`varname'
	local ``scnvalue'' = scalar(``scnvalue'')

	di in g "`varname' : ``scnvalue''"

	tabstat gas_pc_`varname' [aw=factor], stat(sum) f(%20.0fc) save
	scalar M``scnvalue'' = r(StatTotal)[1,1]
	escalar pctpib E``scnvalue''PIB = M``scnvalue''/`PIB'*100
	escalar pctpib S``scnvalue''PIB = ```scnvalue'''/`PIB'*100
	scalar E``scnvalue''PC = M``scnvalue''/`pobtotNacional'

	Gini gas_pc_`varname', hogar(folioviv foliohog) factor(factor)
	local gini``scnvalue'' = r(gini_gas_pc_`varname')
	escalar pctpib gini``scnvalue'' = `gini``scnvalue'''

	scalar MTot = MTot + M``scnvalue''
	local ++scnvalue
}
escalar pctpib ETotPIB = MTot/`PIB'*100
scalar ETotPC = MTot/`pobtotNacional'


* Cuadro de anclas al estandar §D (8.16b; _tabla_anclas.ado v2; catalogo 05_scripts/scn-cuentas.csv). Cada rubro se ancla a una serie del BIE
* (hogares + ISFLSH en territorio); Alqu = 724611 + 724612 (SCN.ado). Con consumo_ancla = p3_s14 el total se reancla a P.3 S.14 con un factor unico. *
local serie_Alim 724602
local serie_BebN 724603
local serie_BebA 724605
local serie_Taba 724606
local serie_Vest 724608
local serie_Calz 724609
local serie_Alqu 724611+724612
local serie_Agua 724613
local serie_Elec 724614
local serie_HogaT 724615
local serie_SaluT 724622
local serie_Vehi 724627
local serie_FTra 724628
local serie_STra 724629
local serie_ComuT 724630
local serie_RecrT 724634
local serie_EducT 724641
local serie_RestT 724647
local serie_DiveT 724650

** 4.1. Factores de escala **
* 8.16b (consumo_ancla = p3_s14; CUAD-1 §4 y §7): los 19 TT<k> conservan los relativos del BIE y UN factor TTp3 = (P.3 S.14 − compras netas) / ConHog
* reancla el total al sector hogares: Σ gas_pc_* + compras netas (ComprasN, BIE 724777, repartidas ∝ gasto en Households §12) = P.3 S.14 al peso.
* ConHog − P.3 S.14 − P.3 S.15 + compras netas = vintage BIE−CSI del consumo de residentes (fila de sector, CUAD-2). TTp3 se calcula en §3.0. *
scalar MMTot = 0
foreach k in Alim BebN BebA Taba Vest Calz Alqu Agua Elec HogaT SaluT Vehi FTra STra ComuT RecrT EducT RestT DiveT {
	scalar TT`k' = (M`k'/``k'')^(-1)
	scalar Dif`k' = ((M`k'/``k'')-1)*100
	replace gas_pc_`k' = gas_pc_`k'*scalar(TT`k')*scalar(TTp3)
	escalar pct TT`k' = (M`k'/``k'')^(-1)

	tabstat gas_pc_`k' [aw=factor], stat(sum) f(%20.0fc) save
	scalar MM`k' = r(StatTotal)[1,1]
	escalar pctpib EE`k'PIB = MM`k'/`PIB'*100
	scalar EE`k'PC = MM`k'/`pobtotNacional'

	scalar MMTot = MMTot + MM`k'
}
escalar pctpib EETotPIB = MMTot/`PIB'*100
scalar EETotPC = MMTot/`pobtotNacional'
escalar pct TTConHog = (MTot/`ConHog')^(-1)
escalar pct TTp3 = scalar(TTp3)
scalar ConsAncla = MMTot			// Σ gas_pc_* anclado (ConHog × TTp3): la base a la que §6 reescala el micro del IEPS, y contra la que §5.1 comprueba la del IVA
if "$consumo_ancla" == "p3_s14" {
	escalar mxn ExpCprivS14 = MMTot + `ComprasN'
	escalar mxn ExpVintageCons = `ConHog' + `ComprasN' - `ConHogS14' - `ConISFLSH'
}

** 4.2 Cuadro de anclas (estandar §D) y gates **
local nota_fuera ""
capture confirm scalar ExpTarjetas
* log legible: la expansión `: di scalar(Exp*)' ocurre antes de evaluar el if de la misma línea e imprimía «ExpTarjetas not found» (x4) en la ruta con cache; con llaves solo se expande si existen *
if _rc == 0 {
	local nota_fuera "Fuera de la base del consumo (8.16b): gasto con tarjeta TB01-TB16 `: di %14.3fc scalar(ExpTarjetas)/1e9' (flujo financiero, FLAG 33); regalos otorgados G2 `: di %14.3fc scalar(ExpRegalosG2)/1e9' (el consumo se cuenta en quien recibe, G5); predial R004 `: di %14.3fc scalar(ExpPredialD59)/1e9' y tenencia R012 `: di %14.3fc scalar(ExpTenenciaD59)/1e9' (D.59, en OTROSK de la LIF). Desde el 1-ene-2027: construcción y ampliación de vivienda `: di %14.3fc scalar(ExpConstruccion)/1e9'; ayudas, donativos, pérdidas y pagos financieros `: di %14.3fc scalar(ExpTransferencias)/1e9'; pagos con tarjeta TR01-TR15 `: di %14.3fc scalar(ExpTarjetasTR)/1e9'. MXN `anioenigh', miles de millones"
}
else local nota_fuera "Base del consumo con la cache consumption_*_pc.dta ya construida: gasto con tarjeta (FLAG 33), regalos G2 y predial/tenencia (D.59) fuera desde 8.16b, y construcción, transferencias, pagos financieros y tarjetas TR desde el 1-ene-2027; los montos se imprimen al reconstruir preconsumption.dta"
_tabla_anclas clear
foreach k in Alim BebN BebA Taba Vest Calz Alqu Agua Elec HogaT SaluT Vehi FTra STra ComuT RecrT EducT RestT DiveT {
	_tabla_anclas add, codigo(`serie_`k'') sector("S.14+S.15") fuente("BIE `serie_`k'' · asset") valor(``k'') variable(gas_pc_`k') motor(M`k') gini(gini`k')
}
_tabla_anclas add, codigo(724600) sector("S.14+S.15") fuente("BIE 724600 · asset") valor(`ConHog') variable(gastpc) motor(MTot) gini(ginigastopc) sep nota("Σ de los 19 rubros = ConHog al peso; TT<k> = celda / Σ motor; Σ motor = Σ (gas_hog + gas_ind) · factor tras perfilpc, sin deflactar (FLAG 20 cerrado en 8.16b). TTConHog = `: di %8.4f scalar(TTConHog)'")
if "$consumo_ancla" == "p3_s14" {
	_tabla_anclas add, codigo(724777) sector("S.14+S.15") fuente("BIE 724777 · asset") valor(`ComprasN') variable(gasto_anualComprasN) nota("compras netas de residentes fuera del pais menos de no residentes dentro; Households §12 las reparte ∝ gasto total")
	_tabla_anclas add, codigo(P.3) sector(S.15) fuente("CSI_118 · f.166 U/A") valor(-`ConISFLSH') variable("(fila de sector)") nota("consumo de las ISFLSH, dentro de ConHog BIE: fila de sector (CUAD-2), no consumo de personas")
	_tabla_anclas add, codigo(—) rotulo("Vintage BIE vs CSI del consumo de residentes") sector("S.14") fuente("BIE − CSI") valor(-scalar(ExpVintageCons)) variable("(fila de sector)") nota("ConHog + compras netas − P.3 S.14 − P.3 S.15: diferencia de vintage entre el BIE y los cuadros por sector, declarada")
	_tabla_anclas add, codigo(P.3) sector(S.14) fuente("CSI_115 · f.166 U/A") valor(`ConHogS14') variable("Σ gas_pc_* + compras netas") motor(scalar(ExpCprivS14)) sep nota("consumo_ancla = p3_s14: factor unico TTp3 = (P.3 S.14 − compras netas) / ConHog = `: di %8.6f scalar(TTp3)' sobre los 19 rubros; los relativos TT<k> se conservan")
	_tabla_anclas gate, texto("Σ Cpriv = Σ gas_pc_* anclado + compras netas = P.3 S.14") a(scalar(ExpCprivS14)) b(`ConHogS14')
}
_tabla_anclas gate, texto("Σ gas_pc_* anclado = ConHog × TTp3") a(MMTot) b(`ConHog'*scalar(TTp3))
noisily _tabla_anclas print, motor titulo("Anclas del consumo: BIE por finalidad, hogares + ISFLSH, y P.3 S.14, ENIGH `anioenigh'") sello("$scn_sello") unidad("MXN `anioenigh'") nota(`"`nota_fuera'"') ref("CUAD-1 §4.0")
if "$TA_GATES_OK" != "1" noisily _log aviso, tipo(GATE) texto("Expenditure: el consumo anclado no cierra a 1e-9 (ver el cuadro)") rojo


** 4.3. Guardar base **
if `c(version)' > 13.1 {
	saveold "${SIMROOT}/master/`anioenigh'/expenditures.dta", replace version(13)
}
else {
	save "${SIMROOT}/master/`anioenigh'/expenditures.dta", replace
}




*************/
***        ***
*** 5. IVA ***
***        ***
**************
if `anioenigh' >= 2014 {
	matrix IVAT = (16 \     ///  1  Tasa general 
		1  \     ///  2  Alimentos, input[1]: Tasa Cero, [2]: Exento, [3]: Gravado
		2  \     ///  3  Alquiler, idem
		1  \     ///  4  Canasta basica, idem
		2  \     ///  5  Educacion, idem
		3  \     ///  6  Consumo fuera del hogar, idem
		3  \     ///  7  Mascotas, idem
		1  \     ///  8  Medicinas, idem
		`=cond(`anioenigh' >= 2022, 1, 3)'  \     ///  9  Toallas sanitarias: tasa cero desde 2022 (LIVA, artículo 2-A, fracción I, inciso j); antes, gravadas
		3  \     /// 10  Otros, idem
		2  \     /// 11  Transporte local, idem
		3  \     /// 12  Transporte foraneo, idem
		7.77)   //  13  Evasion e informalidad IVA, input[0-100]
}
* Lo que dice la ley, por nombre de la categoría en la base y aparte de la matriz: 1 tasa cero, 2 exento, 3 gravado. IVACategorias.ado compara
* con esto lo que tomó cada categoría y detiene el módulo si difiere. El transporte terrestre urbano, suburbano y metropolitano está exento
* (LIVA, artículo 15, fracción V); el foráneo, gravado. Juegos con apuestas y sorteos: exentos (artículo 9, fracción V; 31-dic-2026). *
local iva_ley "Alimentos 1 Alquiler 2 CanastaBas 1 Educación 2 FueraHog 3 Juegos 2 Mascotas 3 Medicinas 1 Mujer `=cond(`anioenigh' >= 2022, 1, 3)' Otros 3 TransporteLoc 2 TransporteFor 3"

use "${SIMROOT}/master/`anioenigh'/consumption_categ_iva_pc.dta", clear
merge m:1 (folioviv foliohog) using "${SIMROOT}/raw/ENIGH/`anioenigh'/concentrado.dta", nogen keepus(`pondera') keep(master match)
capture rename factor_hog factor
order folioviv foliohog numren
drop *_hog* *_ind*

*merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/01_raw/CONEVAL/2022/Base final/pobreza_20.dta", nogen keepus(decil)
reshape long gas_pc_ cant_pc_ prop, i(folioviv foliohog numren) j(categs) string


** 5.1. La base ya viene en cuentas nacionales, con un factor por rubro (§3.0) **
* Qué hace: comprueba que el gasto de la base del IVA más los servicios financieros sume el consumo anclado de §4.1, y que el factor de cada rubro sea el
*   del consumo, salvo en Diversos. Si no, el módulo se detiene. Imprime los factores.
* Por qué: aquí se multiplicaba todo el gasto por un solo factor, el promedio. Ahora los dos caminos, el del consumo y el del IVA, llegan por separado y
*   tienen que dar lo mismo.
* Cuándo cambió y quién lo aprobó: 1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. Dónde se usa: §5.2 y categ_iva.dta. *
quietly summarize gas_pc_ [aw=factor], meanonly
local base_iva = r(sum)
local fin_ancla = `ServF'*scalar(TTp3)
noisily _log gate, texto("Σ gasto del IVA + servicios financieros = consumo anclado") a(`=`base_iva' + `fin_ancla'') b(`=scalar(ConsAncla)')
local fiva_difiere = 0
noisily _log cuadro clear
noisily _log cuadro col, titulo("Rubro") flex
noisily _log cuadro col, titulo("Encuesta") fmt(%10.3fc)
noisily _log cuadro col, titulo("Cuentas nacionales") fmt(%10.3fc)
noisily _log cuadro col, titulo("Factor consumo") fmt(%8.4f)
noisily _log cuadro col, titulo("Factor IVA") fmt(%8.4f)
local nombres `""Alimentos" "Bebidas no alcohólicas" "Bebidas alcohólicas" "Tabaco" "Prendas de vestir" "Calzado" "Alquileres y vivienda" "Agua" "Electricidad" "Artículos para el hogar" "Salud" "Adquisición de vehículos" "Transporte personal" "Servicios de transporte" "Comunicaciones" "Recreación y cultura" "Educación" "Restaurantes y hoteles" "Otros diversos""'		// en el orden de rubros (§2.0a)
foreach k of local rubros {
	local i : list posof "`k'" in rubros
	local nombre : word `i' of `nombres'
	local f_cons = scalar(TT`k')*scalar(TTp3)
	if "`k'" != "DiveT" & reldif(`f_cons', FIVA[`i', 1]) > 1e-9 local ++fiva_difiere
	noisily _log cuadro fila "`nombre'" "`gasto_`k''/1e9" "scalar(MM`k')/1e9" "`f_cons'" "FIVA[`i', 1]"
}
noisily _log cuadro fila "(=) Consumo" "scalar(MTot)/1e9" "scalar(ConsAncla)/1e9" "scalar(ConsAncla)/scalar(MTot)" "—", sep negrita
noisily _log cuadro nota "Otros diversos: el factor del IVA sale sin los servicios financieros, `=strtrim(string(`fin_ancla'/1e9, "%12.3fc"))' en cuentas nacionales y `=strtrim(string(`gasto_fin'/1e9, "%12.3fc"))' en la encuesta. Se supone que no pagan IVA."
noisily _log cuadro print, titulo("Factor a cuentas nacionales por rubro: consumo e IVA") unidad("miles de millones de pesos de `anioenigh'; factor = cuentas nacionales / encuesta") ref("Expenditure.do §3.0")
if `fiva_difiere' > 0 | reldif(`base_iva' + `fin_ancla', scalar(ConsAncla)) > 1e-9 {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §5.1: la base del IVA no cierra con el consumo, o `fiva_difiere' rubros llevan otro factor; el módulo se detiene") ref("Expenditure.do §3.0") rojo
	exit 459
}
* precio es informativo: queda vacío en las categorías sin cantidad en la ENIGH. IVACategorias.ado calcula el IVA con gas_pc_ (30-dic-2026) *
g precio = gas_pc_/cant_pc_
tabstat precio gas_pc_ cant_pc_ [aw=factor], f(%20.0fc) by(categs)


** 5.2. Cálculo del IVA **
** Cada categoría busca su renglón de IVAT por nombre, con la misma rutina que IVA_Mod.do (IVACategorias.ado; orden de Ricardo Cantú,
** 28-dic-2026). Antes se recorrían en orden alfabético, con el transporte foráneo antes que el local, y la matriz los trae al revés.
noisily IVACategorias, generate(IVA) ley("`iva_ley'") unidad("miles de millones de pesos de `anioenigh'") ref("LIVA, artículos 2-A y 15")
local iva_gravadas "`r(gravadas)'"			// categorías que pagan IVA; las lee §6.0 (31-dic-2026)
tabstat IVA [aw=factor], stat(sum) f(%20.0fc) save
di in g "IVA Observado: " in y %20.0fc `IVA'

escalar pct IVAHHSPIB = r(StatTotal)[1,1]/`PIB'*100
escalar pct IVASCNPIB = `IVA'/`PIB'*100
escalar pct DifIVA = (scalar(IVAHHSPIB) - scalar(IVASCNPIB))/scalar(IVAHHSPIB)*100

Gini IVA, hogar(folioviv foliohog) factor(factor)
local gini_IVA = r(gini_IVA)
escalar pctpib giniIVA = `gini_IVA'


** 5.3. Display de resultados **
noisily _log cuadro clear
noisily _log cuadro col, titulo("Impuesto") flex
noisily _log cuadro col, titulo("Gini") fmt(%6.3f)
noisily _log cuadro col, titulo("ENIGH") fmt(%7.3f)
noisily _log cuadro col, titulo("Macro") fmt(%7.3f)
noisily _log cuadro col, titulo("Informalidad %") fmt(%7.1f)
noisily _log cuadro fila "IVA micro, Σ por categoría" "giniIVA" "scalar(IVAHHSPIB)" "scalar(IVASCNPIB)" "scalar(DifIVA)"
* Piso y techo por los servicios financieros (§3.0). El techo supone que todos pagan la tasa general; no entra en ninguna otra cuenta.
*   1-ene-2027; decisión de Ricardo Cantú, 1-ene-2027. *
local iva_ley_mxn = scalar(IVAHHSPIB)/100*`PIB'
local iva_fin = `fin_ancla'*IVAT[1,1]/100/(1 + IVAT[1,1]/100)
noisily _log cuadro nota "Piso: se supone que los servicios financieros no pagan IVA. Con ellos a la tasa general, el IVA de ley subiría `=strtrim(string(`iva_fin'/1e9, "%12.3fc"))' miles de millones de pesos, `=strtrim(string(`iva_fin'/`PIB'*100, "%7.3f"))' % del PIB, y la informalidad sería `=strtrim(string((1 - `IVA'/(`iva_ley_mxn' + `iva_fin'))*100, "%7.1f"))' %: ese es el techo."
noisily _log cuadro print, titulo("C. IVA: base micro ENIGH vs recaudación LIF; informalidad = (ENIGH − macro) / ENIGH") unidad("% del PIB `anioenigh'") ref("runbook §9.6")

save "${SIMROOT}/master/`anioenigh'/categ_iva.dta", replace
collapse (sum) IVA, by(folioviv foliohog numren)
* Evasión e informalidad del IVA: la fila «Informalidad %» de §5.3, por ciento del IVA que da la ley que no se recauda. La lee SIM.do §4.5
* (IVAT[13,1]) y de ahí el formulario del sitio; antes se copiaba a mano. 30-dic-2026; encargo aprobado por Ricardo Cantú. *
char _dta[InformalidadIVA] "`=string(scalar(DifIVA), "%21.16g")'"
save "${SIMROOT}/master/`anioenigh'/consumption_categ_iva.dta", replace





*******************/
***              ***
***    6. IEPS   ***
*** (incompleto) ***
*******************
if `anioenigh' >= 2014 {
	* Cuota de Combustibles, pesos por litro.
	*   Qué hace: desde la ENIGH 2024 es la del gas LP: 60 % propano, a 9.3315 centavos, y 40 % butano, a 12.0759. En las anteriores, la del diésel.
	*   Por qué: en la ENIGH 2024 la categoría solo trae gas LP. En una mezcla, la cuota va según la cantidad de cada combustible (LIEPS, artículo 2,
	*     fracción I, inciso H). Cuotas: acuerdo de actualización para 2024, artículo quinto (DOF 22-dic-2023). Mezcla: los límites de la
	*     NOM-016-CRE-2016, tabla 13: propano, mínimo 60 % en volumen; butanos, máximo 40 %. La mezcla media vendida, POR CONFIRMAR: con más
	*     propano la cuota baja, hasta 10.5 % menos.
	*   Cuándo cambió y quién lo aprobó: 30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026. Antes, la del diésel en todas las encuestas.
	*   Dónde se usa: §6.2, por los litros de §2.16. *
	local glp_propano = 0.60
	local cuota_comb = cond(`anioenigh' >= 2024, `glp_propano'*0.093315 + (1 - `glp_propano')*0.120759, 0.198607)
	matrix IEPST = (26.5	,		0 			\ /// Cervezas y licores
		26.5	,		0 			\ /// Alcohol hasta 14: vino, sidra, pulque y preparadas; categoría aparte de la cerveza solo desde la ENIGH 2024
		30.0	,		0 			\ /// Alcohol 14+ a 20
		53.0	,		0 			\ /// Alcohol 20+
		8.0		,		0 			\ /// Alto contenido calórico, rama 3112: cereales para el desayuno
		8.0		,		0 			\ /// Alto contenido calórico, rama 3113
		8.0		,		0 			\ /// Alto contenido calórico, rama 3115
		8.0		,		0 			\ /// Alto contenido calórico, rama 3118
		8.0		,		0 			\ /// Alto contenido calórico, rama 3118: galletas dulces, canasta básica en el IVA
		8.0		,		0 			\ /// Alto contenido calórico, rama 3119
		25.0	,		0 			\ /// Bebidas energéticas
		0		,		1.5737		\ /// Bebidas saborizadas
		0		,		`cuota_comb'	\ /// Combustibles: gas LP desde la ENIGH 2024; diésel en las anteriores (DOF 22-dic-2023)
		0		,		`cuota_gasolinas'	\ /// Gasolinas y diésel: solo la cuota a combustibles fósiles (§2.0); el diésel, en litros de gasolina (§2.16)
		30.0	,		0 			\ /// Juegos y sorteos
		160.0	,		0.6166		\ /// Tabaco y cigarros
		3.0		,		0 			\ /// Telecomunicaciones
		3.0		,		0 			) //  Paquetes con internet: la misma tasa, sobre la parte gravada
	* Cada renglón lleva el nombre de su categoría en la base (strtoname de la etiqueta de categ_ieps, §2.13): §6.2 busca por nombre *
	matrix rownames IEPST = Cervezas Alcohol_14 Alcohol_20 Alcohol_20_ AltoCal3112 AltoCal3113 AltoCal3115 AltoCal3118 AltoCal3118CB AltoCal3119 ///
		BebidasEner BebidasSabor Combustibles Gasolinas Juegos Tabaco Telecom TelecomPaq
	matrix colnames IEPST = tasa cuota
}

** 6.0. Del precio que paga el hogar al precio del productor **
** Qué hace: calcula, por rama, qué parte del precio sin IVA le toca a quien fabrica:
**   factor = (comprador − IVA − comercio − transporte) / (comprador − IVA), en el consumo privado (renglón CP).
**   El archivo junta IVA e IEPS en una columna; en lo gravado el IVA es comprador × 16/116. Cada categoría toma el factor de su rama.
**   IVA, una sola fuente para todas las categorías: se quita solo si el módulo lo cobra. Se busca la categoría del IVA de sus productos
**   (§2.17b) entre las que §5.2 gravó, con la tasa general de IVAT. A tasa cero o exento, comprador ya es el precio sin IVA. IEPSB guarda la
**   tasa usada, y §6.2 la quita una vez del gasto; en el factor se quita aparte, del precio de los cuadros del INEGI. §6.2b la compara con la ley.
**   Una categoría que la encuesta no trae queda vacía en IEPSB; si §6.2 la necesitara, el módulo se detiene.
**   Telecomunicaciones y juegos no tienen margen en los cuadros: factor 1. Refrescos, gas LP, gasolinas y diésel solo pagan cuota: el factor no les aplica.
**   Tabaco lleva fórmula propia (§6.2).
** Supuestos, cada uno declarado una vez:
**   margen_tienda = 0.28 de la base, el margen de quien vende cigarros al menudeo. Es el que supone el INSP, Reporte final, abril de 2022,
**     sección 2.1; el INSP no cita de dónde sale.
**   exento_internet = 0.30 del paquete, el tope de la ley (LIEPS, artículo 8).
** Fuente: 05_scripts/cou-margenes-2018.csv (INEGI, Cuadros de Oferta y Utilización 2018). Los márgenes de 2018 se usan en todas las encuestas.
** Cuándo cambió y quién lo aprobó: 30-dic-2026; decisión de Ricardo Cantú. Antes, prop. El IVA de los alimentos, 31-dic-2026; decisión de
**   Ricardo Cantú del 30-dic-2026; antes se quitaba 16 % a todos. El de las demás categorías, 31-dic-2026; decisión de Ricardo Cantú del
**   31-dic-2026: llevaban 16 % escrito aparte de §2.12. Solo cambian los juegos, que están exentos y ya no lo quitan.
** Dónde se usa: §6.2 y el cuadro D0.
local tasa_iva = IVAT[1,1]/100
local margen_tienda = 0.28
local exento_internet = 0.30
local rama_Cervezas 3121
local rama_Alcohol_14 3121
local rama_Alcohol_20 3121
local rama_Alcohol_20_ 3121
local rama_BebidasEner 3121
local rama_AltoCal3112 3112
local rama_AltoCal3113 3113
local rama_AltoCal3115 3115
local rama_AltoCal3118 3118
local rama_AltoCal3118CB 3118
local rama_AltoCal3119 3119

local cou "${SIMROOT}/05_scripts/cou-margenes-2018.csv"
capture confirm file "`cou'"
if _rc != 0 {
	capture findfile cou-margenes-2018.csv
	if _rc != 0 {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.0: falta 05_scripts/cou-margenes-2018.csv; sin él no hay base del IEPS") ref("LIEPS, artículo 11") rojo
		exit 601
	}
	local cou "`r(fn)'"
}
import delimited using "`cou'", delimiters(";") varnames(nonames) stringcols(_all) encoding("UTF-8") clear
quietly count if v1 == "rama" & v3 == "uso" & v4 == "comprador" & v5 == "comercio" & v6 == "transporte"
if r(N) != 1 {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.0: cou-margenes-2018.csv no trae las columnas esperadas; el módulo se detiene") ref("LIEPS, artículo 11") rojo
	exit 459
}
keep if v3 == "CP"
quietly destring v4 v5 v6, replace
* IEPSB, por nombre de la categoría: factor al productor, parte gravada e IVA que trae el precio *
matrix IEPSB = J(rowsof(IEPST), 3, 1)
local ieps_nombres : rownames IEPST
matrix rownames IEPSB = `ieps_nombres'
matrix colnames IEPSB = factor gravado iva
foreach k of local ieps_nombres {
	local iva_k = .
	if "`ivade_`k''" != "" local iva_k = cond(`: list ivade_`k' in iva_gravadas', `tasa_iva', 0)
	matrix IEPSB[rownumb(IEPSB, "`k'"), 3] = `iva_k'
	if `iva_k' >= . continue			// la encuesta no trae esta categoría
	local r "`rama_`k''"
	if "`r'" == "" continue
	quietly count if v1 == "`r'" & v4 < . & v5 < . & v6 < .
	local ren = r(N)
	quietly summarize v4 if v1 == "`r'", meanonly
	local sin_iva = r(sum)/(1 + `iva_k')
	quietly summarize v5 if v1 == "`r'", meanonly
	local margenes = r(sum)
	quietly summarize v6 if v1 == "`r'", meanonly
	local factor_k = (`sin_iva' - `margenes' - r(sum))/`sin_iva'
	if `ren' != 1 | !(`factor_k' > 0 & `factor_k' <= 1) {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.0: la rama `r', de `k', no da un factor entre 0 y 1; el módulo se detiene") ref("cou-margenes-2018.csv") rojo
		exit 459
	}
	matrix IEPSB[rownumb(IEPSB, "`k'"), 1] = `factor_k'
}
matrix IEPSB[rownumb(IEPSB, "TelecomPaq"), 2] = 1 - `exento_internet'

use "${SIMROOT}/master/`anioenigh'/consumption_categ_ieps_pc.dta", clear
capture rename factor_hog factor
confirm variable factor, exact
drop gas_hog* cant_hog* gas_ind* cant_ind*

*merge 1:1 (folioviv foliohog numren) using "${SIMROOT}/01_raw/CONEVAL/2022/Base final/pobreza_20.dta", nogen keepus(decil)
reshape long gas_pc_ cant_pc_ prop, i(folioviv foliohog numren) j(categs) string


** 6.1. Cálculo de precios (8.16b: reescalado al consumo anclado de §4.1) **
** Qué hace: lleva a cuentas nacionales, con el mismo factor, el gasto (parte de tasa) y la cantidad (parte de cuota).
** Por qué: solo se reescalaba el gasto, dentro del precio, y la cuota se cobraba sobre los litros de la encuesta sin ajustar.
** Cuándo cambió y quién lo aprobó: 30-dic-2026; orden de Ricardo Cantú del 28 y 29-dic-2026. Dónde se usa: §6.2 y el cuadro D1.
** gasto_ieps queda vacío donde no hay gasto, como quedaba precio × cantidad: Gini promedia por hogar sin esas filas. precio es informativo.
replace gas_pc_ = gas_pc_*scalar(ConsAncla)/MTot
replace cant_pc_ = cant_pc_*scalar(ConsAncla)/MTot
g double gasto_ieps = gas_pc_ if gas_pc_ != 0
g precio = gas_pc_/cant_pc_
*noisily tabstat precio gas_pc_ cant_pc_ [aw=factor], f(%20.0fc) by(categs)


** 6.2. Cálculo del IEPS **
** NOTA: El precio en ENIGH incluye IEPS, IVA y los márgenes de quien revende. El IEPS se causa antes que los márgenes y el IVA.
** X = gasto / (1 + IVA), el precio sin IVA; a tasa cero o exento, X = gasto (§6.0). t = tasa; q = cuota × cantidad.
**   Tasa:   X × factor = base × (1 + t × gravado); IEPS = X × factor × t × gravado / (1 + t × gravado).
**           gravado = 1, salvo en los paquetes con internet: la parte exenta es de lo que se cobra antes del impuesto.
**   Tabaco: X = base × (1 + m + t) + q, con m = margen_tienda; IEPS = (X − q) × t / (1 + t + m) + q. La base es el precio de venta al
**           detallista (LIEPS, artículo 11), que ya trae al mayorista: solo se quita el margen de la tienda. Hasta el 30-dic-2026 la tasa se
**           extraía de un precio que todavía traía la cuota.
**   Cuota:  IEPS = q.
** Base del productor: 30-dic-2026, decisión de Ricardo Cantú; el factor, la parte gravada y m están en §6.0. Antes, X × prop.
** Cada categoría busca su tasa y su cuota en IEPST por el nombre del renglón, nunca por posición (orden de Ricardo Cantú, 28-dic-2026):
** levelsof recorre las categorías en orden alfabético y la matriz va en el suyo. Sin_IEPS se salta a propósito; cualquier
** otra categoría sin renglón detiene el módulo. Gasolinas, con el diésel, entra desde el 1-ene-2027, solo con la cuota a combustibles fósiles (§2.0).
** tasa_ieps, cuota_ieps y factor_ieps guardan lo que tomó cada fila, para §6.2b; factor_ieps
** queda vacío donde no aplica: en el tabaco, que lleva fórmula propia, y en lo que solo paga cuota.
capture drop IEPS
g IEPS = 0
capture drop tasa_ieps cuota_ieps factor_ieps
g double tasa_ieps = .
g double cuota_ieps = .
g double factor_ieps = .
levelsof categs, local(categs)
foreach k of local categs {
	if "`k'" == "Sin_IEPS" {
		continue
	}
	local j = rownumb(IEPST, "`k'")
	if `j' >= . {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.2: la categoría `k' no tiene tasa declarada en IEPST; el módulo se detiene") ref("LIEPS, artículo 2") rojo
		exit 459
	}
	if IEPSB[`j',3] >= . {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.2: no se sabe si `k' paga IVA (§2.17b); el módulo se detiene") ref("LIVA, artículo 2-A") rojo
		exit 459
	}
	* IEPS ad valorem + cuota específica, quitando IVA y márgenes del precio
	replace tasa_ieps = IEPST[`j',1] if categs == "`k'"
	replace cuota_ieps = IEPST[`j',2] if categs == "`k'"
	local tasa_ieps = IEPST[`j',1]/100
	if "`k'" == "Tabaco" {
		replace IEPS = IEPS + (gasto_ieps/(1+IEPSB[`j',3]) - IEPST[`j',2]*cant_pc_)*`tasa_ieps'/(1+`tasa_ieps'+`margen_tienda') + IEPST[`j',2]*cant_pc_ if categs == "`k'"
		continue
	}
	if `tasa_ieps' > 0 replace factor_ieps = IEPSB[`j',1] if categs == "`k'"
	local tasa_grav = `tasa_ieps'*IEPSB[`j',2]
	replace IEPS = IEPS + (gasto_ieps*IEPSB[`j',1]/(1+IEPSB[`j',3]))*`tasa_grav'/(1+`tasa_grav') + IEPST[`j',2]*cant_pc_ if categs == "`k'"
}

tabstat IEPS [aw=factor], stat(sum) f(%20.0fc) save by(categs)

escalar pct IEPSNPHHSPIB = r(StatTotal)[1,1]/`PIB'*100
escalar pct IEPSNPSCNPIB = `IEPSNP'/`PIB'*100
escalar pct DifIEPSNP = (scalar(IEPSNPHHSPIB) - scalar(IEPSNPSCNPIB))/scalar(IEPSNPHHSPIB)*100

foreach k of local categs {
	local j = 1
	while "`=r(name`j')'" != "`k'" {
		local ++j
	}
	matrix IEPS`k' = r(Stat`j')
	local name`k' = "`=r(name`j')'"
}

** 6.2b. Prueba: la tasa, la cuota y el IVA que tomó cada categoría, contra los de la ley **
** La ley se declara aquí por nombre, aparte de IEPST: si alguien mueve un renglón de la matriz o la vuelve a recorrer por posición, lo
** que tomó una categoría deja de coincidir y el módulo se detiene antes de guardar. Tasa en por ciento; cuota en pesos por unidad
** (litro en bebidas saborizadas y combustibles, cigarro en tabaco). Cuotas de 2024 en todas las encuestas, como IEPST. Combustibles: desde la
** ENIGH 2024, gas LP con 60 % de propano y 40 % de butano, 10.42926 centavos por litro; en las anteriores, diésel. Gasolinas: la cuota a
** combustibles fósiles, no la del IEPS petrolero (1-ene-2027; decisión de Ricardo Cantú).
** El tercer número es el IVA de la ley, en por ciento, que §6.2 quita del precio: 16 en lo gravado; 0 en los alimentos (LIVA, artículo 2-A, fracción I)
** y en los juegos, exentos (artículo 9, fracción V). Si §2.12 deja de gravar algo que la ley grava, o al revés, el módulo se detiene (31-dic-2026;
** decisión de Ricardo Cantú del 31-dic-2026).
local ley_Cervezas "26.5 0 16"
local ley_Alcohol_14 "26.5 0 16"
local ley_Alcohol_20 "30 0 16"
local ley_Alcohol_20_ "53 0 16"
local ley_AltoCal3112 "8 0 0"
local ley_AltoCal3113 "8 0 0"
local ley_AltoCal3115 "8 0 0"
local ley_AltoCal3118 "8 0 0"
local ley_AltoCal3118CB "8 0 0"
local ley_AltoCal3119 "8 0 0"
local ley_BebidasEner "25 0 16"
local ley_BebidasSabor "0 1.5737 16"
local ley_Combustibles "0 `=cond(`anioenigh' >= 2024, 0.1042926, 0.198607)' 16"
local ley_Gasolinas "0 0.163677 16"
local ley_Juegos "30 0 0"
local ley_Tabaco "160 0.6166 16"
local ley_Telecom "3 0 16"
local ley_TelecomPaq "3 0 16"
local ieps_difiere = 0
local ieps_probadas = 0
noisily _log cuadro clear
noisily _log cuadro col, titulo("Categoría") flex
noisily _log cuadro col, titulo("Tasa %") fmt(%7.2f)
noisily _log cuadro col, titulo("Ley %") fmt(%7.2f)
noisily _log cuadro col, titulo("Cuota") fmt(%9.6f)
noisily _log cuadro col, titulo("Ley") fmt(%9.6f)
noisily _log cuadro col, titulo("Factor") fmt(%7.4f)
noisily _log cuadro col, titulo("IVA %") fmt(%5.0f)
noisily _log cuadro col, titulo("IEPS") fmt(%9.3f)
noisily _log cuadro col, titulo("Resultado") ancho(9)
foreach k of local categs {
	if "`k'" == "Sin_IEPS" {
		continue
	}
	local ++ieps_probadas
	quietly summarize tasa_ieps if categs == "`k'"
	local tomo_t = cond(r(N) > 0 & r(min) == r(max), r(min), .)
	quietly summarize cuota_ieps if categs == "`k'"
	local tomo_c = cond(r(N) > 0 & r(min) == r(max), r(min), .)
	quietly summarize factor_ieps if categs == "`k'"
	local tomo_f = cond(r(N) > 0 & r(min) == r(max), r(min), .)
	local ley_t : word 1 of `ley_`k''
	local ley_c : word 2 of `ley_`k''
	if "`ley_t'" == "" local ley_t = .
	if "`ley_c'" == "" local ley_c = .
	local ley_i : word 3 of `ley_`k''
	if "`ley_i'" == "" local ley_i = .
	local tomo_i = 100*IEPSB[rownumb(IEPSB, "`k'"), 3]
	local res "igual"
	if `tomo_t' >= . | `tomo_c' >= . | `ley_t' >= . | `ley_c' >= . | reldif(`tomo_t', `ley_t') > 1e-12 | reldif(`tomo_c', `ley_c') > 1e-12 ///
		| `tomo_i' >= . | `ley_i' >= . | reldif(`tomo_i', `ley_i') > 1e-12 {
		local res "DISTINTA"
		local ++ieps_difiere
	}
	noisily _log cuadro fila "`k'" "`tomo_t'" "`ley_t'" "`tomo_c'" "`ley_c'" "`tomo_f'" "`tomo_i'" "IEPS`k'[1,1]/1e9" "`res'"
}
noisily _log cuadro nota "IVA %: el que este módulo cobra y el que se quita al precio; lo que solo paga cuota no lo usa. Factor: parte del precio sin IVA que le toca a quien fabrica (INEGI, Cuadros de Oferta y Utilización 2018). No aplica a lo que solo paga cuota ni al tabaco, que lleva el margen de la tienda, `=strtrim(string(`margen_tienda', "%4.2f"))' de la base. TelecomPaq: exento `=strtrim(string(100*`exento_internet', "%4.0f"))' %."
noisily _log cuadro print, titulo("D0. IEPS: tasa, cuota y factor que tomó cada categoría") unidad("%; pesos por unidad; IEPS en miles de millones de pesos de `anioenigh'") ref("LIEPS, artículo 2")
if `ieps_difiere' > 0 {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.2b: `ieps_difiere' de `ieps_probadas' categorías tomaron una tasa, una cuota o un IVA distintos de los de la ley; el módulo se detiene") ref("LIEPS, artículo 2") rojo
	exit 459
}
noisily _log linea "Prueba de §6.2b: `ieps_probadas' categorías del IEPS comparadas con la ley, `ieps_difiere' distintas"

** 6.2c. Cuadros: litros y cigarros que implica la cuota, y el IEPS contra lo recaudado por producto **
** Qué hace: D1, por categoría con cuota, la cantidad ya en cuentas nacionales, la parte de cuota, la de tasa y lo que Hacienda recaudó en el año.
**   D2, por producto como lo publica Hacienda, el IEPS de ley con el gasto de la encuesta y lo recaudado.
** Por qué: la cantidad se comprueba contra lo recaudado; con cantidad = 1 los refrescos daban 0.2 miles de millones. D2 muestra lo que la
**   encuesta no capta, sobre todo en cerveza y alcohol: no se ajusta. Se queda como dato de cuánto alcanza a calcular el modelo, y su nota lo dice
**   (31-dic-2026, decisión de Ricardo Cantú). Ninguno detiene el módulo.
** Lista única de productos del IEPS: la leen D1, D2 y el reparto por producto (§6.2d). Cada producto lleva la clave de lo recaudado en Datos Abiertos
** y, después, sus categorías de §2.13: XNA0125 tabacos labrados, XNA0126 bebidas alcohólicas, XNA0127 cerveza y bebidas refrescantes, XNA0128
** telecomunicaciones, XNA0211 juegos y sorteos, XNA0221 energetizantes, XNA0223 bebidas saborizadas, XNA0224 alimentos no básicos y XNA0226
** combustibles fósiles: gas LP (categoría Combustibles), y gasolinas y diésel (categoría Gasolinas). No se usan los escalares de LIF.ado: los asigna por
** posición y están cruzados. Una categoría nueva de §2.13 se agrega aquí a su producto; si no, §6.2d detiene el módulo.
** Cuándo cambió y quién lo aprobó: D1, 30-dic-2026, orden de Ricardo Cantú del 28 y 29-dic-2026; D2, 30-dic-2026, decisión de Ricardo Cantú sobre
** la base del IEPS; la lista única, 31-dic-2026, decisión de Ricardo Cantú (antes había dos, una de claves y otra de categorías); el producto Fosiles,
** 1-ene-2027, decisión suya de ese día (era Combustibles, solo con el gas LP). Dónde se usa: los cuadros solo se imprimen; la lista, en §6.2d.
local ieps_productos "Cerveza Alcohol Tabaco BebidasEner BebidasSabor AltoCal Telecom Juegos Fosiles"
local iepsprod_Cerveza "XNA0127 Cervezas"
local iepsprod_Alcohol "XNA0126 Alcohol_14 Alcohol_20 Alcohol_20_"
local iepsprod_Tabaco "XNA0125 Tabaco"
local iepsprod_BebidasEner "XNA0221 BebidasEner"
local iepsprod_BebidasSabor "XNA0223 BebidasSabor"
local iepsprod_AltoCal "XNA0224 AltoCal3112 AltoCal3113 AltoCal3115 AltoCal3118 AltoCal3118CB AltoCal3119"
local iepsprod_Telecom "XNA0128 Telecom TelecomPaq"
local iepsprod_Juegos "XNA0211 Juegos"
local iepsprod_Fosiles "XNA0226 Combustibles Gasolinas"
local ieps_sin_encuesta "Plaguicidas"		// con recaudación y sin categoría en la encuesta: se declaran aquí y §6.2d los reparte entre los demás
local iepsprod_Plaguicidas "XNA0225"
preserve
use anio clave_de_concepto monto if anio == `anioenigh' using "${SIMROOT}/master/DatosAbiertos.dta", clear
foreach g in `ieps_productos' `ieps_sin_encuesta' {
	gettoken clave miembros : iepsprod_`g'
	quietly summarize monto if clave_de_concepto == "`clave'", meanonly
	local obs_`g' = cond(r(N) > 0, r(sum)/1e9, .)
}
restore
noisily _log cuadro clear
noisily _log cuadro col, titulo("Categoría") flex
noisily _log cuadro col, titulo("Unidad") ancho(8)
noisily _log cuadro col, titulo("Miles de millones") fmt(%9.3f)
noisily _log cuadro col, titulo("Cuota") fmt(%9.6f)
noisily _log cuadro col, titulo("Por cuota") fmt(%9.3f)
noisily _log cuadro col, titulo("Por tasa") fmt(%9.3f)
noisily _log cuadro col, titulo("IEPS") fmt(%9.3f)
noisily _log cuadro col, titulo("Hacienda") fmt(%9.3f)
foreach k of local categs {
	local j = rownumb(IEPST, "`k'")
	if `j' >= . continue
	if IEPST[`j',2] == 0 continue
	quietly summarize cant_pc_ [aw=factor] if categs == "`k'", meanonly
	local c_can = r(sum)/1e9
	local c_cuo = `c_can'*IEPST[`j',2]
	local c_tas = cond(IEPST[`j',1] == 0, 0, IEPS`k'[1,1]/1e9 - `c_cuo')
	local uni = cond("`k'" == "Tabaco", "cigarros", "litros")
	local c_obs "`obs_`k''"
	if "`c_obs'" == "" local c_obs "—"			// gas LP, diésel y gasolinas: Hacienda los cuenta juntos, D2
	noisily _log cuadro fila "`k'" "`uni'" "`c_can'" "IEPST[`j',2]" "`c_cuo'" "`c_tas'" "IEPS`k'[1,1]/1e9" "`c_obs'"
}
noisily _log cuadro nota "Combustibles es el gas LP. Gasolinas junta el diésel, en litros de gasolina con la misma cuota. Hacienda cuenta juntos los combustibles fósiles, renglón Fosiles del cuadro D2. El IEPS petrolero no está aquí."
noisily _log cuadro print, titulo("D1. IEPS por cantidad: litros y cigarros, en cuentas nacionales") unidad("miles de millones de unidades y de pesos de `anioenigh'; cuota en pesos por unidad") ref("LIEPS, artículo 2")

noisily _log cuadro clear
noisily _log cuadro col, titulo("Producto") flex
noisily _log cuadro col, titulo("IEPS de ley") fmt(%11.3f)
noisily _log cuadro col, titulo("Hacienda") fmt(%9.3f)
noisily _log cuadro col, titulo("Ley / Hacienda %") fmt(%9.1f)
foreach g of local ieps_productos {
	gettoken clave miembros : iepsprod_`g'
	local g_ieps = 0
	local g_hay = 0
	foreach k of local miembros {
		if `: list k in categs' {
			local g_ieps = `g_ieps' + IEPS`k'[1,1]/1e9
			local g_hay = 1
		}
	}
	if !`g_hay' local g_ieps = .
	local suma_`g' = `g_ieps'			// la lee §6.2d
	noisily _log cuadro fila "`g'" "`g_ieps'" "`obs_`g''" "100*`g_ieps'/`obs_`g''"
}
noisily _log cuadro nota "Para qué sirve: dice cuánto del IEPS alcanza a calcular el modelo con la ley y el gasto de la encuesta. No decide el reparto entre personas, que usa lo recaudado de cada producto, cuadro D3."
noisily _log cuadro nota "Hacienda: Datos Abiertos, lo recaudado de todos, no solo de los hogares. Fosiles: la cuota a combustibles fósiles de gasolinas, diésel y gas LP; no es el IEPS petrolero. Un guion en IEPS de ley: la encuesta no trae la categoría."
noisily _log cuadro print, titulo("D2. IEPS de ley con el gasto de la encuesta, contra lo recaudado") unidad("miles de millones de pesos de `anioenigh'") ref("LIEPS, artículo 2")

** 6.2d. Reparto por producto **
** Qué hace: reparte lo que Hacienda recaudó de cada producto entre las personas, en proporción a su IEPS de ley de ese producto.
**   ieps_producto = IEPS de ley de la persona en el producto × recaudado del producto / suma del IEPS de ley del producto.
** Por qué: el IEPS sirve aquí para estimar quién lo paga. Con un solo total repartido según el IEPS de ley, cada producto pesaba según lo que capta la
**   encuesta y no según lo que se recauda: en 2024, sin combustibles, telecomunicaciones pesaba 21.4 % y recauda 3.7; cerveza, 6.7 contra 23.5.
**   Dentro de un producto, el factor a cuentas nacionales se cancela. El margen también, con dos salvedades: en el tabaco cambia la mezcla de tasa y
**   cuota, y en los alimentos cada rama lleva el suyo.
** Qué lo detiene: una categoría que no está en la lista de §6.2c o que está dos veces; un producto sin cifra de Hacienda o con una negativa, y un
**   producto con recaudación que nadie compra en la encuesta. Así ningún monto se pierde en silencio.
** Lo que no tiene producto en la encuesta, como los plaguicidas, y cualquier diferencia entre la suma por producto y el total del año: se reparte en
**   proporción a los demás productos. Nadie lo compra en la encuesta y no hay con qué identificar quién lo paga. El total es el IEPS no petrolero del
**   año de la encuesta en la Ley de Ingresos, IEPSNP de divSIM, con iepsnp_macro en cualquiera de sus valores. El cuadro D3 dice cuánto es.
** Combustibles fósiles (Fosiles): lo recaudado por esa cuota, XNA0226, se reparte entre quienes compran gasolinas, diésel y gas LP.
**   Qué hace: a cada quien, según sus litros de cada combustible por la cuota de ese combustible (§6.2).
**   Por qué: la ley fija una cuota distinta por litro para cada uno (LIEPS, artículo 2, fracción I, inciso H). Por peso gastado, el gas LP causa más que
**     la gasolina: su cuota es menor, pero su litro cuesta menos de la mitad. El gasto no lo mide.
**   Gasolinas y diésel reparten también el IEPS petrolero (base_iepsp): pagan dos cuotas. El gas LP, solo esta.
**   Sin litros, según el gasto: antes de la ENIGH 2024 no hay precios declarados (§2.16). Si una de las dos categorías no trae cantidad, las dos van
**     según su gasto, para no dejar fuera a quien la compra, y la corrida lo avisa.
**   Con ieps_relativo = micro, el IEPS de ley incluye desde ahora esta cuota de gasolinas y diésel: ya no reproduce el reparto anterior al 31-dic-2026.
**   1-ene-2027; decisión de Ricardo Cantú del 1-ene-2027. El 31-dic-2026 el gas LP iba solo en el petrolero, y esto, entre lo que no tiene producto.
** El año de los pesos: lo recaudado en el año de la encuesta (`anioenigh'), no lo que la Ley de Ingresos espera para el año del Paquete. Así lo
**   recaudado y lo comprado son del mismo año. PerfilesSim.do lleva el total al año del Paquete y conserva estos pesos.
** Cuándo cambió y quién lo aprobó: 31-dic-2026; decisión de Ricardo Cantú. Dónde se usa: consumption_categ_ieps.dta, y de ahí Households.do §12.
local asignadas ""
foreach g of local ieps_productos {
	gettoken clave miembros : iepsprod_`g'
	local asignadas "`asignadas' `miembros'"
}
local ieps_gravadas "Sin_IEPS"
local ieps_gravadas : list categs - ieps_gravadas
local sin_producto : list ieps_gravadas - asignadas
local repetidas : list dups asignadas
local sin_producto : list clean sin_producto			// levelsof las trae entre comillas, y el aviso no las imprimía
local repetidas : list clean repetidas
if "`sin_producto'`repetidas'" != "" {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.2d: sin producto: `sin_producto'; en dos productos: `repetidas'. El módulo se detiene") ref("Expenditure.do §6.2c") rojo
	exit 459
}
* Combustibles fósiles sin litros: van según el gasto (arriba). rel_ieps es con lo que se reparte cada producto; en los demás, su IEPS de ley *
g double rel_ieps = IEPS
local rel_Fosiles = `suma_Fosiles'
local fosiles_sin_litros ""
gettoken clave miembros : iepsprod_Fosiles
foreach k of local miembros {
	quietly summarize gas_pc_ [aw=factor] if categs == "`k'", meanonly
	local c_gas = cond(r(N) > 0, r(sum), 0)
	quietly summarize cant_pc_ [aw=factor] if categs == "`k'", meanonly
	local c_can = cond(r(N) > 0, r(sum), 0)
	if `c_gas' > 0 & `c_can' <= 0 local fosiles_sin_litros "`fosiles_sin_litros' `k'"
}
if "`fosiles_sin_litros'" != "" {
	local rel_Fosiles = 0
	foreach k of local miembros {
		replace rel_ieps = gas_pc_ if categs == "`k'"
		quietly summarize gas_pc_ [aw=factor] if categs == "`k'", meanonly
		if r(N) > 0 local rel_Fosiles = `rel_Fosiles' + r(sum)/1e9
	}
	noisily _log aviso, tipo(Nota) texto("combustibles fósiles: la ENIGH `anioenigh' no da litros de`fosiles_sin_litros' ni hay precio declarado; se reparten según el gasto") ref("Expenditure.do §6.2d")
}
g double ieps_producto = 0
local con_producto = 0
local ley_total = 0
foreach g of local ieps_productos {
	gettoken clave miembros : iepsprod_`g'
	if "`g'" != "Fosiles" local rel_`g' = `suma_`g''
	if `obs_`g'' >= . | `obs_`g'' < 0 | (`obs_`g'' > 0 & !(`rel_`g'' > 0 & `rel_`g'' < .)) {
		noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.2d: `g', `clave': recaudado `obs_`g'', suma del relativo `rel_`g''; el módulo se detiene") ref("Expenditure.do §6.2c") rojo
		exit 459
	}
	if `obs_`g'' == 0 continue
	foreach k of local miembros {
		replace ieps_producto = rel_ieps*`obs_`g''/`rel_`g'' if categs == "`k'"
	}
	local con_producto = `con_producto' + `obs_`g''
	if `suma_`g'' < . local ley_total = `ley_total' + `suma_`g''
}
drop rel_ieps
local ieps_total = (`IEPSNP_divciep' + `IEPSNP_salud')/1e9
local ieps_resto = `ieps_total' - `con_producto'
if `ieps_resto' >= . | `ieps_resto' < -1e-9*`ieps_total' {
	noisily _log aviso, tipo(IMPORTANTE) texto("Expenditure §6.2d: los productos suman `con_producto' y el IEPS no petrolero es `ieps_total'; el módulo se detiene") ref("master/LIF.dta") rojo
	exit 459
}
replace ieps_producto = ieps_producto*`ieps_total'/`con_producto'
quietly summarize ieps_producto [aw=factor], meanonly
noisily _log gate, texto("Σ IEPS por producto = IEPS no petrolero `anioenigh'") a(`=r(sum)') b(`=`ieps_total'*1e9')
if reldif(r(sum), `ieps_total'*1e9) > 1e-9 exit 459
noisily _log cuadro clear
noisily _log cuadro col, titulo("Producto") flex
noisily _log cuadro col, titulo("IEPS de ley") fmt(%9.3f)
noisily _log cuadro col, titulo("% de la ley") fmt(%7.2f)
noisily _log cuadro col, titulo("Recaudado") fmt(%9.3f)
noisily _log cuadro col, titulo("% del reparto") fmt(%7.2f)
noisily _log cuadro col, titulo("Repartido") fmt(%9.3f)
foreach g of local ieps_productos {
	noisily _log cuadro fila "`g'" "`suma_`g''" "100*`suma_`g''/`ley_total'" "`obs_`g''" "100*`obs_`g''/`con_producto'" "`obs_`g''*`ieps_total'/`con_producto'"
}
local ieps_otros = `ieps_resto'
foreach g of local ieps_sin_encuesta {
	noisily _log cuadro fila "Sin reparto propio: `g'" "—" "—" "`obs_`g''" "—" "—"
	local ieps_otros = `ieps_otros' - `obs_`g''
}
if abs(`ieps_otros') < 1e-9*`ieps_total' local ieps_otros = 0		// redondeo de la resta
noisily _log cuadro fila "Sin reparto propio: diferencia con el total" "—" "—" "`ieps_otros'" "—" "—"
noisily _log cuadro fila "(=) IEPS no petrolero" "`ley_total'" "100" "`ieps_total'" "100" "`ieps_total'", sep negrita
noisily _log cuadro nota "Lo que no tiene reparto propio, `=strtrim(string(100*`ieps_resto'/`ieps_total', "%5.2f"))' % del total, va en proporción a los demás productos."
local fos_regla = cond("`fosiles_sin_litros'" == "", "según los litros de cada uno por su cuota", "según el gasto: falta la cantidad de alguno")
noisily _log cuadro nota "Fosiles: la cuota a combustibles fósiles, entre quienes compran gasolinas, diésel y gas LP, `fos_regla'."
noisily _log cuadro print, titulo("D3. Reparto del IEPS no petrolero por producto") unidad("miles de millones de pesos de `anioenigh'; %") ref("Expenditure.do §6.2d")
label var ieps_producto "IEPS no petrolero recaudado, repartido por producto (§6.2d)"

foreach k of local categs {
	Gini IEPS if categs == "`k'", hogar(folioviv foliohog) factor(factor)
	local gini_ieps`k' = r(gini_IEPS)
	scalar gini_ieps`k' = `gini_ieps`k''
}

Gini IEPS, hogar(folioviv foliohog) factor(factor)
local giniIEPS = r(gini_IEPS)
escalar pctpib giniIEPS = `giniIEPS'

** 6.3. Display de resultados (8.16b: la columna es la diferencia micro vs macro, no «informalidad»: el micro esta incompleto) **
noisily _log cuadro clear
noisily _log cuadro col, titulo("Categoría") flex
noisily _log cuadro col, titulo("Gini") fmt(%6.3f)
noisily _log cuadro col, titulo("ENIGH") fmt(%7.3f)
noisily _log cuadro col, titulo("Macro") fmt(%7.3f)
noisily _log cuadro col, titulo("Dif vs macro %") fmt(%7.1f)
foreach k of local categs {
	if "`k'" != "Sin_IEPS" {
		local ieps_enigh = IEPS`k'[1,1]/`PIB'*100
		noisily _log cuadro fila "`name`k''" "gini_ieps`k'" "`ieps_enigh'" "—" "—"
	}
}
noisily _log cuadro fila "(=) IEPS micro, sin el petrolero" "giniIEPS" "scalar(IEPSNPHHSPIB)" "scalar(IEPSNPSCNPIB)" "scalar(DifIEPSNP)", sep negrita
noisily _log cuadro print, titulo("D. IEPS: base micro ENIGH por categoría vs IEPS no petrolero macro") unidad("% del PIB `anioenigh'") ref("CUAD-1 §4.0")
escalar pct IEPSNPCobertura = scalar(IEPSNPHHSPIB)/scalar(IEPSNPSCNPIB)*100
noisily _log aviso, tipo(FLAG) texto("IEPS micro sin el petrolero cubre `=strtrim(string(scalar(IEPSNPCobertura), "%5.1f"))' % del IEPSNP macro (`=strtrim(string(`IEPSNP'/1e9, "%12.3fc"))' bn); el ancla LIF manda, ieps_relativo = $ieps_relativo") ref("CUAD-1 §4.0")

* IEPS: el de ley, todas las categorías. ieps_producto: lo recaudado, repartido por producto (§6.2d; 31-dic-2026) *
collapse (sum) IEPS ieps_producto, by(folioviv foliohog numren)
save "${SIMROOT}/master/`anioenigh'/consumption_categ_ieps.dta", replace


*** TOUCH DOWN ***/
timer off 15
timer list 15
noisily _log tiempo, timer(15) texto("Expenditure")
log close expenditures
