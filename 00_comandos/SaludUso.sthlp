{smcl}
{* *! version 1.0 CIEP 26dic2026}{...}
{viewerjumpto "Descripción" "SaludUso##description"}{...}
{viewerjumpto "Sintaxis" "SaludUso##syntax"}{...}
{viewerjumpto "Opciones" "SaludUso##options"}{...}
{viewerjumpto "Resultados" "SaludUso##results"}{...}
{viewerjumpto "Decisiones" "SaludUso##decisions"}{...}
{viewerjumpto "Límites" "SaludUso##limits"}{...}

{title:SaludUso — peso de cada persona en el gasto público en salud, según dónde se atendió}

{pstd}
{bf:Centro de Investigación Económica y Presupuestaria, A.C.} {c |} {browse "https://ciep.mx":ciep.mx}{break}
Ricardo Cantú Calderón {c |} {browse "mailto:ricardocantu@ciep.mx":ricardocantu@ciep.mx}
{p_end}

{hline}

{marker description}{...}
{title:Descripción}

{pstd}
{cmd:SaludUso} crea, para cada persona de la base en memoria, su peso en el gasto público en salud de cada
institución: {bf:uso_imss}, {bf:uso_issste}, {bf:uso_ssa} (Secretaría de Salud e IMSS-Bienestar) y {bf:uso_pemdef}
(Pemex, Defensa y Marina). Cada peso, multiplicado por {it:factor}, suma 1. Es la regla
{cmd:salud_reparto = uso} de {cmd:SIM.do} §0.8, el valor por omisión desde el 28-dic-2026; la usan {cmd:GastoPC},
{cmd:NTA.do} §4.5 y {cmd:PerfilesSim.do} §5, que alimenta la proyección de {cmd:FiscalGap}.
{p_end}

{pstd}
Los registros administrativos de 2024 (días de hospital y consultas) dicen cuánto va a cada edad y sexo. La ENIGH
dice quién: dentro de cada grupo, el monto se reparte por igual entre quienes se atendieron en la institución en
los últimos 12 meses. Quien no se atendió en una institución pública recibe cero.
{p_end}

{marker syntax}{...}
{title:Sintaxis}

{p 8 16 2}
{cmd:SaludUso}{cmd:,} {opt anio(#)} [{opt h(#)} {opt minreg(#)}]
{p_end}

{marker options}{...}
{title:Opciones}

{phang}{opt anio(#)} año de la ENIGH.{p_end}
{phang}{opt h(#)} parte del costo que es de hospital, entre 0 y 1. Si no se da, se usa {cmd:$salud_h}; si está
vacía, se calcula con los días, las consultas y los costos unitarios del IMSS.{p_end}
{phang}{opt minreg(#)} registros mínimos por grupo de edad y sexo (100). Los grupos con menos se unen al
vecino.{p_end}

{marker results}{...}
{title:Resultados}

{pstd}
En {cmd:r()}: {cmd:r(h)}, {cmd:r(h_issste)} (la que saldría con los datos del ISSSTE, informativa) y
{cmd:r(celdas)}, con registros, usuarios, afiliados, días, consultas, perfil y peso por institución, sexo y edad.
{p_end}

{marker decisions}{...}
{title:Decisiones}

{phang}{bf:Valor por omisión.} Desde el 28-dic-2026, {cmd:salud_reparto} vale {cmd:uso} si no se indica otra cosa
(decisión de Ricardo Cantú). {cmd:bolsillo}, el reparto según el gasto de bolsillo en salud, sigue como opción. La
banda de encuestas de las entidades se hace con el mismo valor: {cmd:vintage-aportaciones.do} lo lee de
{cmd:SIM.do} §0.8.{p_end}
{phang}{bf:INSABI.} En las ENIGH 2020 y 2022, quien se atendió en el INSABI ({it:servmed_12}) cuenta en Secretaría de
Salud e IMSS-Bienestar. Si la encuesta no trae esa clave, no se usa.{p_end}
{phang}{bf:Parte de hospital del ISSSTE.} Se usa la {it:h} del IMSS, 0.4004, como en todas las instituciones. Con los
días y consultas del ISSSTE saldría 0.4195; no se usa porque el ISSSTE no publica consultas por tipo.{p_end}
{phang}{bf:Sin seguridad social.} Es quien no está afiliado al IMSS, ISSSTE, ISSSTE estatal, Pemex, Defensa, Marina
ni a «otros». Con esa población se estiman las consultas de Secretaría de Salud e IMSS-Bienestar.{p_end}

{marker limits}{...}
{title:Límites}

{pstd}
Solo el ISSSTE publica consultas por edad y sexo; para las demás instituciones se usan sus consultas por afiliado
y los afiliados propios. {it:servmed_7} incluye al DIF y a otros servicios públicos. La ENIGH pregunta por el
último problema de salud, no por todas las atenciones del año.
{p_end}
