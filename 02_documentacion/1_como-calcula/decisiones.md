# Decisiones del Simulador Fiscal CIEP

Aprobado por Ricardo Cantú el 25 de diciembre de 2026. Al día con sus decisiones del 1 de enero de 2027.

Qué decidimos y por qué. Una fila por decisión, de la más reciente a la más antigua dentro de cada tema.

- **Quién decide:** Ricardo Cantú.
- **Cómo se agrega una:** en el mismo PR que la aplica. Si cambia una decisión anterior, la fila vieja se queda y dice cuál la reemplazó.
- **Qué no va aquí:** el detalle del cálculo está en las guías de esta carpeta, y lo que cambió en cada versión, en [`CHANGELOG.md`](../../CHANGELOG.md).
- **Clave:** el nombre del parámetro en `SIM.do` §0.8. Así se encuentra en el código.

## Cinco reglas que explican las demás

1. **Stata produce todos los números.** Ninguna cifra publicada se escribe a mano.
2. **La economía empieza y termina en la persona.** Todo ingreso, impuesto y gasto llega a alguien.
3. **Las cuentas nacionales fijan el total; la encuesta, cómo se reparte.**
4. **Lo que no se puede medir se declara.** No se esconde ni se cierra por decreto.
5. **Los datos quedan congelados.** Un cambio del INEGI entra solo cuando lo decidimos.

## Ingreso de los hogares

| Fecha | Decidimos | Por qué | Descartamos | Clave |
|---|---|---|---|---|
| 1-ene-2027 ^1 | Subir de 1.45 a 1.75 la progresividad con que se reparte lo que la encuesta no capta. El tope no cambia | Es la elasticidad que publicó Del Castillo (2023, p. 238). Acerca el reparto del ISR al de Hacienda, de 52.5 a 29.1 puntos de distancia, y la mejora se sostiene sin los registros más altos. Hacienda es la comprobación, no de donde sale el número. La fórmula es la de Del Castillo; el tope es del CIEP y él no lo usa. Sin tope, 1.75 se aleja de Hacienda | 1.45, como hasta la v8.21; 1.95, que se acerca más pero no se sostiene sin el registro más alto | `altimir_elasticidad` |
| 30-dic-2026 ^1 | Ajustar por separado la vivienda propia y las rentas cobradas: la primera, al alquiler imputado que publica el INEGI; las segundas, a lo que resta del excedente bruto de los hogares | La encuesta capta 73 % del alquiler imputado y 49 % de las rentas. Un solo factor las trataba igual | Un factor común, como hasta la v8.21 | `rentas_celda` |
| 30-dic-2026 ^1 | Calcular el ISR de las rentas sobre lo que se cobra, antes de depreciación | La ley ya deja deducir 35 % más el predial. El gasto se restaba dos veces | La renta después de depreciación, como hasta la v8.21 | — |
| 29-dic-2026 ^1 | Llevar al año el ingreso trimestral de la ENIGH multiplicándolo por 4 | La encuesta ya lo entrega en pesos por trimestre. El 4.3333 anterior es el número de semanas de un mes | 4.3333, como hasta la v8.21 | — |
| 27-dic-2026 | Mantener el tope y no reconstruir los ingresos altos con Pareto | Un solo registro pasaría de explicar 30.3 % del ahorro a 33.9 %. Con otra curva pesa menos, pero el resultado se aleja de Hacienda | Pareto con el valor que sale de Hacienda, 1.40; con 1.50 y 1.60. Sigue como investigación | `altimir_tope` |
| 26-dic-2026 | Ordenar también los quintiles estatales con pensiones | Un decil nacional y un quintil estatal deben usar el mismo ingreso | Dejarlo para la 9.0 | `ingconpension` |
| 25-dic-2026 | Mantener la progresividad en 1.45 con el tope puesto. La reemplazó la decisión del 1-ene-2027, 1.75 | Con 1.75 el ISR se parece más al de Hacienda, pero lo que falta arriba es lo que recortó el tope | 1.75 | `altimir_elasticidad` |
| 24-dic-2026 | Ordenar los deciles con el ingreso más las pensiones, incluida la del Bienestar | Una persona pensionada puede tener un nivel de vida alto. Sin su pensión caía al decil I | Ordenar solo con el ingreso antes de pensiones | `ingconpension` |
| 24-dic-2026 | Ajustar esa pensión a cuentas nacionales | Los demás ingresos ya están ajustados así. Riesgo: puede exagerar el decil X | La pensión que reporta la ENIGH | `ingconpension` |
| 24-dic-2026 | Poner un tope al ajuste de los ingresos más altos, en el percentil 99.9 | Un solo registro de la ENIGH explicaba 87 % del ahorro de los hogares | Bajar la progresividad del ajuste a 1.25 o a 1.00; tope en el percentil 99 | `altimir_tope` |
| 24-dic-2026 | Publicar el ahorro neto de los hogares, el de la cuenta por persona | Coincide con el INEGI: 5.6 % del PIB. El anterior no sumaba pensiones ni restaba impuestos | Ingreso bruto menos gasto | `AhorroNeto` |
| 8-nov-2026 | Repartir lo que la encuesta no capta con una progresividad de 1.45: a mayor ingreso, mayor ajuste. La reemplazó la decisión del 1-ene-2027, 1.75 | Es la que más acerca el ISR por rango de ingreso a los Informes Trimestrales de Hacienda | 1.00, ajuste parejo; 1.50; 1.75, la de Del Castillo | `altimir_elasticidad` |
| 8-nov-2026 | Tratar las rentas que cobran los hogares como excedente de operación | Tres evidencias coinciden: el manual del SCN, Del Castillo y la diferencia medida | Contarlas como ingreso mixto, como hasta la v8.17.1 | `rentas_celda` |
| 8-nov-2026 | Sumar al ingreso de los negocios lo que sus dueños retiran de las cuasisociedades | La encuesta los reporta juntos | Usar solo el ingreso mixto | `ing_mixto_ancla` |
| 31-oct-2026 | Sacar las pensiones del ingreso laboral | Son una transferencia. Dentro, absorbían parte del total de salarios | Dejarlas dentro, como hasta la v8.14 | `pensiones_en_yl` |
| 31-oct-2026 | Repartir intereses y dividendos según la propiedad: rentas, alquiler, negocios e ingresos financieros | La ENIGH capta menos de 1 % de ese ingreso | Repartir con lo que reporta la ENIGH | `d4_relativo` |
| 31-oct-2026 | Dejar fuera la venta de bienes | Es cambio de patrimonio, no ingreso del año | Contarla como ingreso mixto | `cap4` |
| 31-oct-2026 | Repartir los impuestos al consumo y a la producción por separado | Estaban escondidos dentro de los factores de ajuste | Dejarlos incluidos en el ingreso | — |

