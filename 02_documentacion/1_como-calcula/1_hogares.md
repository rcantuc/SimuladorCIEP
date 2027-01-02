# Ingreso de los hogares

Cómo el Simulador reparte entre las personas el ingreso que mide el INEGI.

**Estado:** aprobado por Ricardo Cantú el 25 de diciembre de 2026. Al día con las decisiones del 27 de diciembre de 2026. Describe la v8.20.0, publicada el 28 de diciembre de 2026. La progresividad del ajuste ya es la que Ricardo Cantú decidió el 1 de enero de 2027; las demás cifras son de la v8.20.0 y cambian con la próxima versión. Es el texto con el que abre el capítulo en la página de método; los memos CUAD-0 y CUAD-3 quedan como detalle técnico.

**Unidades:** miles de millones de pesos de 2024. El PIB de ese año es <!--c:PIB-->33,667.023<!--/c-->.

## La idea

Hay dos fuentes sobre el ingreso y ninguna basta sola.

- **Las cuentas nacionales** dicen cuánto ingreso hubo, pero no quién lo recibió.
- **La encuesta de hogares (ENIGH)** dice quién recibió qué, pero capta mucho menos de lo que hubo.

El Simulador toma el total de las primeras y el reparto de la segunda. A ese ajuste le llamamos **Cuadratura**.

El tamaño del ajuste cambia mucho según el tipo de ingreso:

<!-- barras: 2,3 -->
| Ingreso | La ENIGH capta | Cuentas nacionales | Ajuste medio |
|---|---:|---:|---:|
| Salarios^1 | <!--c:MetHEnighSalarios-->9,272.904<!--/c--> | <!--c:MetHScnSalarios-->10,052.962<!--/c--> | <!--c:FactorSalarios-->1.08<!--/c--> veces |
| Negocios y honorarios | <!--c:MetHEnighNegocios-->1,777.276<!--/c--> | <!--c:ScnNegocios-->7,606.727<!--/c--> | <!--c:FactorNegocios-->4.28<!--/c--> veces |
| Rentas y vivienda propia | <!--c:MetHEnighRentas-->462.792<!--/c--> | <!--c:ScnRentas-->910.359<!--/c--> | <!--c:MetHFactorRentas-->1.97<!--/c--> veces |
| Remesas^2 | <!--c:MetHEnighRemesas-->141.526<!--/c--> | <!--c:ScnRemesas-->1,186.091<!--/c--> | <!--c:MetHFactorRemesas-->8.38<!--/c--> veces |
| Intereses y dividendos | menos de <!--c:MetHPropiedadCoberturaTecho-->1<!--/c--> % | <!--c:MetHScnPropiedad-->4,347.294<!--/c--> | no se ajusta: se reparte |

^1 Salario bruto: a lo que reporta la ENIGH ya se le sumaron el ISR y las cuotas.
^2 Transferencias netas del exterior.

## Los datos

| Dato | Fuente | Para qué |
|---|---|---|
| Ingreso por persona | ENIGH 2024, INEGI | El reparto |
| Cuenta del sector hogares | Cuentas por sectores institucionales, INEGI, base 2018, 2024 revisada | Los totales |
| PIB y transferencias del exterior | Banco de Información Económica, INEGI | Los totales |
| ISR por rango de ingreso | Informes Trimestrales de Hacienda, cuarto trimestre de 2024 | Comprobar cuánto se ajusta arriba |

Todos están congelados con su fecha y su huella. Un cambio del INEGI no mueve los resultados hasta que decidamos actualizar.

## El cálculo, paso a paso

**1. Clasificar.** Cada ingreso que reporta la ENIGH se asigna a un tipo: salario, negocio, renta, intereses y dividendos, remesas, pensión u otro.

**2. Apartar lo que no es ingreso del año.** La venta de bienes, los préstamos, los retiros de ahorro y las herencias quedan fuera. Los donativos y los premios tampoco se ajustan.

