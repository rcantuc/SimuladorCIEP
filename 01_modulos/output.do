* output.do — las llaves de output.txt (header añadido en la sesión 8.18 para /metodo; texto tomado de los documentos que se citan)
* §1 Propósito (procedencia: README.md «SIM.do»; runbook §14.1 lección 7; comentario de este archivo l. 3–13): escribe users/<id>/output.txt, el
*   contrato de 47 llaves del sitio: el «Calcular» del sitio (Web.Stata.do) debe reproducir con los valores default exactamente el output.txt del
*   flujo canónico SIM.do (gate prueba-web-batch.sh), así que lo que output.do imprime lo tienen que producir los dos flujos y lo invariante al
*   usuario se escribe como producto de master/ (master/<anioenigh>/cuadratura.do) que Web.Stata.do carga.
* §2 Entradas (procedencia: runbook §12 inventario; comentario de este archivo l. 38–40): los escalares y globals vivos al final de la corrida (SIM.do §2
*   CRECPIB/CRECDEF/DEUDA0, LIF, PEF, FiscalGap, PerfilDeVida, TasasEfectivas) y master/<anioenigh>/cuadratura.do (los diez Cuad*/Cuad*PIB de Households.do §9.1).
* §6 Salidas (procedencia: CUAD-0 §6 fila «users/<id>/output.txt»; runbook §14.1 lección 7; 05_scripts/pruebas/compuerta-numeros.sh header):
*   | Archivo / JSON / figura | Qué contiene | Quién lo consume | Check de CI que lo protege |
*   | users/<id>/output.txt (INCD*, APORT*, PROY*, INGRESOS*, GASTOS*, PIBY, CRECPIB*, CRECDEF*, DEUDA*, CUADRATURA, …: 47 llaves) | default del sitio: lo que cargaDefault.php devuelve y Web.Stata.do reproduce | sitio (cargaDefault.php, checkStataStatus.php); sidecar datos-<v>.zip | compuerta-numeros.sh byte a byte contra fixtures/output-default.txt (sesión); prueba-web-batch.sh N/N llaves web = batch; sitio-transitorios lo usa como Stata falso |
* §9 Específico de México (procedencia: 02_documentacion/_para-el-generador/metodo/cap0-requerimientos.md §0.3 fila «Gates»):
*   | Elemento | Qué requiere genéricamente | Por qué México lo resuelve así |
*   | Gates | Al menos: identidad contable por módulo, paridad de dos caminos, protección de números publicados | compuerta-numeros.sh, identidad NTA, contrato-N, paridad web = batch |
quietly log on output

* Horizonte macro 2026-2032 (v8.3.0): mismos 7 anios que el marco del sitio
* (inputs CRECPIB/CRECDEF) y que Web.Stata.do §2 / SIM.do §2. Mapeo POSICIONAL
* con los inputs del DOM: al mover el horizonte hay que mover los tres a la vez.
* FLAG-5 (v8.14): lo que aqui se imprime es lo que el sitio devuelve a Web.Stata.do como
* {{CRECPIB*}}, {{CRECDEF*}} y {{DEUDA0}}; con %8.1f / %8.3f el web corria con 1.4 en vez
* de 1.4127 y con la tasa efectiva redondeada, y 5 de 46 llaves de output.txt diferian
* del batch. %12.0g conserva los globals tal como se escriben en SIM.do §2 (hasta 12
* cifras significativas) y %20.0g devuelve la tasa efectiva (double) sin perder un bit.
* Gate: 05_scripts/pruebas/prueba-web-batch.sh (47/47 llaves identicas desde v8.15.0). Todo cambio en este archivo exige correrlo antes
* de cerrar la rama (runbook §14, leccion 7): v8.15.0 anadio CUADRATURA sin correrlo y publicar-vps.sh v8.15 revirtio
* (r(111) en el web: los Cuad*PIB los calcula Households.do; desde v8.15.1 Web.Stata.do §7.3 los carga de master/<anio>/cuadratura.do).
noisily di in w "CRECPIB: ["  ///
	%12.0g $pib2026 ", " ///
	%12.0g $pib2027 ", " ///
	%12.0g $pib2028 ", " ///
	%12.0g $pib2029 ", " ///
	%12.0g $pib2030 ", " ///
	%12.0g $pib2031 ", " ///
	%12.0g $pib2032 ///