## Consumo, impuestos y cuotas

| Fecha | Decidimos | Por qué | Descartamos | Clave |
|---|---|---|---|---|
| 1-ene-2027 ^1 | Calcular cada tasa efectiva como impuesto en pesos entre base en pesos | El impuesto se medía en % del PIB de los Criterios Generales de Política Económica y la base, en % del PIB de las cuentas nacionales. Con los datos de hoy, las tasas salían cerca de 1.8 % más altas | Dividir los dos porcentajes, como hasta la v8.21 | — |
| 31-dic-2026 ^1 | Repartir lo que se recauda del IEPS de cada producto entre quienes lo compran | El IEPS sirve aquí para estimar quién lo paga. Cada producto debe pesar lo que recauda, no lo que capta la encuesta | Un solo total, según el IEPS de ley de cada persona, como hasta la v8.21 | `ieps_relativo` |
| 1-ene-2027 ^1 | En el cuadro de las cuotas, «Otros regímenes» es lo que queda de las contribuciones de los patrones, D.121, sin las del IMSS ni las del ISSSTE. Ya no resta los programas de seguridad social del ramo 19 | Esos programas son gasto del gobierno, no contribuciones: no están en la cifra de la que se restaban | Restar cuatro de esos programas, 0.569 % del PIB en 2024, como hasta la v8.21 | — |
| 1-ene-2027 ^1 | Comparar cada cuota con lo que de verdad mide. Federación, en dos renglones: seguros del IMSS y retiro del IMSS. ISSSTE, contra todo lo que recibe de las dependencias y demás patrones. Independientes, sin cifra observada | A la Federación le faltaban los programas de retiro y le sobraban dos que no son del IMSS que calcula el modelo, el ISSSTE también recibe de patrones que no están en el Presupuesto, y las contribuciones imputadas del INEGI no son cuotas de independientes | Comparar el ISSSTE solo con lo que pagan las dependencias, como se decidió el 30 de diciembre | — |
| 30-dic-2026 ^1 | Quitar del formulario del sitio la informalidad de personas morales | El impuesto es de sociedades y el modelo no les asigna informalidad | Dejar el campo, con 66.53 escrito a mano | — |
| 30-dic-2026 ^1 | Calcular las cuotas del IMSS sobre el sueldo bruto, con aguinaldo, primas y comisiones. El ISSSTE no cambia: falta el sueldo básico | La ley cobra sobre el salario completo, antes de descontar el ISR y las cuotas | El sueldo que la persona recibe, como hasta la v8.21 | — |
| 1-ene-2027 ^1 | Llevar el IVA a cuentas nacionales con un factor por rubro: rubros reclasificados, servicios financieros aparte, sin lo que no es consumo y la comida preparada en Alimentos | El consumo ya usa factores por rubro y el IVA debe partir de la misma base | El factor promedio, o la comida preparada en Restaurantes | — |
| 1-ene-2027 ^1 | En el Sankey de la economía, las otras transferencias de las sociedades van netas de lo que reciben | Sumar solo lo que pagan hacía salir del nodo más de lo que entra | El pago bruto | — |
| 1-ene-2027 ^1 | En el formulario, «hasta 4 UMA» en la cuota social y «promedio» en las cinco casillas que no son una tasa única | La ley cobra según el salario de cada persona | Dejar las casillas sin aviso | — |
| 1-ene-2027 ^1 | Sacar el gas LP del reparto del IEPS petrolero. Lo recaudado de combustibles fósiles se reparte entre quienes compran gasolinas, diésel y gas LP, según los litros de cada uno por su cuota | La ley lo grava como combustible fósil, no como gasolina, y fija una cuota por litro distinta para cada combustible | Dejarlo solo en el petrolero; repartir según el gasto | — |
| 31-dic-2026 ^1 | Cobrar IVA a restaurantes, bebidas distintas de la leche, alcohol y tabaco | La ley los grava y el modelo los tenía a tasa cero | Dejarlos y documentarlo | — |
| 31-dic-2026 ^1 | Cobrar IEPS a galletas dulces, cereales de caja y panadería empaquetada. A granel, por confirmar | La ley grava los alimentos calóricos a base de cereales | Gravarlo todo, o nada | — |
| 31-dic-2026 ^1 | Usar el sueldo bruto también en las cuotas de Pemex, otras instituciones e independientes | El modelo los calcula con las tasas del IMSS: la base debe ser la misma | Dejarlos con el sueldo que reciben | — |
| 31-dic-2026 ^1 | Actualizar todas las cuentas nacionales a la edición de diciembre de 2026 del INEGI | El alquiler imputado y las cuentas por sector deben ser de la misma edición | Seguir con la consulta del 8-nov-2026 | — |
| 30-dic-2026 ^1 | Calcular la tasa del IEPS sobre el precio del productor | El impuesto se causa antes del margen de la tienda | El valor agregado del fabricante, como hasta la v8.21 | — |
| 30-dic-2026 ^1 | Comparar las cuotas del IMSS con las obrero-patronales de la Ley de Ingresos, sin retiro ni vivienda, y las del ISSSTE solo con lo que pagan las dependencias, sin el subsidio a las tarifas eléctricas. Lo del ISSSTE cambió el 1 de enero de 2027 | Cada cuota se compara con la cifra observada que mide lo mismo | — | — |
| 30-dic-2026 ^1 | Calcular las aportaciones al ISSSTE dentro del gasto: gasto bruto, sin las transferencias al IMSS y al ISSSTE, menos el gasto neto que publica Hacienda | No hay una serie oficial directa. La resta cuadra al decimal con lo que Hacienda descuenta | Una tabla escrita a mano, como hasta la v8.21 | — |
| 28-dic-2026 ^1 | Aplicar las leyes del ISR, del IVA, del IEPS y de seguridad social como están escritas, y corregir cada error de lectura | El cálculo de ley es la base para medir quién paga | Compensar los errores con un factor | — |
| 28-dic-2026 ^1 | Medir en UMA las exenciones y los topes que la ley fija en UMA, y con salario mínimo solo lo que la ley fija así | En la encuesta de 2024 se usaba el salario mínimo, 248.93 pesos, en lugar de la UMA, 108.57 | — | — |
| 28-dic-2026 ^1 | Usar dos leyes: la del año de la encuesta para recuperar el ingreso antes de impuestos, y la del año del Paquete para simular | El ingreso que reporta la encuesta ya pagó el impuesto de su año | Una sola ley para los dos pasos | — |
| 28-dic-2026 ^1 | Para simular, llevar de 2024 a 2027 el salario base, las exenciones, las deducciones, los topes y las cuotas con inflación y productividad | El ingreso ya está en pesos del Paquete. Lo que se le resta debe estar en los mismos pesos | — | — |
| 28-dic-2026 ^1 | Que el sitio, sin mover nada, dé la cifra de Hacienda, con una regla de tres automática | Quien simula parte de la cifra oficial y ve solo el efecto de su cambio | Cocientes escritos a mano | — |
| 7-nov-2026 | Ajustar el consumo al de los hogares residentes | Las instituciones sin fines de lucro no son hogares | El consumo privado total | `consumo_ancla` |
| 7-nov-2026 | Contar los regalos en quien los recibe | Las cuentas nacionales cuentan el consumo una sola vez | Contarlos en quien los da | — |
| 7-nov-2026 | Sacar los pagos de tarjeta del consumo | Son un movimiento financiero, como un préstamo | Contarlos como gasto | — |
| 7-nov-2026 | Repartir el ISR de las empresas entre sus dueños | El impuesto sigue a la propiedad | — | `isrpm_incidencia` |
| 7-nov-2026 | Ajustar el ISR de las personas físicas a los Informes Trimestrales de Hacienda, por rango de ingreso | Son declaraciones observadas | Repartirlo solo con la ENIGH | `obligacion_isrpf_ancla` |
| 7-nov-2026 | Tomar el número de trabajadores formales del IMSS y el ISSSTE | Es un total observado: 25.5 millones | Deducirlo de la recaudación | `ancla_formales` |
| 7-nov-2026 | No publicar una cifra de evasión | La diferencia que queda mezcla evasión con ingresos que la encuesta no capta | Llamarla evasión | FLAG 27 |

