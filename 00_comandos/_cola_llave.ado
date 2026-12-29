*! _cola_llave v1.0 — llave de la ENIGH de los registros que ColaPareto.ado parte en varios
*
* Sintaxis:  _cola_llave enigh | partida
* ColaPareto.ado parte un hogar en piezas y les pone foliohog = "<foliohog de la ENIGH>c<pieza>". Los archivos crudos de la ENIGH y las bases de
* gasto no conocen esas piezas. Antes de cruzarlos:
*   _cola_llave enigh      deja en foliohog la llave de la ENIGH y guarda la de la pieza en foliohog_cola; r(cruce) = "m:1"
*   merge `r(cruce)' folioviv foliohog numren using …
*   _cola_llave partida    regresa la llave de la pieza
* Sin registros partidos (cola_pareto = off) no toca nada y r(cruce) = "1:1".
program define _cola_llave, rclass
	version 17.0
	args accion
	if !inlist("`accion'", "enigh", "partida") {
		noisily _log aviso, tipo(IMPORTANTE) texto(`"_cola_llave: "`accion'" no es enigh | partida"') ref("_cola_llave.ado") rojo
		exit 198
	}
	if "`accion'" == "partida" {
		capture confirm variable foliohog_cola
		if _rc == 0 {
			drop foliohog
			rename foliohog_cola foliohog
		}
		exit
	}
	quietly count if strpos(foliohog, "c")
	if r(N) == 0 {
		return local cruce "1:1"
		exit
	}
	rename foliohog foliohog_cola
	quietly g foliohog = cond(strpos(foliohog_cola, "c"), substr(foliohog_cola, 1, strpos(foliohog_cola, "c") - 1), foliohog_cola)
	return local cruce "m:1"
end