"]"

noisily di in w "CRECDEF: ["  ///
	%12.0g $def2026 ", " ///
	%12.0g $def2027 ", " ///
	%12.0g $def2028 ", " ///
	%12.0g $def2029 ", " ///
	%12.0g $def2030 ", " ///
	%12.0g $def2031 ", " ///
	%12.0g $def2032 ///
"]"

noisily di in w "DEUDAPARAM: [" ///
	%20.0g scalar(tasaEfectiva) /// Tasa de interés efectiva (FLAG-5: precision completa, el web la devuelve como {{DEUDA0}})
"]"

* v8.15b (CUAD-0 firma 13; Households.do §9.1): identidad de sectores del PIB BIE en % del PIB: YL, YA, circuito D.442, B.5n S.11+S.12,
* B.5n S.13, B.5n S.15, CCF, renta primaria neta al exterior, vintage BIE−CSI y la suma (= 100 a 1e-9: gate de Households). compuerta-numeros.sh
* compara output.txt byte a byte, asi que una llave que se mueva sin que la firma lo explique se ve aqui. *
noisily di in w "CUADRATURA: [" ///
	%8.3f scalar(CuadYLPIB) "," /// YL = D.1 S.14 + 2/3 B.3n - 0
	%8.3f scalar(CuadYAPIB) "," /// YA = D.4 neto (− D.442) + 1/3 B.3n + B.2n - 1
	%8.3f scalar(CuadD442PIB) "," /// circuito D.442 → D.614 - 2
	%8.3f scalar(CuadS11S12PIB) "," /// B.5n S.11 + S.12 (excedente retenido) - 3
	%8.3f scalar(CuadS13PIB) "," /// B.5n S.13 - 4
	%8.3f scalar(CuadS15PIB) "," /// B.5n S.15 - 5
	%8.3f scalar(CuadCCFPIB) "," /// CCF (BIE) - 6
	%8.3f scalar(CuadRowPIB) "," /// renta primaria neta pagada al exterior - 7
	%8.3f scalar(CuadVintagePIB) "," /// vintage BIE − CSI - 8
	%8.3f scalar(CuadPIBPIB) /// suma = PIB BIE (100) - 9
"]"

noisily di in w "INGRESOS: " in w "["  ///
	%8.3f scalar(ISRASPIB) "," /// ISR (salarios) - 0
	%8.3f scalar(ISRPFPIB) "," /// ISR (físicas) - 1
	%8.3f scalar(CUOTASPIB) "," /// Cuotas IMSS - 2
	%8.3f scalar(YlImpPIB) "," /// Total Impuestos laborales - 3
	%8.3f scalar(ISRPMPIB) "," /// ISR (morales) - 4
	%8.3f scalar(OTROSKPIB) "," /// Productos, derechos y aprovechamientos - 5
	%8.3f scalar(ImpKPrivadoPIB) "," /// Total Impuestos al capital - 6
	%8.3f scalar(IVAPIB) "," /// IVA - 7
	%8.3f scalar(ISANPIB) "," /// ISAN - 8
	%8.3f scalar(IEPSNPPIB) "," /// IEPS (no petrolero)- 9
	%8.3f scalar(IEPSPPIB) "," /// IEPS (petrolero) - 10
	%8.3f scalar(IMPORTPIB) "," /// Importaciones - 11
	%8.3f scalar(ingconsumoPIB) "," /// Total Impuestos al consumo - 12
	%8.3f scalar(IMSSPIB) "," /// IMSS - 13
	%8.3f scalar(ISSSTEPIB) "," /// ISSSTE - 14
	%8.3f scalar(FMPPIB) "," /// FMP - 15
	%8.3f scalar(PEMEXPIB) "," /// Pemex - 16
	%8.3f scalar(CFEPIB) "," /// CFE - 17
	%8.3f scalar(IngKPublicosTotPIB) "," /// Total Organismos y Empresas - 18
	%8.3f scalar(YlImpPIB)+scalar(ImpKPrivadoPIB)+scalar(ingconsumoPIB)+scalar(ImpKPublicosPIB) /// Total INGRESOS - 19