## La economía completa

| Fecha | Decidimos | Por qué | Descartamos | Clave |
|---|---|---|---|---|
| 25-dic-2026 | Repartir por igual entre todos el ahorro de las instituciones sin fines de lucro | Es poco, 0.2 % del PIB, y así el ahorro de las personas suma el del país | Dejarlo sin asignar | `isflsh_regla` |
| 7-nov-2026 | Asignar a las personas lo que las empresas retienen, según la propiedad | La economía empieza y termina en la persona | Dejarlo solo en las empresas | `retenido_a_personas` |
| 7-nov-2026 | Repartir el déficit público por igual entre todas las personas | Repartirlo según impuestos supone saber quién pagará mañana | Repartirlo según lo que cada quien paga | `deficit_a_personas` |
| 7-nov-2026 | Partir del ingreso nacional disponible | Es lo que el país tiene para consumir y ahorrar | El ingreso nacional | `hub` |

## Datos, código y operación

| Fecha | Decidimos | Por qué | Descartamos | Clave |
|---|---|---|---|---|
| 30-dic-2026 ^1 | Dejar en este repositorio solo lo que sirve para usar el Simulador o adaptarlo a otro país | Es software abierto; lo demás distrae a quien llega de fuera | Guardar aquí también páginas antiguas, programas sin uso y operación interna | — |
| 30-dic-2026 ^1 | Juntar los comandos `Simulador` y `Perfiles` en `PerfilDeVida` | Hacían lo mismo, y «Simulador» es el nombre de todo el proyecto | Dejar los dos; `PerfilFiscal` | — |
| 30-dic-2026 | Leer las cuentas generacionales en los recién nacidos y en quienes nacerán después | No hay datos de lo que una persona de 60 años pagó o recibió antes: su cuenta es solo lo que le resta | Comparar todas las edades como si fueran vidas completas | — |
| 29-dic-2026 ^1 | Tomar de los Criterios Generales de Política Económica los supuestos económicos y de deuda, en un solo archivo con su fuente | Estaban copiados en varios programas y no siempre coincidían | Escribirlos en cada programa | — |
| 29-dic-2026 ^1 | Sumar los derechos al balance fiscal de Pemex, y calcularlo solo en los años ya observados | Son lo que Pemex paga por extraer; sin ellos el balance se subestima | Suponer los derechos de 2026 y 2027 | — |
| 29-dic-2026 ^1 | Contar como apoyo a Pemex los 160,731 millones de pesos de 2016 | Así los reportó Hacienda. La mayor parte fue para pensiones | Excluirlos | — |
| 28-dic-2026 | Publicar el ahorro por sexo, con su advertencia | Depende más del ajuste que de los datos, y conviene decirlo | Retirarlo | — |
| 28-dic-2026 | Repartir la salud pública entre quienes usaron cada institución, desde la v8.21.0 | El gasto de bolsillo no dice quién recibe atención pública | El gasto de bolsillo, como hasta la v8.20; la afiliación | `salud_reparto` |
| 25-dic-2026 | Leer las encuestas de 2014, 2018, 2020 y 2022 con el catálogo de 2016 | Tiene las mismas claves y cruza 100 % de los registros de gasto | El catálogo de 2024 | FLAG 47 |
| 25-dic-2026 | Ordenar governance en cuatro preguntas: método, decisiones, operación e historia | Los nombres decían en qué sesión nació cada documento, no de qué trata | Mover y archivar sin cambiar la estructura | — |
| 8-nov-2026 | `SIM.do` es el único panel de control | Un segundo archivo de configuración dividía los parámetros | `config-local.do` | — |
| 7-nov-2026 | Ningún agente cambia el clon de Dropbox de Ricardo | Es su espacio de trabajo | Sincronizarlo en cada versión | — |
| 1-nov-2026 | Borrar lo que nadie cita; archivar solo lo que un documento vigente usa | Git conserva la historia | No borrar nada | — |
| 30-oct-2026 | Congelar las series del INEGI con su fecha y su huella | Un cambio del INEGI no debe mover resultados sin aviso | Descargar en vivo en cada corrida, como se decidió el 15-oct-2026 | — |

