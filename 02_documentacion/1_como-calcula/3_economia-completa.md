# La economía completa

Cómo el Simulador sigue todo el ingreso del país hasta llegar a una persona.

**Estado:** aprobado por Ricardo Cantú el 25 de diciembre de 2026. Al día con las decisiones del 27 de diciembre de 2026. Reemplazará a CUAD-2 cuando cambie la página de método; hasta entonces, el memo sigue vigente.

**Unidades:** miles de millones de pesos de 2024. El PIB de ese año es 33,667.023.

## La idea

El capítulo de hogares explica cómo se reparte el ingreso que las personas reciben de forma directa. Pero parte del ingreso del país no pasa por su bolsillo: lo retienen las empresas, lo cobra el gobierno o lo administran instituciones sin fines de lucro.

Ese dinero también es de alguien. Las empresas tienen dueños y el gobierno gasta, y se endeuda, a nombre de todos. **La economía empieza y termina en la persona**: aquí se explica cómo se cierra ese círculo.

## Del PIB a lo que el país puede usar

El PIB mide lo que se produce. No todo queda disponible.

| | Monto | % del PIB |
|---|---:|---:|
| PIB | 33,667.023 | 100.000 |
| − Desgaste de maquinaria, edificios y equipo | 6,457.576 | 19.181 |
| − Renta neta que se paga al exterior | 936.500 | 2.782 |
| + Transferencias netas del exterior, casi todas remesas | 1,186.091 | 3.523 |
| **= Ingreso nacional disponible** | **27,459.038** | **81.561** |

El **ingreso nacional disponible** es lo que México tiene en un año para consumir o ahorrar. De ahí parte todo lo demás.

## Quién lo recibe primero

| Sector | Monto | % del ingreso disponible |
|---|---:|---:|
| Hogares | 23,523.274 | 85.7 |
| Gobierno | 1,594.102 | 5.8 |
| Transferencias del exterior, que van a los hogares | 1,186.091 | 4.3 |
| Empresas, financieras y no financieras | 953.904 | 3.5 |
| Instituciones sin fines de lucro | 116.767 | 0.4 |
| Diferencia entre dos publicaciones del INEGI | 84.901 | 0.3 |
| **Total** | **27,459.038** | **100.0** |

El monto del gobierno es lo que cobra por impuestos al consumo y a la producción, y por renta petrolera, menos los intereses de su deuda. El ISR y las cuotas vienen después, cuando el ingreso se redistribuye.

## Cómo se redistribuye

Después del primer reparto, los sectores se pagan entre sí. Estos son los flujos principales:

| De | A | Concepto | Monto |
|---|---|---|---:|
| Hogares | Gobierno | ISR, predial y tenencia | 1,540.050 |
| Empresas | Gobierno | ISR | 1,188.648 |
| Hogares | Gobierno | Cuotas a la seguridad social | 683.959 |
| Hogares | Afores y aseguradoras | Cuotas | 849.170 |
| Gobierno | Hogares | Pensiones y programas en efectivo | 3,002.799 |
| Empresas | Hogares | Derechos de pensión que se acumulan | 1,270.277 |

Las cuotas a las Afores no son ingreso del gobierno. Antes de la v8.17 se contaban ahí.

## En qué se usa

| Uso | Monto | % del PIB |
|---|---:|---:|
| Consumo de los hogares | 23,381.329 | 69.449 |
| Consumo del gobierno: educación, salud y servicios colectivos | 3,907.848 | 11.607 |
| Consumo de las instituciones sin fines de lucro | 388.320 | 1.153 |
| **Ahorro nacional** | **−308.425** | **−0.916** |
| Diferencias entre publicaciones del INEGI | 89.967 | 0.267 |
| **Ingreso nacional disponible** | **27,459.038** | **81.561** |

**En 2024 México consumió más de lo que tuvo disponible.** Los hogares ahorraron, pero no alcanzó para cubrir lo que faltó en el gobierno y en las empresas:

| Ahorro neto de | Monto | % del PIB |
|---|---:|---:|
| Hogares | 1,901.026 | 5.647 |
| Instituciones sin fines de lucro | 61.425 | 0.182 |
| Empresas | −1,113.609 | −3.308 |
| Gobierno | −1,157.268 | −3.437 |
| **País** | **−308.425** | **−0.916** |

Que las empresas tengan ahorro negativo no significa que pierdan dinero. Reciben 953.904 después de pagar dividendos e intereses. Luego pagan 2,067.513 en ISR, derechos de pensión y otras transferencias.

## Cómo llega cada parte a una persona

| Qué | Cómo se reparte | Qué tan firme es |
|---|---|---|
| Lo que retienen o les falta a las empresas | Según la propiedad que cada quien reporta: rentas, vivienda propia, negocios, intereses y dividendos | **Débil.** Usa el dato más flojo del Simulador |
| Déficit del gobierno | Por igual entre todos: 8,880 pesos por persona | Es una convención |
| Educación pública | Según quién asiste a la escuela, por edad y nivel | Firme |
| Salud pública | Según lo que cada quien gasta en salud | **Débil.** Quien paga médico privado puede recibir de más |
| Servicios colectivos: seguridad, justicia, administración | Por igual entre todos | Es una convención |
| Ahorro de las instituciones sin fines de lucro | Por igual entre todos | Es una convención |

