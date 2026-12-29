# Cómo se gobierna el Simulador Fiscal CIEP

Aquí está escrito cómo calcula el Simulador, qué decidimos y por qué, y cómo se publica una versión sin romper lo que ya funciona.

No hace falta leerlo todo. Busca tu pregunta y abre un solo documento.

## Quiero entender el Simulador

| Pregunta | Documento |
|---|---|
| ¿Cómo sabe cuánto gana cada quien? | [Ingreso de los hogares](1_metodologia/1_hogares.md) |
| ¿Cómo llega todo el ingreso del país a las personas? | [La economía completa](1_metodologia/3_economia-completa.md) |
| ¿Por qué se calcula así y no de otra forma? | [Decisiones](2_decisiones/decisiones.md) |
| ¿Qué cambió en cada versión? | [Registro de cambios](CHANGELOG.md) |
| ¿Qué significa un término? | [Vocabulario](#vocabulario), al final de esta página |

Faltan tres guías: consumo e impuestos, cuentas nacionales y cómo replicar el Simulador en otro país. Mientras tanto, el [índice técnico](indice-tecnico.md) dice dónde está cada tema.

## Quiero usarlo o construir uno

| Pregunta | Documento |
|---|---|
| ¿Cómo lo uso en Stata? | [Manual del investigador](../03_help/manual-investigador-ciep.md) |
| ¿Cómo repito un análisis de una versión anterior? | [Arquitectura](arquitectura.md), sección 5 |
| ¿Cómo construyo mi propio simulador? | [Guía para un simulador bien gobernado](guia-simulador-bien-gobernado.md) |
| ¿Qué mínimos debe cumplir un simulador del CIEP? | [Lista de adopción](checklist-adopcion-simulador.md) |

## Trabajo en él

| Tarea | Documento |
|---|---|
| Publicar una versión | [Manual de publicación](runbook-deploys-ciep.md) |
| Actualizar un archivo de datos, o el candado me detuvo | [Manual de datos](runbook-actualizar-assets.md) |
| Saber qué número de versión toca, o cómo se guarda un cambio | [Versiones y Git](versionado-y-git.md) |
| Entender cómo están conectadas las piezas | [Arquitectura](arquitectura.md) |
| Manejar contraseñas, o decidir si algo es micrositio | [Políticas institucionales](politicas-institucionales.md) |
| Trabajar como agente, o encargarle algo a uno | [Reglas de operación](../AGENTS.md) y [plantillas](prompts/README.md) |

Estos manuales todavía están escritos para quien ya conoce el sistema. Los estamos reescribiendo uno por uno.

El resto de la carpeta, archivo por archivo, está en el [índice técnico](indice-tecnico.md).

## Si vas a cambiar algo aquí

1. **Corrige el documento; no hagas una copia.** Git guarda las versiones anteriores.
2. **Lo que cambia en el Simulador se anota solo en el registro de cambios.** Ningún otro documento lleva esa cuenta.
3. **Una decisión nueva se agrega a Decisiones** en el mismo cambio que la aplica.
4. **Lo que ya no aplica se archiva o se borra.** Si un documento vigente o el código lo cita, va a `historico/` con una nota que diga qué lo reemplaza. Si nadie lo cita, se borra.
5. **Si agregas, mueves o quitas un documento, actualiza esta página y el índice técnico** en el mismo cambio.
6. **El diseño de otro producto va en su propia carpeta,** con su propia explicación.

## Vocabulario

<details>
<summary><strong>Finanzas públicas:</strong> 31 términos</summary>

Los términos de fondo del CIEP. Salen del libro *Finanzas Públicas Antropocéntricas* y los aprobó Ricardo Cantú el 2026-12-26. Tres reglas de uso:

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

<details>
<summary><strong>El Simulador y su equipo</strong></summary>

Los términos de los documentos de esta carpeta (antes `glosario-ciep.md`, de mayo de 2026, fundido aquí en 8.18a-2). Registro formal en la documentación; en conversación y presentaciones se aceptan las formas coloquiales.

| Concepto | Término formal | Coloquial aceptable |
|---|---|---|
| Quien desarrolla y mantiene el Simulador | **Investigador principal** | |
| Co-desarrolladores futuros | **Investigadores colaboradores** | |
| Equipo CIEP que usa el Simulador como herramienta | **Investigadores** | |
| Personas que usan la herramienta web pública | **Usuarios externos** | |
| Release | **Publicación** (verbo: «publicar una versión») | release |
| Tag | **Etiqueta de versión** | tag |
| Repositorio Git en GitHub | **Código del Simulador** | repo |
| Carpeta Dropbox que recibe la versión publicada | **Carpeta del Simulador para investigadores** | |
| Rama Git de desarrollo | **Rama de trabajo** | |
| Archivo manifest con SHA-256 de datos | **Catálogo de datos asociados** | manifest |
| Los tres simuladores web del CIEP (Fiscal, IEPS al tabaco, tenencia vehicular) | **Simuladores CIEP** (cuando se dice así, una política aplica a los tres; «el Simulador Fiscal CIEP» aplica solo a ese) | Simuladores fiscales CIEP |
| Productos digitales + infraestructura (hosting, VPS) + dominios `*.ciep.mx` | **Ecosistema CIEP** | Ecosistema digital del CIEP |
| Productos narrativos vinculados a proyectos bandera, sin código de cálculo | **Micrositios** | Micrositios narrativos |
| Herramienta donde viven los valores reales de las credenciales | **Gestor de secretos institucional** (adopción formal pendiente) | |

Se conservan en inglés, con explicación la primera vez: `Git`, `GitHub`, `commit`, `push`, `pull`, `branch` (junto a «rama»), `merge`, `rewrite`, `SHA`. No se usan: «mantenedor» (→ investigador principal / colaborador) ni «audit trail», «single source of truth», «build artifact» (se describen en español llano). «Canónico» y «sidecar» sí se usan desde v8.14 (datos canónicos de `-datos`, sidecar de datos de la Release): la prohibición del glosario de mayo se retiró al fundirlo.

</details>