## En curso

Decidido, pero aún no está en la versión publicada, o todavía abierto.

- **Orden de versiones** (30-dic-2026). La v8.21.0, con el reparto de salud, ya está publicada. Sigue la última de la serie 8, en febrero de 2027: leyes corregidas, Paquete aprobado y documentación para quien llega de fuera. Después, la 9.0: entidades federativas, empezando por Nuevo León.
- **Lo marcado con ^1** en las tablas ya está decidido y entra en la versión de febrero.
- **Salud pública: publicada en la v8.21.0.** Se reparte entre quienes usaron cada institución, con un peso por edad y sexo de los registros administrativos. Descartamos el gasto de bolsillo y la afiliación, que casi reproduce la población. Los detalles:
  - La proyección usa el mismo reparto.
  - El INSABI de 2020 y 2022 se suma a Secretaría de Salud e IMSS-Bienestar.
  - Para el ISSSTE se usa la proporción de consultas del IMSS.
  - «Sin seguridad social» excluye a los afiliados a IMSS, ISSSTE, ISSSTE estatal, Pemex, Defensa, Marina y «otros».
- **Nombres de ramo en `GastoPC.ado`** (27-dic-2026). Se corrigen antes de publicar la v8.20.0. Hoy dejan vacías, sin avisar, las series por institución de salud, pensiones y energía.
- **Tipo `double`** (27-dic-2026). Ninguna corrida debe depender de `profile.do`. Con `float`, algunas cifras cambian hasta en 5 por cada 10,000.
- **Cuentas generacionales, después de febrero.** Falta decidir la tasa de descuento y cómo calcular a quienes todavía no nacen.