**3. Ajustar cada tipo a su total.** Hay tres maneras:

| Ingreso | Se ajusta a | Cómo se reparte la diferencia |
|---|---|---|
| Salarios | Remuneración de asalariados (D.1) | Más a quien gana más, con tope |
| Negocios y honorarios | Ingreso mixto más retiros de cuasisociedades (B.3n + D.422) | Más a quien gana más, con tope |
| Rentas y vivienda propia | Excedente de operación de los hogares (B.2n) | Mismo factor para todos |
| Remesas | Transferencias netas del exterior | Mismo factor para todos |
| Intereses y dividendos | Renta de la propiedad (D.4 neta, sin D.442 ni D.422) | Según la propiedad de cada quien |

**4. Separar trabajo y capital.** Los salarios son trabajo. Las rentas, la vivienda propia y los intereses y dividendos son capital. El ingreso de los negocios se divide: <!--c:MetHMixtoTrabajo-->dos tercios<!--/c--> son trabajo y <!--c:MetHMixtoCapital-->un tercio<!--/c--> es capital. Es una convención internacional, no una medición.

<!-- barras: 3 de 100 -->
| Resultado | Monto | % del PIB |
|---|---:|---:|
| Ingreso laboral | <!--c:IngresoLaboral-->15,124.113<!--/c--> | <!--c:IngresoLaboralPIB-->44.923<!--/c--> |
| Ingreso de capital | <!--c:IngresoCapital-->7,793.229<!--/c--> | <!--c:IngresoCapitalPIB-->23.148<!--/c--> |

Las remesas se suman aparte: son ingreso de los hogares, pero no del trabajo ni del capital en México. El resto del PIB corresponde a empresas, gobierno, depreciación y resto del mundo. Se explica en `3_economia-completa.md`.

**5. Ordenar en deciles.** Se suman el ingreso ajustado y las pensiones del hogar, y se divide entre sus integrantes. Con ese ingreso por persona, los hogares se ordenan en <!--c:MetHDeciles-->diez<!--/c--> grupos del mismo tamaño.

## Por qué se ajusta más a quien gana más

Un ajuste parejo supone que todos omiten la misma proporción de su ingreso. Los datos fiscales dicen otra cosa: con un ajuste parejo, nadie en el Simulador debería ISR en el rango de más de <!--c:MetHItanPisoAlto-->500<!--/c--> millones de pesos, donde Hacienda recauda <!--c:MetHItanPctAlto-->10.7<!--/c--> % del ISR de las personas físicas.

Por eso el ajuste crece con el ingreso. Qué tanto crece lo fija un número, la **progresividad del ajuste**, ε. Con ε = <!--c:MetHProgresividadPareja-->1<!--/c-->, a quien reporta el doble se le suma el doble. Con <!--c:Progresividad-->1.75<!--/c-->, <!--c:MetHDobleVeces-->3.4<!--/c--> veces. Es una regla de reparto que elegimos: no mide cómo se comportan las personas.

Usamos **<!--c:Progresividad-->1.75<!--/c-->**, la que publicó Del Castillo Negrete (2023, p. 238). Con ella, el reparto del ISR se acerca al de Hacienda, y la mejora se sostiene sin los registros más altos de la encuesta. Hacienda es la comprobación, no de donde sale el número.

### El tope

Sin límite, un solo registro de la encuesta llegaba a <!--c:MetHMaxSinTopeNegocios-->1,679.1<!--/c--> millones de pesos al año. Una cifra nacional no puede depender de un registro.

El factor deja de crecer en el percentil <!--c:MetHTopePercentil-->99.9<!--/c--> de cada tipo de ingreso:

| | Salarios | Negocios y honorarios |
|---|---:|---:|
| El tope empieza en, millones de pesos al año | <!--c:MetHTopeDesdeSalarios-->2.253<!--/c--> | <!--c:MetHTopeDesdeNegocios-->2.532<!--/c--> |
| Factor máximo | <!--c:MetHTopeFactorSalarios-->1.20<!--/c--> | <!--c:MetHTopeFactorNegocios-->9.03<!--/c--> |
| Personas con el factor máximo | <!--c:MetHTopePersonasSalarios-->50,645<!--/c--> | <!--c:MetHTopePersonasNegocios-->19,918<!--/c--> |
| Ingreso más alto sin tope, millones | <!--c:MetHMaxSinTopeSalarios-->23.6<!--/c--> | <!--c:MetHMaxSinTopeNegocios-->1,679.1<!--/c--> |
| Ingreso más alto con tope, millones | <!--c:MetHMaxConTopeSalarios-->19.2<!--/c--> | <!--c:MetHMaxConTopeNegocios-->574.3<!--/c--> |

**El tope reduce el problema, no lo elimina.** Ese mismo registro todavía explica <!--c:MetHAhorroPctRegistro-->30<!--/c--> % del ahorro de los hogares, y los <!--c:MetHAhorroRegistros-->diez<!--/c--> más altos, <!--c:MetHAhorroPctRegistros-->58<!--/c--> %. El total nacional no depende de ellos, porque está anclado al INEGI. El ahorro por sexo, por edad y del decil X, sí: se debe leer con esa reserva.

El total no cambia. Lo que ya no reciben los más altos se reparte entre los demás, también según su ingreso.

### Qué tomamos de Del Castillo y qué es distinto

La regla viene de Del Castillo Negrete (2023, pp. 237-239): la diferencia entre la encuesta y cuentas nacionales se reparte según el ingreso elevado a <!--c:MetHProgresividadMasCercana-->1.75<!--/c-->. Él no estima ese número: lo propone, lo compara con sueldos de mercado y lo considera algo conservador.

| | Del Castillo | Simulador |
|---|---|---|
| Regla | Ingreso elevado a <!--c:MetHProgresividadMasCercana-->1.75<!--/c--> | La misma |
| A qué se aplica | Salarios e ingreso mixto | Lo mismo |
| Negocios | Ingreso mixto más retiros de cuasisociedades | Lo mismo, pero después de depreciación; él, antes |
| Ingresos más altos | Sin tope | Con tope en el percentil <!--c:MetHTopePercentil-->99.9<!--/c--> |
| Salarios de la encuesta | Como se reportan | Antes de ISR y cuotas, por eso falta menos por repartir |
| Cómo se comprueba | Sueldos de directivos, 2018 | ISR por rango de ingreso de Hacienda, 2024 |
| Encuestas | 1984 a 2020 | 2016 a 2024 |

El tope hace que nuestro ajuste sea menos progresivo que el suyo en la punta: arriba del percentil <!--c:MetHTopePercentil-->99.9<!--/c--> todos reciben el mismo factor.

### La fórmula

Para cada persona *i* con ingreso *Y* de un mismo tipo:

```
factor_i = 1 + brecha × min(Y_i, Y_tope)^(ε − 1) / Σ_j [ w_j × Y_j × min(Y_j, Y_tope)^(ε − 1) ]
```

- `brecha`: total de cuentas nacionales menos total de la ENIGH.
- `ε`: progresividad del ajuste, <!--c:Progresividad-->1.75<!--/c-->. En el código se llama `altimir_elasticidad`: es la elasticidad del monto agregado respecto al ingreso reportado.
- `Y_tope`: percentil <!--c:MetHTopePercentil-->99.9<!--/c--> de *Y* entre quienes tienen ese ingreso.
- `w`: a cuántas personas representa cada registro.

Con ε = <!--c:MetHProgresividadPareja-->1<!--/c--> el ajuste es parejo.

## Intereses y dividendos: el dato más débil

La ENIGH capta menos de <!--c:MetHPropiedadCoberturaTecho-->1<!--/c--> % de este ingreso. No hay reparto observado que ajustar.