"]"


noisily di in w "INGRESOSTEF: " in w "["  ///
	%8.1f (scalar(ISRASTE)) "," /// ISR (salarios) - 0
	%8.1f (scalar(ISRPFTE)) "," /// ISR (físicas) - 1
	%8.1f (scalar(CUOTASTE)) "," /// Cuotas IMSS - 2
	%8.1f (scalar(YlImpTE)) "," /// Total Impuestos laborales - 3
	%8.1f (scalar(ISRPMTE)) "," /// ISR (morales) - 4
	%8.1f (scalar(OTROSKTE)) "," /// Productos, derechos y aprovechamientos - 5
	%8.1f (scalar(IngKPrivadoTotTE)) "," /// Total Impuestos al capital - 6
	%8.1f (scalar(IVATE)) "," /// IVA - 7
	%8.1f (scalar(ISANTE)) "," /// ISAN - 8
	%8.1f (scalar(IEPSNPTE)) "," /// IEPS (no petrolero) - 9
	%8.1f (scalar(IEPSPTE)) "," /// IEPS (petrolero) - 10
	%8.1f (scalar(IMPORTTE)) "," /// Importaciones - 11
	%8.1f (scalar(ingconsumoTE)) "," /// Total Impuestos al consumo - 12
	%8.1f (scalar(IMSSTE)) "," /// IMSS - 13
	%8.1f (scalar(ISSSTETE)) "," /// ISSSTE - 14
	%8.1f (scalar(FMPTE)) "," /// FMP - 15
	%8.1f (scalar(PEMEXTE)) "," /// Pemex - 16
	%8.1f (scalar(CFETE)) "," /// CFE - 17
	%8.1f (scalar(IngKPublicosTotTE)) /// Total Organismos y Empresas - 18
"]"

noisily di in w "GASTOS: ["  ///
	%8.3f iniciaAPIB "," /// Educación inicial 0
	%8.3f basicaPIB "," /// Educación básica 1
	%8.3f medsupPIB "," /// Educación media superior 2
	%8.3f superiPIB "," /// Educación superior 3
	%8.3f posgraPIB "," /// Educación Posgrado 4
	%8.3f eduaduPIB "," /// Educación para adultos 5
	%8.3f otrosePIB "," /// Otros gastos educativos 6
	%8.3f inverePIB "," /// Inversión educativa 7
	%8.3f culturPIB "," /// Cultura 8
	%8.3f investPIB "," /// Inversión en ciencia y tecnología 9
	%8.3f EducacPIB "," /// Total Educación 10
	%8.3f ssaPIB "," /// Secretaría de Salud 11
	%8.3f imssbienPIB "," /// IMSS-Bienestar 12
	%8.3f imssPIB "," /// IMSS 13
	%8.3f issstePIB "," /// ISSSTE 14
	%8.3f pemexPIB "," /// Pemex 15
	%8.3f issfamPIB "," /// ISSFAM 16
	%8.3f inversPIB "," /// Inversión en salud 17
	%8.3f saludPIB "," /// Total Salud 18
	%8.3f pamPIB "," /// Pensión Bienestar 19
	%8.3f penimssPIB "," /// Pensión IMSS 20
	%8.3f penisssPIB "," /// Pensión ISSSTE 21
	%8.3f penpemePIB "," /// Pensión Pemex 22
	%8.3f penotroPIB "," /// Pensión CFE, LFC, ISSFAM, Otros 23
	%8.3f pensionPIB "," /// Total Pensiones 24
	%8.3f gascfePIB "," /// Gasto en CFE 25
	%8.3f gaspemexPIB "," /// Gasto en Pemex 26
	%8.3f gassenerPIB "," /// Gasto en SENER 27
	%8.3f gasinverfPIB "," /// Gasto en Inversión (energía) 28
	%8.3f gascosdeuePIB "," /// Gasto en Costo de la deuda (energía) 29
	%8.3f gasenergiaPIB "," /// Total Energía 30
	%8.3f gasinfraPIB "," /// Gasto en Inversión 31
	%8.3f gasotrosPIB "," /// Otros gastos 32
	%8.3f gasfederPIB "," /// Participaciones y aportaciones 33
	%8.3f gascostoPIB "," /// Gasto en Costo de la deuda 34
	%8.3f otrosgasPIB "," /// Total Otros gastos 35
	%8.3f IngBasPIB "," /// Ingreso Básico 36
	%8.3f gasmadresPIB "," /// Apoyo a madres trabajadoras 37
	%8.3f gascuidadosPIB "," /// Gasto en cuidados 38
	%8.3f transfPIB "," /// Total Transferencias 39
	%8.3f scalar(EducacPIB)+scalar(saludPIB)+scalar(pensionPIB)+scalar(gasenergiaPIB)+scalar(otrosgasPIB)+scalar(transfPIB)-scalar(difpagosPIB) /// Total GASTO neto pagado (devengado - diferimiento de pagos) 40