## Parámetros firmados que no aparecen arriba

Son decisiones de contabilidad: dicen en qué cuenta va cada partida. El valor es el que usa el código por omisión.

| Clave | Valor | Qué hace | Firma |
|---|---|---|---|
| `yk_ancla` | `b2n_b3n_d4` | El ingreso de capital suma vivienda y rentas, un tercio de los negocios, y la renta de la propiedad | CUAD-0 |
| `ing_mixto_depurado` | `transf_negocios` | Deja fuera del ingreso de los negocios las transferencias, las remesas y los ingresos financieros | CUAD-0 |
| `alq_en_capital` | `off` | El alquiler imputado se cuenta una sola vez, como vivienda propia | CUAD-0 |
| `suborrow` | `off` | No suma otra vez los salarios del exterior, que ya vienen en el total del INEGI | CUAD-0 |
| `oye_en_hub` | `off` | Los ingresos de organismos y empresas públicas no se reparten a las personas | CUAD-0 |
| `cuotas_d614` | `neto` | Descuenta los rendimientos que las Afores acreditan a los hogares, que ellos no reciben en efectivo | CUAD-0 |
| `consumo_precios` | `comprador` | Mide el consumo a los precios que se pagan, con impuestos | CUAD-1 |
| `cuotas_por_sector` | `on` | Separa las cuotas según quién las cobra: gobierno, Afores, empresas o instituciones | CUAD-1 |
| `isr_personas_ancla` | `d51_s14` | Ajusta el ISR de las personas al que registra el INEGI para los hogares | CUAD-1 |
| `isras_share` | `acotado` | Impide que la parte salarial del ISR sea menor que cero o mayor que el total | CUAD-1 |
| `informalidad` | `corte` | Identifica a los formales con un corte que da el número observado de trabajadores | CUAD-1 |
| `iepsnp_macro` | `divsim` | Toma el IEPS no petrolero de la Ley de Ingresos | CUAD-1 |
| `ieps_relativo` | `micro` | Reparte el IEPS según lo que cada quien consume de cada producto. La reemplazó la decisión del 31-dic-2026, `producto` | CUAD-1 |
| `circuito_d442` | `neto` | Muestra ya descontados los rendimientos de los fondos de pensión | CUAD-2 |
| `vintage_nodo` | `si` | Muestra la diferencia entre dos publicaciones del INEGI en lugar de esconderla | CUAD-2 |
| `bruto_neto` | `neto` | Descuenta el desgaste de maquinaria, edificios y equipo | CUAD-2 |
| `financiamiento` | `un_nodo_4` | Junta en una sola partida lo que se cubre con deuda o con venta de activos | CUAD-2 |
| `discrepancia_gasto` | `fuera` | Deja fuera la discrepancia estadística del gasto, que no es ingreso ni consumo | CUAD-2 |
| `inter_hogar` | `balance` | Iguala el dinero que los hogares dicen dar con el que dicen recibir | CUAD-2 |

