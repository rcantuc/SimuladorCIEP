{smcl}
{* *! version 1.0 CIEP 24dic2026}{...}
{viewerjumpto "Descripción" "PensionNTA##description"}{...}
{viewerjumpto "Sintaxis" "PensionNTA##syntax"}{...}
{viewerjumpto "Opciones" "PensionNTA##options"}{...}
{viewerjumpto "Resultados" "PensionNTA##results"}{...}

{title:PensionNTA — pensiones y programas por persona, ajustados a cuentas nacionales}

{pstd}
{bf:Centro de Investigación Económica y Presupuestaria, A.C.} {c |} {browse "https://ciep.mx":ciep.mx}{break}
Ricardo Cantú Calderón {c |} {browse "mailto:ricardocantu@ciep.mx":ricardocantu@ciep.mx}
{p_end}

{hline}

{marker description}{...}
{title:Descripción}

{pstd}
{cmd:PensionNTA} crea, para cada persona de la base en memoria, el τ⁺ público en efectivo de la cuenta NTA:
{bf:TpubPens} (pensiones contributivas), {bf:TpubPAM} (Pensión del Bienestar) y {bf:TpubProg} (becas y programas).
Es la regla de {cmd:NTA.do} §4.7 en un solo lugar: la usan {cmd:NTA.do}, {cmd:Households.do} §12 (el ingreso que
ordena los deciles, {it:ingconpension} = ingbrutotot + TpubPens + TpubPAM) y {cmd:DecilPrevio.do}.
{p_end}

{pstd}
Pensiones y Pensión del Bienestar se reparten con el monto del PEF del año (∝ {it:ing_jubila} de los jubilados y
∝ {it:ing_PAM}); los programas son {it:ing_benef} más las claves P101-P103 y P106-P108 de la ENIGH. Con el ancla
activa, los tres se multiplican por un factor común para sumar D.62 + D.759 del sector hogares (escalar
{it:TauPubS14} de {cmd:SCN}).
{p_end}

{marker syntax}{...}
{title:Sintaxis}

{p 8 16 2}
{cmd:PensionNTA}{cmd:,} {opt anio(#)} [{opt pensiones(#)} {opt penbienestar(#)} {opt taupub(#)} {opt taucash(PEF|ENIGH)}
{opt anclatau(on|off)} {opt prog(varname)}]
{p_end}

{marker options}{...}
{title:Opciones}

{phang}{opt anio(#)} año de la ENIGH (y del PEF y el SCN que se leen).{p_end}
{phang}{opt pensiones(#)}, {opt penbienestar(#)}, {opt taupub(#)} montos del año; los que no se dan se cargan con
{cmd:PEF} y {cmd:SCN} sin cambiar los datos, los escalares, las matrices ni los globals de la sesión.{p_end}
{phang}{opt taucash()} PEF (default, o {cmd:$nta_tauCash}) | ENIGH (observadas).{p_end}
{phang}{opt anclatau()} on (default, o {cmd:$nta_anclaTau}) | off.{p_end}
{phang}{opt prog(varname)} programas no leídos por Households.do ya en memoria; si no se da, se leen de
raw/ENIGH/<anio>/ingresos.dta.{p_end}

{marker results}{...}
{title:Resultados}

{pstd}
Variables TpubPens, TpubPAM y TpubProg. En {cmd:r()}: {cmd:r(fTau)}, {cmd:r(TpubEf_pre)}, {cmd:r(Pensiones)},
{cmd:r(PenBienestar)}, {cmd:r(TauPubS14)} y {cmd:r(anclaTau)}.
{p_end}