Se reparte según lo que cada quien sí reporta de su propiedad: rentas, vivienda propia, negocios, intereses y dividendos. El total es correcto. **El reparto entre personas es un supuesto**, y así se debe leer.

## Pensiones

Las pensiones son una transferencia. No cuentan como ingreso laboral ni de capital, y por eso no entran en los totales de arriba.

Sí cuentan para ordenar los deciles, porque definen el nivel de vida de quien las recibe. Se incluyen las contributivas (<!--c:PensionContributiva-->2,496.0<!--/c-->) y la del Bienestar (<!--c:PensionBienestar-->804.2<!--/c-->), ajustadas a cuentas nacionales. Riesgo conocido: ese ajuste puede exagerar el ingreso del decil X.

## Qué se comprueba en cada corrida

Si una de estas pruebas falla, no se publica.

- Cada tipo de ingreso suma su total de cuentas nacionales.
- Las partes del ingreso de los negocios suman el ingreso de los negocios.
- El ingreso laboral y el de capital suman lo que indica la cuenta de los hogares.
- Hogares, empresas, gobierno, depreciación y resto del mundo suman <!--c:SectoresPIB-->100<!--/c--> % del PIB.

La tolerancia es de <!--c:MetHTolerancia-->una milmillonésima<!--/c-->.

## Lo que este método no resuelve

| Límite | Qué significa | Clave |
|---|---|---|
| Intereses y dividendos | El reparto entre personas es un supuesto | `d4_relativo` |
| Cuasisociedades | Son negocios sin personalidad propia que llevan cuentas como una empresa. La ENIGH no distingue a sus dueños de los demás. El factor de <!--c:FactorNegocios-->4.28<!--/c--> mezcla ingreso no reportado con ingreso que la encuesta no cubre | FLAG 42 |
| Ingresos más altos | La encuesta casi no los alcanza. El ajuste los acerca, no los observa. Se probó reconstruir la cola con una distribución de Pareto y no mejoró. Se queda el tope | FLAG 17, 44 |
| ISR de asalariados | El Simulador calcula <!--c:MetHIsrAsalariadosFaltante-->212.9<!--/c--> menos de lo que se recauda, en la <!--c:VersionCorrida-->v8.20.0<!--/c-->. No es evasión | FLAG 27 |
| <!--c:MetHMixtoTrabajo-->Dos tercios<!--/c--> y <!--c:MetHMixtoCapital-->un tercio<!--/c--> | La división también se aplica a los retiros de cuasisociedades, que en cuentas nacionales son renta de la propiedad | FLAG 46 |

## Para reproducirlo

| Qué | Dónde |
|---|---|
| Código | `01_modulos/Households.do` §2 (clasificar), §9 (ajustar), §9.1 (comprobar), §12 (deciles) |
| Parámetros | `SIM.do` §0.8 |
| Totales de cuentas nacionales | `SCN.ado`; la lista está en `../scn-celdas.md` |
| Decisiones y razones | `../2_decisiones/decisiones.md` |
| Resultado | `master/2024/households.dta` |

**Referencia:** del Castillo Negrete, M. (2023), «La distribución del ingreso y la riqueza: nuevas aproximaciones conceptuales y metodológicas», Documentos de Proyectos (LC/TS.2023/44-LC/MEX/TS.2023/8), CEPAL, Ciudad de México. https://hdl.handle.net/11362/48821. Páginas impresas: 232 (celdas), 237 a 239 (ajuste; fórmulas 3 y 4 en la 238). En el visor del PDF van dos adelante. De ahí vienen el ajuste progresivo y el tratamiento de las rentas. El tope es del CIEP.

**Procedencia de las cifras:** montos y factores de la tabla inicial y del tope, corrida `01-sim-completo` del PR #97. Remesas y totales de trabajo y capital, CUAD-3. Pensiones, cálculo del 24 de diciembre de 2026.