"]"

* DIFPAGOS: diferimiento de pagos de anioPE (LIF divCIEP 8) como % del PIB,
* escalar de FiscalGap 5.6. GASTOS[40] ya lo resta: la ecuacion del sitio
* INGRESOS[19] - GASTOS[40] es el balance presupuestario (ingresos - gasto
* neto PAGADO), igual que la fila Balance_presup de FiscalGap 5.9b. Se
* publica aparte para que el sitio pueda mostrarlo si lo necesita.
noisily di in w "DIFPAGOS: [" ///
	%8.3f scalar(difpagosPIB) ///
"]"

noisily di in w "GASTOSPC: ["  ///
	%8.0f scalar(iniciaAPC) "," /// Educación inicial 0
	%8.0f scalar(basicaPC) "," /// Educación básica 1
	%8.0f scalar(medsupPC) "," /// Educación media superior 2
	%8.0f scalar(superiPC) "," /// Educación superior 3
	%8.0f scalar(posgraPC) "," /// Educación Posgrado 4
	%8.0f scalar(eduaduPC) "," /// Educación para adultos 5
	%8.0f scalar(otrosePC) "," /// Otros gastos educativos 6
	%8.0f scalar(inverePC) "," /// Inversión educativa 7
	%8.0f scalar(culturPC) "," /// Cultura 8
	%8.0f scalar(investPC) "," /// Inversión en ciencia y tecnología 9
	%8.0f scalar(EducacPC) "," /// Total Educación 10
	%8.0f scalar(ssaPC) "," /// Secretaría de Salud 11
	%8.0f scalar(imssbienPC) "," /// IMSS-Bienestar 12
	%8.0f scalar(imssPC) "," /// IMSS 13
	%8.0f scalar(issstePC) "," /// ISSSTE 14
	%8.0f scalar(pemexPC) "," /// Pemex 15
	%8.0f scalar(issfamPC) "," /// ISSFAM 16
	%8.0f scalar(inversPC) "," /// Inversión en salud 17
	%8.0f scalar(saludPC) "," /// Total Salud 18
	%8.0f scalar(pamPC) "," /// Pensión Bienestar 19
	%8.0f scalar(penimssPC) "," /// Pensión IMSS 20
	%8.0f scalar(penisssPC) "," /// Pensión ISSSTE 21
	%8.0f scalar(penpemePC) "," /// Pensión Pemex 22
	%8.0f scalar(penotroPC) "," /// Pensión CFE, LFC, ISSFAM, Otros 23
	%8.0f scalar(pensionPC) "," /// Total Pensiones 24
	%8.0f scalar(gascfePC) "," /// Gasto en CFE 25
	%8.0f scalar(gaspemexPC) "," /// Gasto en Pemex 26
	%8.0f scalar(gassenerPC) "," /// Gasto en SENER 27
	%8.0f scalar(gasinverfPC) "," /// Gasto en Inversión (energía) 28
	%8.0f scalar(gascosdeuePC) "," /// Gasto en Costo de la deuda (energía) 29
	%8.0f scalar(gasenergiaPC) "," /// Total Energía 30
	%8.0f scalar(gasinfraPC) "," /// Gasto en Inversión 31
	%8.0f scalar(gasotrosPC) "," /// Otros gastos 32
	%8.0f scalar(gasfederPC) "," /// Participaciones y aportaciones 33
	%8.0f scalar(gascostoPC) "," /// Gasto en costo de la deuda 34
	%8.0f scalar(otrosgasPC) "," /// Total Otros gastos 35
	%8.0f scalar(IngBasPC) "," /// Ingreso Básico 36
	%8.0f ingbasico18 "," /// Checkbox "menores de 18 años" 37
	%8.0f ingbasico65 "," /// Checkbox "mayores de 65 años" 38
	%8.0f scalar(gasmadresPC) "," /// Apoyo a madres trabajadoras 39
	%8.0f scalar(gascuidadosPC) "," /// Gasto en cuidados 40
	%8.0f scalar(transfPC) /// Total Transferencias 41
