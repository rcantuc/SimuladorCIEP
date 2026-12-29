# Decisiones del Simulador Fiscal CIEP

Aprobado por Ricardo Cantú el 25 de diciembre de 2026. Al día con sus decisiones del 27 de diciembre.

Qué decidimos y por qué. Una fila por decisión, de la más reciente a la más antigua dentro de cada tema.

- **Quién decide:** Ricardo Cantú.
- **Cómo se agrega una:** en el mismo PR que la aplica. Si cambia una decisión anterior, la fila vieja se queda y dice cuál la reemplazó.
- **Qué no va aquí:** el detalle del cálculo está en `1_metodologia/`, y lo que cambió en cada versión, en `../CHANGELOG.md`.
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
| 27-dic-2026 | Mantener el tope y no reconstruir los ingresos altos con Pareto | Un solo registro pasaría de explicar 30.3 % del ahorro a 33.9 %. Con otra curva pesa menos, pero el resultado se aleja de Hacienda | Pareto con el valor que sale de Hacienda, 1.40; con 1.50 y 1.60. Sigue como investigación | `altimir_tope` |
| 26-dic-2026 | Ordenar también los quintiles estatales con pensiones | Un decil nacional y un quintil estatal deben usar el mismo ingreso | Dejarlo para la 9.0 | `ingconpension` |
| 25-dic-2026 | Mantener la progresividad en 1.45 con el tope puesto | Con 1.75 el ISR se parece más al de Hacienda, pero lo que falta arriba es lo que recortó el tope | 1.75 | `altimir_elasticidad` |
| 24-dic-2026 | Ordenar los deciles con el ingreso más las pensiones, incluida la del Bienestar | Una persona pensionada puede tener un nivel de vida alto. Sin su pensión caía al decil I | Ordenar solo con el ingreso antes de pensiones | `ingconpension` |
| 24-dic-2026 | Ajustar esa pensión a cuentas nacionales | Los demás ingresos ya están ajustados así. Riesgo: puede exagerar el decil X | La pensión que reporta la ENIGH | `ingconpension` |
| 24-dic-2026 | Poner un tope al ajuste de los ingresos más altos, en el percentil 99.9 | Un solo registro de la ENIGH explicaba 87 % del ahorro de los hogares | Bajar la progresividad del ajuste a 1.25 o a 1.00; tope en el percentil 99 | `altimir_tope` |
| 24-dic-2026 | Publicar el ahorro neto de los hogares, el de la cuenta por persona | Coincide con el INEGI: 5.6 % del PIB. El anterior no sumaba pensiones ni restaba impuestos | Ingreso bruto menos gasto | `AhorroNeto` |
| 8-nov-2026 | Repartir lo que la encuesta no capta con una progresividad de 1.45: a mayor ingreso, mayor ajuste | Es la que más acerca el ISR por rango de ingreso a los Informes Trimestrales de Hacienda | 1.00, ajuste parejo; 1.50; 1.75, la de Del Castillo | `altimir_elasticidad` |
| 8-nov-2026 | Tratar las rentas que cobran los hogares como excedente de operación | Tres evidencias coinciden: el manual del SCN, Del Castillo y la diferencia medida | Contarlas como ingreso mixto, como hasta la v8.17.1 | `rentas_celda` |
| 8-nov-2026 | Sumar al ingreso de los negocios lo que sus dueños retiran de las cuasisociedades | La encuesta los reporta juntos | Usar solo el ingreso mixto | `ing_mixto_ancla` |
| 31-oct-2026 | Sacar las pensiones del ingreso laboral | Son una transferencia. Dentro, absorbían parte del total de salarios | Dejarlas dentro, como hasta la v8.14 | `pensiones_en_yl` |
| 31-oct-2026 | Repartir intereses y dividendos según la propiedad: rentas, alquiler, negocios e ingresos financieros | La ENIGH capta menos de 1 % de ese ingreso | Repartir con lo que reporta la ENIGH | `d4_relativo` |
| 31-oct-2026 | Dejar fuera la venta de bienes | Es cambio de patrimonio, no ingreso del año | Contarla como ingreso mixto | `cap4` |
| 31-oct-2026 | Repartir los impuestos al consumo y a la producción por separado | Estaban escondidos dentro de los factores de ajuste | Dejarlos incluidos en el ingreso | — |

## Consumo, impuestos y cuotas

| Fecha | Decidimos | Por qué | Descartamos | Clave |
|---|---|---|---|---|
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
| 25-dic-2026 | Leer las encuestas de 2014, 2018, 2020 y 2022 con el catálogo de 2016 | Tiene las mismas claves y cruza 100 % de los registros de gasto | El catálogo de 2024 | FLAG 47 |
| 25-dic-2026 | Ordenar governance en cuatro preguntas: método, decisiones, operación e historia | Los nombres decían en qué sesión nació cada documento, no de qué trata | Mover y archivar sin cambiar la estructura | — |
| 8-nov-2026 | `SIM.do` es el único panel de control | Un segundo archivo de configuración dividía los parámetros | `config-local.do` | — |
| 7-nov-2026 | Ningún agente cambia el clon de Dropbox de Ricardo | Es su espacio de trabajo | Sincronizarlo en cada versión | — |
| 1-nov-2026 | Borrar lo que nadie cita; archivar solo lo que un documento vigente usa | Git conserva la historia | No borrar nada | — |
| 30-oct-2026 | Congelar las series del INEGI con su fecha y su huella | Un cambio del INEGI no debe mover resultados sin aviso | Descargar en vivo en cada corrida, como se decidió el 15-oct-2026 | — |

## En curso

Decidido, pero aún no está en la versión publicada, o todavía abierto.

- **Orden de versiones** (27-dic-2026). Primero la v8.20.0; después una versión con el nuevo reparto de salud; después la 9.0, entidades. Así los números estatales nacen con el método ya cerrado. El 25-dic-2026 la segunda llevaba también Pareto.
- **Salud pública** (25 y 27-dic-2026). Se reparte entre quienes usaron cada institución, con un peso por edad y sexo de los registros administrativos. Descartamos el gasto de bolsillo, que es lo de hoy, y la afiliación, que casi reproduce la población. Los detalles:
  - La proyección usa el mismo reparto.
  - El INSABI de 2020 y 2022 se suma a Secretaría de Salud e IMSS-Bienestar.
  - Para el ISSSTE se usa la proporción de consultas del IMSS.
  - «Sin seguridad social» excluye a los afiliados a IMSS, ISSSTE, ISSSTE estatal, Pemex, Defensa, Marina y «otros».
- **Nombres de ramo en `GastoPC.ado`** (27-dic-2026). Se corrigen antes de publicar la v8.20.0. Hoy dejan vacías, sin avisar, las series por institución de salud, pensiones y energía.
- **Tipo `double`** (27-dic-2026). Ninguna corrida debe depender de `profile.do`. Con `float`, algunas cifras cambian hasta en 5 por cada 10,000.
- **Ahorro por sexo: abierto.** La participación de las mujeres va de 4.9 % a −10.4 % según ε, y de −9.0 % a 10.2 % con Pareto: depende del ajuste, no de los datos. Retirarlo obliga a quitar el corte por sexo del panel de `/NTA`. Mientras se decide, no se retira nada. Opciones: quitar el corte y la frase del libro; quitar solo la frase; publicarlo con advertencia.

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
| `ieps_relativo` | `micro` | Reparte el IEPS según lo que cada quien consume de cada producto | CUAD-1 |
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
