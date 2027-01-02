{smcl}
{* *! version 1.0 CIEP 02ene2027}{...}
{viewerjumpto "Qué contesta" "PerfilDeVida##description"}{...}
{viewerjumpto "Qué necesita la base" "PerfilDeVida##data"}{...}
{viewerjumpto "Sintaxis" "PerfilDeVida##syntax"}{...}
{viewerjumpto "Opciones" "PerfilDeVida##options"}{...}
{viewerjumpto "Ejemplos" "PerfilDeVida##examples"}{...}
{viewerjumpto "Resultados" "PerfilDeVida##results"}{...}
{viewerjumpto "Límites" "PerfilDeVida##limits"}{...}

{title:PerfilDeVida — quién recibe o paga algo, por edad, sexo y decil}

{pstd}
{bf:Centro de Investigación Económica y Presupuestaria, A.C.} {c |} {browse "https://ciep.mx":ciep.mx}{break}
Ricardo Cantú Calderón {c |} {browse "mailto:ricardocantu@ciep.mx":ricardocantu@ciep.mx}
{p_end}

{hline}

{marker description}{...}
{title:Qué contesta}

{pstd}
Toma una variable que dice cuánto recibe o paga cada persona al año: un ingreso, un impuesto, un gasto. Con ella
contesta cuatro preguntas:
{p_end}

{p 8 11 2}1. ¿Cuánto suma en el país, cuántas personas lo reciben o pagan y cuánto es por persona?{p_end}
{p 8 11 2}2. ¿Cómo se reparte entre los deciles de hogares y qué parte de su ingreso representa en cada uno?{p_end}
{p 8 11 2}3. ¿A qué edades se recibe o se paga, entre hombres y mujeres? Es el ciclo de vida.{p_end}
{p 8 11 2}4. ¿Cuánto sumaría en otros años si cada edad siguiera igual y solo cambiaran la población y la
productividad?{p_end}

{pstd}
La base que está en memoria vuelve intacta al terminar.
{p_end}

{marker data}{...}
{title:Qué necesita la base}

{pstd}Una fila por persona, con estas variables:{p_end}

{p2colset 9 30 32 2}{...}
{p2col:{it:varname}}monto anual de cada persona, en pesos del año de {cmd:aniope()}{p_end}
{p2col:{cmd:folioviv}, {cmd:foliohog}}las dos juntas identifican al hogar{p_end}
{p2col:{cmd:edad}}en años cumplidos{p_end}
{p2col:{cmd:sexo}}1 hombres, 2 mujeres{p_end}
{p2col:{cmd:decil}}decil del hogar, de 1 a 10; conviene traerlo hecho (ver Límites){p_end}
{p2col:{cmd:ingconpension}}ingreso con pensiones, para «% del ingreso»; si no está, usa {cmd:ingbrutotot}{p_end}
{p2col:{cmd:upm}, {cmd:est_dis}}solo para el error estándar; si no están, las busca en la ENIGH{p_end}
{p2colreset}{...}

{pstd}
Además necesita el peso de cada persona, que en la ENIGH es {cmd:factor}; el escalar {cmd:anioenigh}, con el año de la
encuesta; la global {cmd:id}, con la carpeta de {cmd:users/} donde guarda los resultados, y {cmd:master/Poblacion.dta},
que escribe {helpb Poblacion}. El deflactor y el PIB los toma de {helpb PIBDeflactor}.
{p_end}

{marker syntax}{...}
{title:Sintaxis}

{p 8 16 2}
{cmd:PerfilDeVida} {it:varname} [{it:if}] {cmd:[fw=}{it:peso}{cmd:]}{cmd:,} [{it:opciones}]
{p_end}

{marker options}{...}
{title:Opciones}

