# Las cuentas nacionales

De dónde salen los totales que usa el Simulador, y por qué usamos esos y no otros.

**Estado:** borrador del 29 de diciembre de 2026. Describe la v8.20.0.

## La idea

Las **cuentas nacionales** son la contabilidad del país. Las publica el INEGI y dicen cuánto se produjo, quién recibió ese ingreso y en qué se usó.

El Simulador las usa como totales fijos. Una encuesta puede decir quién gana más, pero capta menos ingreso del que hubo. Las cuentas nacionales dicen cuánto hubo, pero no quién lo recibió. Juntas responden las dos preguntas.

**La regla es una:** cada ingreso, impuesto y gasto que el Simulador reparte entre las personas debe sumar lo que dice su cuenta.

## Tres formas de medir el mismo PIB

El PIB se puede contar de tres maneras, y las tres dan el mismo total:

| Forma | Pregunta | Qué suma |
|---|---|---|
| Producción | ¿Qué se hizo? | Lo que agrega cada actividad económica |
| Ingreso | ¿A quién se le pagó? | Salarios, ganancias, ingreso de negocios e impuestos |
| Gasto | ¿En qué se usó? | Consumo, inversión y ventas al exterior menos compras |

El Simulador trabaja sobre todo con la segunda, porque un impuesto se cobra sobre el ingreso de alguien o sobre lo que compra.

## Quién es quién

Las cuentas dividen al país en cinco sectores:

| Sector | Quiénes son | Clave |
|---|---|---|
| Empresas no financieras | Las que producen bienes y servicios | S.11 |
| Empresas financieras | Bancos, aseguradoras, Afores | S.12 |
| Gobierno | Federal, estatal, municipal y seguridad social | S.13 |
| Hogares | Todas las personas, también con sus negocios propios | S.14 |
| Instituciones sin fines de lucro | Asociaciones, iglesias, sindicatos | S.15 |

El **resto del mundo** se lleva aparte: con él se intercambian remesas, intereses y comercio.

**Un negocio familiar cuenta como hogar, no como empresa.** Por eso el ingreso de los hogares incluye lo que ganan las personas que trabajan por su cuenta.

## Las cuentas que más usamos

| En palabras | Cómo la llama el INEGI | Clave | Para qué |
|---|---|---|---|
| Lo que pagan los empleadores por su personal | Remuneración de asalariados | D.1 | Ajustar salarios |
| Lo que gana quien tiene un negocio propio | Ingreso mixto | B.3 | Ajustar negocios y honorarios |
| Lo que deja una vivienda, propia o rentada | Excedente de operación de los hogares | B.2 | Ajustar rentas y vivienda propia |
| Intereses, dividendos y similares | Renta de la propiedad | D.4 | Repartir el ingreso de capital |
| ISR y otros impuestos directos | Impuestos corrientes sobre el ingreso | D.5 | Ajustar el ISR de las personas |
| Cuotas al IMSS, al ISSSTE y a las Afores | Contribuciones sociales netas | D.61 | Repartir cuotas |
| Pensiones y apoyos en efectivo | Prestaciones sociales | D.62 | Repartir transferencias |
| Lo que gastan los hogares | Gasto de consumo final | P.3 | Ajustar consumo, IVA e IEPS |
| Lo que queda después de consumir | Ahorro | B.8 | Cerrar la cuenta de cada persona |

Las claves son las del manual internacional, así que otro país puede buscar las mismas en sus propias cuentas.

### Bruto y neto

La maquinaria, los edificios y el equipo se desgastan. Lo **bruto** no descuenta ese desgaste y lo **neto** sí. El Simulador reparte entre las personas lo neto: el desgaste no es ingreso de nadie.

## De dónde las tomamos

El INEGI las publica en dos lugares, y usamos los dos:

| Fuente | Qué trae |
|---|---|
| Banco de Información Económica | Series del país completo, año por año |
| Cuentas por sectores institucionales | Lo mismo, dividido entre hogares, empresas y gobierno |

**No siempre coinciden al peso.** Cuando hay diferencia, la mostramos con su nombre. No la repartimos en silencio.

## Por qué están fijas

El INEGI revisa sus cifras: primero publica una preliminar y después la corrige. Si el Simulador tomara siempre la última, un mismo cálculo daría otro número sin explicación.

Por eso guardamos una copia con su fecha de consulta. Una revisión entra solo en una versión nueva, y el [registro de cambios](../../CHANGELOG.md) dice qué movió.

## Qué año se usa

- **Para repartir entre personas,** el año de la encuesta de hogares más reciente. Las dos fuentes deben hablar del mismo año.
- **Para años posteriores,** se proyecta a partir del último año publicado. Es una estimación, no un dato del INEGI.

## Lo que este método no resuelve

| Límite | Qué significa |
|---|---|
| No dicen quién recibe qué dentro de los hogares | Eso lo pone la encuesta, con sus propias fallas |
| Incluyen estimaciones del INEGI | Por ejemplo, la renta que una familia se pagaría por vivir en su propia casa. Es ingreso en las cuentas, aunque nadie lo cobre |
| Se publican con retraso | Los años recientes se proyectan |
| No hay cuentas por sector para cada estado | El detalle por entidad se estima con otras fuentes |

## Para reproducirlo

| Qué | Dónde |
|---|---|
| El comando | `SCN`; su ayuda está en `help SCN` |
| Todas las celdas que lee el Simulador, con su clave | [Inventario de celdas](../_para-el-generador/scn-celdas.md) |
| Cómo se ajusta el ingreso de los hogares | [Ingreso de los hogares](1_hogares.md) |
| Cómo se llega a cada persona | [La economía completa](3_economia-completa.md) |

**Fuente:** INEGI, Cuentas por sectores institucionales, base 2018, y Banco de Información Económica. **Manual internacional:** Naciones Unidas y otros (2009), [*System of National Accounts 2008*](https://unstats.un.org/unsd/nationalaccount/docs/SNA2008.pdf).