### Por qué el déficit se reparte por igual

Repartirlo según los impuestos que hoy paga cada quien supone saber quién pagará la deuda mañana. No lo sabemos. Repartirlo por igual es más simple y no lo aparenta.

El resultado cambia según la regla:

| Edad | Por igual | Según impuestos |
|---|---:|---:|
| 0 a 4 | −66.6 | −2.1 |
| 5 a 17 | −254.3 | −24.0 |
| 18 a 24 | −129.0 | −92.5 |
| 25 a 64 | −587.5 | −960.7 |
| 65 y más | −119.9 | −78.0 |
| **Total** | **−1,157.3** | **−1,157.3** |

Con la regla elegida, los menores de 18 cargan 28 % del déficit. Es una forma de leerlo: la deuda de hoy también les toca.

## El ahorro de cada edad

Con todo asignado, el ahorro de las personas suma el del país:

| Edad | De su hogar | De las empresas | Del gobierno | Sin fines de lucro | **Total** |
|---|---:|---:|---:|---:|---:|
| 0 a 4 | −0.2 | −0.6 | −66.6 | 3.5 | **−63.8** |
| 5 a 17 | −1.5 | −10.6 | −254.3 | 13.5 | **−252.9** |
| 18 a 24 | −232.1 | −43.9 | −129.0 | 6.8 | **−398.2** |
| 25 a 64 | 1,246.2 | −904.6 | −587.5 | 31.2 | **−214.8** |
| 65 y más | 888.6 | −153.9 | −119.9 | 6.4 | **621.2** |
| **Total** | **1,901.0** | **−1,113.6** | **−1,157.3** | **61.4** | **−308.4** |

El total está anclado al INEGI. **El reparto por edad depende del ajuste a los ingresos altos**, y se debe leer con esa reserva.

Para hablar del ahorro de las familias se usa el de los hogares, 1,901.026. El total de la última columna incluye lo que se les asigna del gobierno y de las empresas, que ellas no ven.

## Qué se comprueba en cada corrida

Si una de estas pruebas falla, no se publica.

- El ingreso nacional disponible es igual al que publica el INEGI.
- En cada sector, lo que entra es igual a lo que sale.
- El ingreso disponible de los sectores suma el del país.
- Consumo más ahorro es igual al ingreso disponible de los sectores.
- El ahorro de las personas suma el del país.
- Lo que unos sectores piden prestado es igual a lo que otros prestan.

La tolerancia es de una milmillonésima.

## Lo que este método no resuelve

| Límite | Qué significa | Clave |
|---|---|---|
| Quién recibe los intereses de la deuda pública | El INEGI no publica a quién se le pagan: 1,205.483. Se muestran como «Por identificar» | FLAG 33 |
| Propiedad de las empresas | Se reparte con un dato que la encuesta casi no capta. Afecta su ahorro y su ISR | FLAG 17 |
| Salud pública | Se reparten 948.537 según el gasto en salud de cada quien, no según quién usó el servicio público. Se decidió cambiarlo a quien usó cada institución, con un peso por edad y sexo. Entra en la versión siguiente a la v8.20.0 | Sin FLAG |
| Donativos | La encuesta capta 5.080 de 274.349. Se multiplican por 54 | FLAG 35 |
| Dinero entre hogares | Se reporta más recibido, 282.4, que dado, 83.7. Lo dado se ajusta para que coincidan | FLAG 39 |
| Remesas enviadas al exterior | La encuesta no las pregunta: 23.889. Se reparten entre los adultos con ingreso | FLAG 36 |
| Dos publicaciones del INEGI | Las cuentas por sector y el Banco de Información Económica no coinciden al peso. La diferencia se muestra, no se esconde | FLAG 37 |
| Ajuste del ahorro de los hogares | Sin ajustar suma 1,881.607, 1.0 % menos que el del INEGI. Se corrige con un solo factor, 1.0103 | `nta_anclaS` |

## Para reproducirlo

| Qué | Dónde |
|---|---|
| Código | `01_modulos/NTA.do` §4.6 a §4.9 (reparto) y §7d (el diagrama) |
| Parámetros | `SIM.do` §0.8c: `hub`, `retenido_a_personas`, `deficit_a_personas`, `isflsh_regla` |
| Totales de cuentas nacionales | `SCN.ado`; la lista está en `../scn-celdas.md` |
| Decisiones y razones | `../2_decisiones/decisiones.md` |
| Resultado | `SankeyNTA/sankey-v4-economia.json` y `NTA/nta-identidad.txt` |

**Fuente:** INEGI, Cuentas por sectores institucionales, base 2018, 2024 revisada, y Banco de Información Económica, serie 724037 para el ingreso nacional disponible.

**Procedencia de las cifras:** corrida `01-sim-completo` del PR #97, archivo `nta-identidad.txt`. Los montos por sector con tres decimales, CUAD-2 §5 a §7.
