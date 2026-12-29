# Documentación del Simulador Fiscal CIEP

El código está a la vista: puedes leer cómo calcula, correrlo en tu computadora y revisar cada cifra.

Busca tu pregunta y abre un solo documento.

## Quiero entenderlo

| Pregunta | Documento |
|---|---|
| ¿Cómo sabe cuánto gana cada quien? | [Ingreso de los hogares](1_como-calcula/1_hogares.md) |
| ¿Cómo llega todo el ingreso del país a las personas? | [La economía completa](1_como-calcula/3_economia-completa.md) |
| ¿De dónde salen los totales del país? | [Las cuentas nacionales](1_como-calcula/4_cuentas-nacionales.md) |
| ¿Por qué se calcula así y no de otra forma? | [Decisiones](1_como-calcula/decisiones.md) |
| ¿Qué significa un término? | [Vocabulario](#vocabulario), al final de esta página |

Falta la guía de consumo e impuestos. Mientras tanto, el método por módulo está en [simuladorfiscal.ciep.mx/metodo](https://simuladorfiscal.ciep.mx/metodo).

## Quiero usarlo

| Pregunta | Documento |
|---|---|
| ¿Cómo lo instalo? | [Página principal](../README.md) |
| ¿Cómo uso sus comandos en Stata? | [Manual](../03_help/manual-investigador-ciep.md) |
| ¿Necesito un token para bajar datos del INEGI? | [Tokens](2_como-usarlo/tokens.md) |
| ¿Puedo comparar dos versiones? ¿Cómo cito una o vuelvo a una anterior? | [Versiones](2_como-usarlo/versiones.md) |
| ¿Qué cambió en cada versión? | [Registro de cambios](../CHANGELOG.md) |

## Quiero modificarlo o hacer el mío

| Pregunta | Documento |
|---|---|
| ¿Cómo están conectadas las piezas? | [Arquitectura](3_como-modificarlo/como-esta-hecho.md) |
| ¿De dónde salen los datos y cómo uso los míos? | [Los datos](3_como-modificarlo/datos.md) |
| ¿Cómo lo adapto a otro país? | [Adaptarlo a otro país](1_como-calcula/5_adaptarlo-a-otro-pais.md) |
| ¿Cómo construyo mi propio simulador? | [Guía para construir un simulador](3_como-modificarlo/construir-tu-simulador.md) |
| ¿Cómo propongo un cambio? | [Versiones](2_como-usarlo/versiones.md#si-quieres-proponer-un-cambio), y [qué no subir](2_como-usarlo/tokens.md#si-vas-a-contribuir) |

Algunos de estos documentos todavía hablan de cómo trabaja el CIEP por dentro. Los estamos reescribiendo para quien llega de fuera. El resto de la carpeta está en el [índice técnico](_para-el-generador/indice-tecnico.md).

## Vocabulario

<details>
<summary><strong>Finanzas públicas:</strong> 31 términos</summary>

Salen del libro *Finanzas Públicas Antropocéntricas*, del CIEP. Tres reglas de uso:

- «Aportaciones» no se escribe sola: son «federales», «a la seguridad social» o «netas».
- «Progresivo» y «regresivo» se miden siempre como porcentaje del ingreso bruto del hogar. Para el reparto por monto se dice «concentrado en los deciles altos» o «en los bajos».
- «Brecha fiscal» no se abrevia como «brecha».

| Área | Término | Definición |
|---|---|---|
| Enfoque | **Enfoque antropocéntrico** | Análisis que pone a la persona como origen (quien genera) y destino (quien consume) de los recursos económicos |
| Enfoque | **Economía generacional** | Mecanismos e instituciones con que cada generación produce, consume, transfiere y ahorra recursos |
| Enfoque | **Ciclo de vida económico** | Patrón de generación y consumo de recursos a lo largo de las edades |
| Enfoque | **Déficit del ciclo de vida** | Diferencia entre el consumo y el ingreso laboral de un grupo de edad. Si es negativa, hay superávit |
| Enfoque | **Perfil de edad** | Lo que cada grupo de edad aporta o recibe de un ingreso, un impuesto o un gasto |
| Enfoque | **Agente etario** | Persona representativa de una edad, con la que se estudian los flujos entre generaciones |
| Enfoque | **Armonización** | Ajuste de lo que capta la ENIGH para que sea consistente con las cuentas macroeconómicas del Sistema de Cuentas Nacionales |
| Ingresos | **Tasa efectiva** | Recaudación de un impuesto entre la cuenta macroeconómica que grava, por 100. No es la tasa que fija la ley |
| Ingresos | **Análisis de incidencia** | Análisis que identifica quién paga un impuesto, o quién recibe un gasto, y en qué proporción |
| Ingresos | **Progresivo** | En un impuesto: su peso en el ingreso del hogar sube con el ingreso. En un gasto: su peso en el ingreso del hogar es mayor en los hogares de menos ingreso |
| Ingresos | **Regresivo** | Lo contrario de progresivo, con la misma vara |
| Ingresos | **Gasto fiscal** | Apoyo que se da por medio del sistema tributario: el contribuyente paga menos, no paga o paga después. No es una erogación. En México también se llama renuncia recaudatoria |
| Ingresos | **Evasión fiscal** | Incumplir, en parte o del todo y con dolo, las normas fiscales para no pagar o pagar menos |
| Ingresos | **Elusión fiscal** | Estrategia legal que reduce el pago de contribuciones con las figuras que la norma permite |
| Gasto | **Transferencia** | Recurso público que se entrega sin contraprestación directa |
| Gasto | **Transferencia intertemporal** | Mover consumo entre hoy y el futuro |
| Gasto | **Subsidio** | Asignación federal para apoyar actividades prioritarias, sociales o económicas |
| Gasto | **Gasto federalizado** | Recursos que la Federación transfiere a estados, municipios y alcaldías: participaciones, aportaciones federales, convenios y subsidios |
| Gasto | **Participaciones federales** | Transferencias de libre disposición a estados y municipios, por su adhesión al Sistema Nacional de Coordinación Fiscal |
| Gasto | **Aportaciones federales** | No se escribe «aportaciones» sola. Transferencias a estados y municipios con destino condicionado por la Ley de Coordinación Fiscal |
| Gasto | **Recaudación federal participable (RFP)** | Impuestos federales, derechos de minería y una parte de los ingresos petroleros. De ahí se calculan las participaciones |
| Deuda | **Balance presupuestario** | Ingresos de la LIF menos gasto del PEF |
| Deuda | **Balance primario** | Balance presupuestario sin contar el costo financiero de la deuda |
| Deuda | **Requerimientos financieros del sector público (RFSP)** | Lo que el sector público necesita financiar en un año, dentro y fuera del presupuesto. Es un flujo |
| Deuda | **Saldo histórico de los RFSP (SHRFSP)** | Acervo neto de las obligaciones del sector público. Es el saldo, y la medida de deuda que usa el CIEP |
| Deuda | **Costo financiero** | Intereses, comisiones y gastos de la deuda pública |
| Sostenibilidad | **Aportación neta** | Impuestos y contribuciones que paga una persona, menos las transferencias públicas que recibe |
| Sostenibilidad | **Cuenta generacional** | Valor presente de las aportaciones netas que una generación hará al gobierno a lo largo de su vida |
| Sostenibilidad | **Sostenibilidad fiscal** | Capacidad del sector público de cumplir sus obligaciones de corto y largo plazo sin cambios drásticos en ingresos o gastos |
| Sostenibilidad | **Brecha fiscal** | Ajuste que se requiere para equilibrar la restricción presupuestaria intertemporal. No se abrevia como «brecha»: en HEEI esa palabra es otra cosa |
| Sostenibilidad | **Bono fiscal** | Periodo en que la estructura por edades permite recaudar más y gastar menos. No es lo mismo que el bono demográfico, que se refiere solo a la población |

</details>
