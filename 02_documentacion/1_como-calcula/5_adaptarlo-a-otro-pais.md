# Cómo adaptarlo a otro país

Qué datos necesitas, en qué orden empezar y qué hacer cuando uno no existe.

**Estado:** borrador del 29 de diciembre de 2026. Describe la v8.20.0.

## La idea

El método no es mexicano; los datos, sí. Cambian las encuestas, los impuestos y las instituciones. No cambia la lógica: las cuentas nacionales fijan los totales, la encuesta dice cómo se reparten y todo llega a una persona.

**Empieza por la tabla de datos, no por el código.** Lo que decide si se puede es qué existe en tu país y con qué detalle.

## Lo mínimo para empezar

Con estos cuatro ya puedes repartir el ingreso del país entre las personas:

| Necesitas | Con qué detalle | En México |
|---|---|---|
| Población | Por edad, año por año, y sexo | CONAPO, proyecciones |
| Encuesta de hogares | Ingreso por persona y por fuente, y a cuántas personas representa cada registro | INEGI, ENIGH |
| Cuentas nacionales por sector | Hogares, empresas y gobierno por separado | INEGI, cuentas por sectores institucionales |
| PIB y precios | Cada año | INEGI |

## Para agregar impuestos y gasto

| Necesitas | Con qué detalle | En México |
|---|---|---|
| Recaudación | Lo cobrado, por impuesto | Ley de Ingresos y Cuenta Pública |
| Reglas fiscales | Tarifas, tasas y exenciones de cada año, en una tabla | Leyes del ISR, del IVA y del IEPS |
| Gasto de los hogares | Por producto, en el mismo hogar que el ingreso | ENIGH |
| Quién cotiza a la seguridad social | En la misma encuesta | ENIGH |
| Gasto público | Lo gastado, por función: salud, educación, pensiones | Cuenta Pública |
| Pensiones | Beneficiarios y montos, por edad y sexo | IMSS, ISSSTE y Pensión del Bienestar |
| Salud | Población cubierta y gasto, de preferencia por edad y sexo | IMSS, ISSSTE e IMSS-Bienestar |
| Educación | Alumnos y gasto, por nivel | SEP |
| Deuda | Saldo, costo y balance | Secretaría de Hacienda |

## Para afinar

| Necesitas | Para qué | En México |
|---|---|---|
| Impuesto a la renta por rango de ingreso | Corregir los ingresos altos, que las encuestas captan mal | Informes Trimestrales de Hacienda |
| Remesas | Separar lo que llega del exterior | INEGI, balanza de pagos |
| Un estudio de Cuentas Nacionales de Transferencias | Comparar tus resultados por edad | NTA México |
| PIB, ingresos y encuesta por región | Hacer la versión por estado o departamento | INEGI y leyes de ingresos estatales |

## Si un dato no existe

En este orden:

1. **Busca otra fuente con el mismo detalle.**
2. **Estímalo y dilo.** El supuesto va escrito junto al resultado.
3. **Deja fuera esa parte** y explica por qué.

Nunca lo llenes en silencio. Un hueco declarado se puede corregir después; uno escondido, no.

## En qué orden construirlo

1. **Llena la tabla de datos.** Para cada fila: nombre exacto de la fuente, último año disponible, nivel de detalle y liga.
2. **Haz la tabla de correspondencias antes de programar.** A cada ingreso de la encuesta le toca una cuenta nacional, y solo una. [Así quedó la nuestra](1_hogares.md#el-cálculo-paso-a-paso).
3. **Reparte el ingreso** y comprueba que cada tipo sume su cuenta.
4. **Agrega impuestos y gasto,** uno a la vez.
5. **Cierra la economía completa:** lo que retienen las empresas y lo que le falta al gobierno también es de alguien. [Así lo hacemos](3_economia-completa.md).
6. **Proyecta** solo cuando el año base ya cierre.

## Decisiones que vas a tener que tomar

Ningún dato las resuelve. Escríbelas antes de ver los resultados, para no elegir la que más te guste.

| Pregunta | Lo que elegimos en México |
|---|---|
| ¿Cómo se ajusta lo que la encuesta no capta? | Más a quien gana más, con un tope |
| ¿Cuánto del ingreso de un negocio es trabajo? | Dos tercios. Es una convención internacional |
| ¿A quién se le asigna el déficit del gobierno? | A todos por igual |
| ¿Quién paga el impuesto de las empresas? | Sus dueños |
| ¿Qué se hace con las diferencias entre fuentes? | Se muestran |

Las razones y lo que descartamos están en [Decisiones](decisiones.md).

## Qué cambia en el código

| Parte | Qué tan distinta será |
|---|---|
| Lectura de datos: `Poblacion`, `SCN`, `LIF`, `PEF`, `AccesoBIE` | Se escribe de nuevo: cada país publica distinto |
| Hogares: `01_modulos/Households.do` | La lógica sirve; cambian las claves de la encuesta |
| Impuestos | La lógica sirve; cambian tarifas, tasas y exenciones |
| Reparto y cierre: `01_modulos/NTA.do` | Casi igual, si tu país usa el manual internacional de cuentas nacionales |
| Comprobaciones | Iguales: son sumas que deben cerrar |

Necesitas Stata para correrlo. Si no conoces buenas prácticas para programar un simulador, empieza con [esta guía](../3_como-modificarlo/construir-tu-simulador.md).

## Para profundizar

| Referencia | Para qué |
|---|---|
| Naciones Unidas y otros (2009), [*System of National Accounts 2008*](https://unstats.un.org/unsd/nationalaccount/docs/SNA2008.pdf) | Qué significa cada cuenta |
| Naciones Unidas (2013), *National Transfer Accounts Manual* | Cómo se reparte la economía por edad |
| Lee y Mason, eds. (2011), *Population Aging and the Generational Economy* | De dónde viene la idea |
| Del Castillo Negrete (2023), CEPAL, LC/TS.2023/44 | Cómo ajustar una encuesta de América Latina a cuentas nacionales |

Los requerimientos con todo el detalle técnico están [aquí](../_para-el-generador/metodo/cap0-requerimientos.md).
