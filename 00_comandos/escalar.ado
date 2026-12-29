*! version 1.2.0  Registrador central de escalares para scalarlatex (v8.0.13)
*
* CONTRATO (governance, v8.0.13): todo lo que alimenta el libro pasa por
* escalar. scalarlatex compara los sin-registrar contra el baseline
* auditado 05_scripts/pruebas/fixtures/scalarlatex-baseline.txt (228 en v8.0.13, ver
* CHANGELOG); nombres NUEVOS respecto al baseline se reportan en rojo:
* drift real (typo scalar/escalar o scalar sin migrar), no ruido.
* Ver 03_help/PROGRAMAS_AUXILIARES.md par.16.
*
* Sintaxis:   escalar <tipo> <nombre> = <expresion>
*
*   <tipo>    pctpib    % del PIB                 -> %7.3fc  al exportar
*             pct       % de un total / tasas     -> %7.1fc
*             mxn       pesos (se exporta /1e6)   -> %12.1fc
*             mxnpc     pesos per capita          -> %10.0fc
*             personas  conteos de poblacion      -> %15.0fc
*             anio      anios                     -> %4.0f
*             custom(%fmt)  EXCEPCION documentada, no puerta trasera:
*                           solo cuando el valor de verdad no cabe en el
*                           catalogo; comentar el porque en el call site.
*
* Guarda el escalar NUMERICO con precision completa (scalar <nombre> = <exp>;
* los computos aguas abajo lo usan directo, jamas releen strings) y registra
* nombre:tipo en la global $scalarlatex_reg — metadato EN MEMORIA, paralelo a
* los escalares, con su mismo ciclo de vida (clear all / macro drop _all borran
* ambos a la par). El registro es GLOBAL-ACUMULADO por contrato (ver
* 02_documentacion/3_como-modificarlo/como-esta-hecho.md): el libro consume escalares de un
* modulo desde el .tex de otro. El formato se aplica UNA sola vez, en
* scalarlatex, al escribir el .tex.
*
* Re-registro del mismo nombre: gana el ULTIMO tipo (last wins) — re-correr un
* modulo actualiza valor y tipo sin limpiar. Desde v1.2.0 el nombre no se repite
* en el registro: antes se apendizaba, y una sesion que recorre varios anios
* (Graphs_PC.do) pasaba el maximo de Stata para una macro (r(920)).

program define escalar
	version 14

	gettoken tipo 0 : 0, parse(" ")
	local fmt ""
	if regexm(`"`tipo'"', "^custom\((%.+)\)$") {
		local fmt = regexs(1)
		local tipo "custom"
	}
	else if !inlist("`tipo'", "pctpib", "pct", "mxn", "mxnpc", "personas", "anio") {
		di as err `"escalar: tipo invalido "`tipo'". Catalogo: pctpib pct mxn mxnpc personas anio custom(%fmt)"'
		exit 198
	}

	gettoken name 0 : 0, parse(" =")
	confirm name `name'
	gettoken eq 0 : 0, parse(" =")
	if `"`eq'"' != "=" {
		di as err "escalar: falta el signo = (sintaxis: escalar <tipo> <nombre> = <expresion>)"
		exit 198
	}

	* Valor numerico de precision completa: esta es la fuente para computos
	scalar `name' = `0'

	* Metadato nombre:tipo (custom lleva su formato: nombre:custom:%fmt). Un nombre ya registrado no se repite: si vuelve con otro
	* tipo o formato, el nuevo reemplaza al anterior en su lugar (last wins, sin mover el orden de primera aparicion) *
	local ent = cond("`tipo'" == "custom", "`name':custom:`fmt'", "`name':`tipo'")
	local reg `"$scalarlatex_reg "'
	if strpos(`"`reg'"', " `ent' ") exit
	local p = strpos(`"`reg'"', " `name':")
	if `p' == 0 global scalarlatex_reg "$scalarlatex_reg `ent'"
	else {
		local resto = substr(`"`reg'"', `p' + 1, .)
		global scalarlatex_reg = substr(`"`reg'"', 1, `p') + "`ent'" + substr(`"`resto'"', strpos(`"`resto'"', " "), strlen(`"`resto'"') - strpos(`"`resto'"', " "))
	}
end