## Dónde está cada firma

| Clave anterior | Trata de | Firma |
|---|---|---|
| CUAD-0 | Ingreso de los hogares | 31-oct-2026. La política de datos del INEGI, 30-oct-2026 |
| CUAD-1 | Consumo, impuestos y cuotas | 7-nov-2026 |
| CUAD-2 | La economía completa | 7-nov-2026 |
| CUAD-3 | Rentas, negocios e ingresos altos | 8-nov-2026, comentario en el PR #71 |

El código sigue citando estas claves. La tabla las traduce.

**Firma de CUAD-3, textual** ([comentario en el PR #71](https://github.com/rcantuc/SimuladorCIEP/pull/71#issuecomment-6731894072)):

> Firmo CUAD-3 §4.0: rentas_celda = b2n (cierra FLAG 18); ing_mixto_ancla = b3n_d422; altimir_elasticidad = 1.45 (ε* calibrado al ITAN 4T 2024, meseta 1.35–1.50; aplica igual a D.1 y B.3n); estadístico L1 sobre 9 rangos; FLAG 27 abierto y declarado (−212.3 bn, no se publica evasión); FLAG 45 D.59 declarado. Pendiente para la sesión del ritual: sustituir la transcripción de CEPAL-delCastillo-2023-lecciones.md por el original. — Ricardo Cantú, 2026-11-08

El texto completo de las demás firmas sigue en §4.0 de cada memo y en `CUAD-1-2-firma.md`.
