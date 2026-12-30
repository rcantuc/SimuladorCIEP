*****************************************************************
***                                                           ***
***    Tarifa del ISR y tabla del subsidio para el empleo     ***
***    Parámetros por omisión del submódulo ISR del sitio     ***
***                                                           ***
*****************************************************************
**
** Qué hace: define las matrices ISR y SE con los parámetros por omisión del submódulo ISR: la tarifa anual del ISR de personas
**   físicas y la tabla del subsidio para el empleo. Es el único lugar donde se escriben.
** Qué significan los valores:
**   ISR  un renglón por tramo de la tarifa. Columnas: límite inferior y límite superior del ingreso anual, en pesos; cuota fija,
**        en pesos; tasa sobre lo que excede al límite inferior, en por ciento.
**   SE   un renglón por tramo de la tabla. Columnas: límite inferior y límite superior del ingreso anual, en pesos; subsidio
**        anual, en pesos. Los límites y el subsidio son doce veces los mensuales.
** Por qué se eligieron: la tarifa es la del Anexo 8 de la Resolución Miscelánea Fiscal para 2026 (artículo 152 de la Ley del ISR),
**   la vigente el 29-dic-2026. POR CONFIRMAR contra el Anexo 8 de 2027, que al 26-dic-2026 no se había publicado. La tabla del
**   subsidio es la que el simulador ya traía, del Anexo 8 de la Resolución Miscelánea Fiscal para 2025; aquí no se revisó.
** Cuándo cambió y quién lo aprobó: 29-dic-2026. La tarifa pasó de la de 2025 a la de 2026 y dejó de escribirse dos veces: estaba
**   en SIM.do §4.2 y en Web.Stata.do §3.1.2. Método aprobado por Ricardo Cantú el 28-dic-2026.
** Dónde se usa: SIM.do §4.2, que con estos valores calcula los cocientes de master/isr-cocientes.do, y Web.Stata.do §3.1.2, que
**   después pone en la columna de tasas y en la de subsidios lo que la persona escribió en el formulario. Las tasas por omisión
**   del formulario están además en index.php e index-en.php: prueba-web-batch.sh --regla-de-tres falla si difieren de estas.
**   ISR_Mod.do vuelve a calcular los límites inferiores y las cuotas fijas con los límites superiores y las tasas.

*             INFERIOR		SUPERIOR	CF		TASA
matrix ISR =  (0.01,		10135.11,	0.00,		1.92	\	/// 1
		10135.11+.01,	86022.11,	194.59,		6.40	\	/// 2
		86022.11+.01,	151176.19,	5051.37,	10.88	\	/// 3
		151176.19+.01,	175735.66,	12140.13,	16.00	\	/// 4
		175735.66+.01,	210403.69,	16069.64,	17.92	\	/// 5
		210403.69+.01,	424353.97,	22282.14,	21.36	\	/// 6
		424353.97+.01,	668840.14,	67981.92,	23.52	\	/// 7
		668840.14+.01,	1276925.98,	125485.07,	30.00	\	/// 8
		1276925.98+.01,	1702567.97,	307910.81,	32.00	\	/// 9
		1702567.97+.01,	5107703.92,	444116.23,	34.00	\	/// 10
		5107703.92+.01,	1E+12,		1601862.46,	35.00)		//  11

*             INFERIOR		SUPERIOR	SUBSIDIO
matrix	SE =  (0.01,		1768.96*12,	407.02*12	\	/// 1
		1768.96*12+.01,	2653.38*12,	406.83*12	\	/// 2
		2653.38*12+.01,	3472.84*12,	406.62*12	\	/// 3
		3472.84*12+.01,	3537.87*12,	392.77*12	\	/// 4
		3537.87*12+.01,	4446.15*12,	382.46*12	\	/// 5
		4446.15*12+.01,	4717.18*12,	354.23*12	\	/// 6
		4717.18*12+.01,	5335.42*12,	324.87*12	\	/// 7
		5335.42*12+.01,	6224.67*12,	294.63*12	\	/// 8
		6224.67*12+.01,	7113.90*12,	253.54*12	\	/// 9
		7113.90*12+.01,	7382.33*12,	217.61*12	\	/// 10
		7382.33*12+.01,	1E+12,		0)			//  11