{phang}{opt aniope(#)} año de los pesos de {it:varname}; también es el año base de la proyección. Por omisión, el de
{cmd:aniovp()}.{p_end}
{phang}{opt aniovp(#)} año de los pesos en que salen los resultados. Por omisión, el año en curso.{p_end}
{phang}{opt boot:strap(#)} réplicas para el error estándar. Por omisión, 1: una sola pasada, sin error estándar.{p_end}
{phang}{opt cl:uster(upm|hogar|persona)} qué se sortea en cada réplica. Por omisión, {cmd:upm}: las unidades de la
muestra, dentro de su estrato.{p_end}
{phang}{opt se:ed(#)} semilla del sorteo. Por omisión, la global {cmd:seed}; si está vacía, 1111.{p_end}
{phang}{opt re:boot} vuelve a calcular. Sin ella, si ya hay resultados guardados de esa variable, los lee aunque la base
haya cambiado. {bf:Conviene ponerla siempre.}{p_end}
{phang}{opt grup:os} agrega un cuadro con el promedio por persona de hombres, de mujeres y de quienes tienen de 0 a 18,
de 19 a 64 y 65 años o más.{p_end}
{phang}{opt pob:lacion(name)} variable de {cmd:master/Poblacion.dta} con la que se proyecta. Por omisión,
{cmd:poblacion}.{p_end}
{phang}{opt nog:raphs} no dibuja. Sin ella salen dos gráficas: el ciclo de vida y la proyección.{p_end}
{phang}{opt noo:utput} con la global {cmd:output} activa, no escribe en {cmd:output.txt} las llaves INCD ni APORT. La
llave PROY sí se escribe.{p_end}

{pstd}
El título de los cuadros y de las gráficas es la etiqueta de {it:varname}. {opt title()}, {opt noisily},
{opt bandwidth()}, {opt macro()}, {opt folio()}, {opt nokernel}, {opt pobgraph} y {opt textbook} se aceptan para no
romper llamadas anteriores, pero no cambian nada.
{p_end}

{marker examples}{...}
{title:Ejemplos}

{pstd}
Con el Simulador instalado y después de una corrida de {cmd:SIM.do}, que escribe {cmd:households.dta}:
{p_end}

{pstd}{bf:1. El ingreso de los hogares, sin error estándar.} Tarda unos segundos.{p_end}

{phang2}{cmd:. global id "ejemplo"}{p_end}
{phang2}{cmd:. scalar anioenigh = 2024}{p_end}
{phang2}{cmd:. use "${SIMROOT}/master/2024/households.dta", clear}{p_end}
{phang2}{cmd:. PerfilDeVida ingbrutotot [fw=factor], aniope(2024) aniovp(2024) reboot nographs}{p_end}

{pstd}{bf:2. Las cuotas a la seguridad social de quienes pagan,} con 20 réplicas y el promedio por sexo y edad. El
{it:if} deja el promedio solo entre quienes pagan.{p_end}

{phang2}{cmd:. global id "ejemplo"}{p_end}
{phang2}{cmd:. scalar anioenigh = 2024}{p_end}
{phang2}{cmd:. use "${SIMROOT}/master/2024/households.dta", clear}{p_end}
{phang2}{cmd:. PerfilDeVida cuotasTPF if cuotasTPF != 0 [fw=factor], aniope(2024) aniovp(2024) bootstrap(20) reboot nographs grupos}{p_end}
{phang2}{cmd:. return list}{p_end}

{marker results}{...}
{title:Resultados}

{pstd}En {cmd:r()}:{p_end}

{p2colset 9 38 40 2}{...}
{p2col:{cmd:r(monto)}, {cmd:r(monto_se)}}total del país y su error estándar{p_end}
{p2col:{cmd:r(montopc)}, {cmd:r(montopc_se)}}promedio por persona que cumple el {it:if}{p_end}
{p2col:{cmd:r(pc_hombres)}, {cmd:r(pc_mujeres)}}con {cmd:grupos}, promedio por sexo{p_end}
{p2col:{cmd:r(pc_0_18)}, {cmd:r(pc_19_64)}, {cmd:r(pc_65_mas)}}con {cmd:grupos}, promedio por edad{p_end}
{p2colreset}{...}

{pstd}
Los de {cmd:grupos} traen también su error estándar, con el sufijo {cmd:_se}. Con una sola réplica, los errores
estándar quedan vacíos.
{p_end}

{pstd}
En {cmd:users/$id/bootstraps/}{it:#}{cmd:/}, donde {it:#} es el número de réplicas, quedan seis archivos:
{it:varname}{cmd:PC}, totales; {cmd:PERF}, perfil por edad y sexo; {cmd:INCI}, deciles; {cmd:CICLO}, sexo, edad y
decil; {cmd:REC}, proyección, y {cmd:PT}, los valores de la muestra completa.
{p_end}

{pstd}
Los resultados por decil quedan también en escalares: {it:varname}{cmd:I} a {it:varname}{cmd:X} y {it:varname}{cmd:Nac},
en pesos por hogar; con {cmd:dis} al inicio, el reparto; con {cmd:inc} al inicio, el porcentaje del ingreso.
{p_end}

{marker limits}{...}
{title:Límites}

{pstd}
La proyección mueve solo la población y la productividad: no supone cambios de ley ni de comportamiento. Si ninguna
persona cumple el {it:if}, el comando se detiene con error. El error estándar mide el azar de la muestra, no lo que la
encuesta deja de captar.
{p_end}

{pstd}
Si la base no trae {cmd:decil}, el comando forma los deciles con {it:varname} y lo avisa. Cuando muchas personas tienen
el mismo valor, por ejemplo cero, quedan deciles sin nadie y los rótulos del cuadro por decil no corresponden: en ese
caso no hay que usar el cuadro.
{p_end}

{pstd}
Hasta el 2 de enero de 2027, este comando se llamaba {cmd:Simulador}. Se le unió {cmd:Perfiles}, que hacía lo mismo.
{p_end}