"]"

* GASTOSPOB (v8.2.0): conteos de población/beneficiarios del motor para la
* columna visible y los data-pop de los botones ± del sitio — mismo indexado
* que GASTOSPC (0-41; 37/38 = 0, relleno de los checkboxes de ingreso básico).
* Va en DOS bloques porque el linesize máximo de Stata (255) parte una línea
* de 42 conteos con "> " y checkStataStatus.php NO maneja continuaciones
* (cargaDefault.php sí). Formato %12.0f SIN coma: el parser separa por comas.
* El JS reconstruye: POB = GASTOSPOB1.concat(GASTOSPOB2).
noisily di in w "GASTOSPOB1: ["  ///
	%12.0f scalar(iniciaAPob) "," /// Educación inicial 0
	%12.0f scalar(basicaPob) "," /// Educación básica 1
	%12.0f scalar(medsupPob) "," /// Educación media superior 2
	%12.0f scalar(superiPob) "," /// Educación superior 3
	%12.0f scalar(posgraPob) "," /// Educación Posgrado 4
	%12.0f scalar(eduaduPob) "," /// Educación para adultos 5
	%12.0f scalar(otrosePob) "," /// Otros gastos educativos 6
	%12.0f scalar(inverePob) "," /// Inversión educativa 7
	%12.0f scalar(culturPob) "," /// Cultura 8
	%12.0f scalar(investPob) "," /// Inversión en ciencia y tecnología 9
	%12.0f scalar(EducacPob) "," /// Total Educación 10
	%12.0f scalar(ssaPob) "," /// Secretaría de Salud 11
	%12.0f scalar(imssbienPob) "," /// IMSS-Bienestar 12
	%12.0f scalar(imssPob) "," /// IMSS 13
	%12.0f scalar(issstePob) "," /// ISSSTE 14
	%12.0f scalar(pemexPob) "," /// Pemex 15
	%12.0f scalar(issfamPob) "," /// ISSFAM 16
	%12.0f scalar(inversPob) "," /// Inversión en salud 17
	%12.0f scalar(saludPob) "," /// Total Salud 18
	%12.0f scalar(pamPob) "," /// Pensión Bienestar 19
	%12.0f scalar(penimssPob) /// Pensión IMSS 20
"]"

noisily di in w "GASTOSPOB2: ["  ///
	%12.0f scalar(penisssPob) "," /// Pensión ISSSTE 21
	%12.0f scalar(penpemePob) "," /// Pensión Pemex 22
	%12.0f scalar(penotroPob) "," /// Pensión CFE, LFC, ISSFAM, Otros 23
	%12.0f scalar(pensionPob) "," /// Total Pensiones 24
	%12.0f scalar(gascfePob) "," /// Gasto en CFE 25
	%12.0f scalar(gaspemexPob) "," /// Gasto en Pemex 26
	%12.0f scalar(gassenerPob) "," /// Gasto en SENER 27
	%12.0f scalar(gasinverfPob) "," /// Gasto en Inversión (energía) 28
	%12.0f scalar(gascosdeuePob) "," /// Gasto en Costo de la deuda (energía) 29
	%12.0f scalar(gasenergiaPob) "," /// Total Energía 30
	%12.0f scalar(gasinfraPob) "," /// Gasto en Inversión 31
	%12.0f scalar(gasotrosPob) "," /// Otros gastos 32
	%12.0f scalar(gasfederPob) "," /// Participaciones y aportaciones 33
	%12.0f scalar(gascostoPob) "," /// Gasto en costo de la deuda 34
	%12.0f scalar(otrosgasPob) "," /// Total Otros gastos 35
	%12.0f scalar(IngBasPob) "," /// Ingreso Básico 36
	%12.0f 0 "," /// Relleno (checkbox "menores de 18 años" en GASTOSPC) 37
	%12.0f 0 "," /// Relleno (checkbox "mayores de 65 años" en GASTOSPC) 38
	%12.0f scalar(gasmadresPob) "," /// Apoyo a madres trabajadoras 39
	%12.0f scalar(gascuidadosPob) "," /// Gasto en cuidados 40
	%12.0f scalar(transfPob) /// Total Transferencias 41
"]"

noisily di in w "ISRTASA: [" ///
	%10.2f ISR[1,4] "," ///
	%10.2f ISR[2,4] "," ///
	%10.2f ISR[3,4] "," ///
	%10.2f ISR[4,4] "," ///
	%10.2f ISR[5,4] "," ///
	%10.2f ISR[6,4] "," ///
	%10.2f ISR[7,4] "," ///
	%10.2f ISR[8,4] "," ///
	%10.2f ISR[9,4] "," ///
	%10.2f ISR[10,4] "," ///
	%10.2f ISR[11,4] ///
"]"

noisily di in w "ISRCUFI: [" ///
	%10.2f ISR[1,3] "," ///
	%10.2f ISR[2,3] "," ///
	%10.2f ISR[3,3] "," ///
	%10.2f ISR[4,3] "," ///
	%10.2f ISR[5,3] "," ///
	%10.2f ISR[6,3] "," ///
	%10.2f ISR[7,3] "," ///
	%10.2f ISR[8,3] "," ///
	%10.2f ISR[9,3] "," ///
	%10.2f ISR[10,3] "," ///
	%10.2f ISR[11,3] ///
"]"

noisily di in w "ISRSUBS: [" ///
	%10.2f SE[1,3] "," ///
	%10.2f SE[2,3] "," ///
	%10.2f SE[3,3] "," ///
	%10.2f SE[4,3] "," ///
	%10.2f SE[5,3] "," ///
	%10.2f SE[6,3] "," ///
	%10.2f SE[7,3] "," ///
	%10.2f SE[8,3] "," ///
	%10.2f SE[9,3] "," ///
	%10.2f SE[10,3] "," ///
	%10.2f SE[11,3] ///
"]"

noisily di in w "ISRDEDU: [" ///
	DED[1,1] "," /// Deducciones en salarios mínimos
	DED[1,2] "," /// Deducciones como % del ingreso gravable
	DED[1,3] "," /// Informalidad (% de personas) PERSONAS FÍSICAS
	DED[1,4] /// Informalidad (% de personas) SALARIOS
"]"

* ISRMORA: solo la tasa. La informalidad de personas morales salió el 31-dic-2026; lo decidió Ricardo Cantú el 30-dic-2026 (SIM.do §4.3).
noisily di in w "ISRMORA: [" ///
	PM[1,1] /// Tasa del ISR de personas morales (%)
"]"

noisily di in w "IVA: [" ///
	%5.2f IVAT[1,1] "," ///
	IVAT[2,1] "," ///
	IVAT[3,1] "," ///
	IVAT[4,1] "," ///
	IVAT[5,1] "," ///
	IVAT[6,1] "," ///
	IVAT[7,1] "," ///
	IVAT[8,1] "," ///
	IVAT[9,1] "," ///
	IVAT[10,1] "," ///
	IVAT[11,1] "," ///
	IVAT[12,1] "," ///
	IVAT[13,1] ///
"]"

noisily di in w "CSSIMSS: [" ///
	CSS_IMSS[1,1] "," ///
	CSS_IMSS[1,2] "," ///
	CSS_IMSS[1,3] "," ///
	CSS_IMSS[2,1] "," ///
	CSS_IMSS[2,2] "," ///
	CSS_IMSS[2,3] "," ///
	CSS_IMSS[3,1] "," ///
	CSS_IMSS[3,2] "," ///
	CSS_IMSS[3,3] "," ///
	CSS_IMSS[4,1] "," ///
	CSS_IMSS[4,2] "," ///
	CSS_IMSS[4,3] "," ///
	CSS_IMSS[5,1] "," ///
	CSS_IMSS[5,2] "," ///
	CSS_IMSS[5,3] "," ///
	CSS_IMSS[6,1] "," ///
	CSS_IMSS[6,2] "," ///
	CSS_IMSS[6,3] "," ///
	CSS_IMSS[7,1] "," ///
	CSS_IMSS[7,2] "," ///
	CSS_IMSS[7,3] ///
"]"

noisily di in w "CSSISSSTE: [" ///
	CSS_ISSSTE[1,1] "," ///
	CSS_ISSSTE[1,2] "," ///
	CSS_ISSSTE[1,3] "," ///
	CSS_ISSSTE[2,1] "," ///
	CSS_ISSSTE[2,2] "," ///
	CSS_ISSSTE[2,3] "," ///
	CSS_ISSSTE[3,1] "," ///
	CSS_ISSSTE[3,2] "," ///
	CSS_ISSSTE[3,3] "," ///
	CSS_ISSSTE[4,1] "," ///
	CSS_ISSSTE[4,2] "," ///
	CSS_ISSSTE[4,3] "," ///
	CSS_ISSSTE[5,1] "," ///
	CSS_ISSSTE[5,2] "," ///
	CSS_ISSSTE[5,3] "," ///
	CSS_ISSSTE[6,1] "," ///
	CSS_ISSSTE[6,2] "," ///
	CSS_ISSSTE[6,3] "," ///
	CSS_ISSSTE[7,1] "," ///
	CSS_ISSSTE[7,2] "," ///
	CSS_ISSSTE[7,3] "," ///
	CSS_ISSSTE[8,1] "," ///
	CSS_ISSSTE[8,2] "," ///
	CSS_ISSSTE[8,3] ///
"]"

* scalar() explicito: la base en memoria al final de la corrida (FiscalGap)
* tiene una VARIABLE pibY y el nombre pelado resolvia a pibY[1] (2013,
* 1.65 billones) en vez del escalar de aniovp (v8.3.0). *
noisily di in w "PIBY: [" ///
	%20.2f scalar(pibY) ///
"]"

quietly log off output
quietly log close output
tempfile output1 output2 output3
if "`=c(os)'" == "Windows" {
	capture filefilter "${SIMROOT}/users/$pais/$id/${output}.txt" `output1', from(\r\n>) to("") replace // Windows
}
else {
	filefilter "${SIMROOT}/users/$pais/$id/${output}.txt" `output1', from(\n>) to("") replace // Mac & Linux
}
filefilter `output1' `output2', from(" ") to("") replace
filefilter `output2' `output3', from("_") to(" ") replace
filefilter `output3' "${SIMROOT}/users/$pais/$id/${output}.txt", from(".,") to("0") replace
