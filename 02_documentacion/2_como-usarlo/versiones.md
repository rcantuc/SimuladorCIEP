# Versiones: qué significan y cuáles se pueden comparar

Cada versión del Simulador tiene un número, sus propios datos y una nota de qué cambió. Una vez publicada, no se modifica: si hay un error, sale otra.

## ¿Puedo comparar las cifras de dos versiones?

**El número de versión no te lo dice.** Lo dice un dato llamado `baseline`: la primera versión con la que se pueden comparar las cifras publicadas. Si dos versiones tienen el mismo, sus cifras son comparables.

| Versiones | `baseline` | Qué cambió al empezar |
|---|---|---|
| v8.20.0 | v8.20.0 | Los hogares se ordenan por su ingreso con la pensión incluida |
| v8.17.2 a v8.19.4 | v8.17.2 | Cómo se ajustan los ingresos altos y los de negocios |
| v8.17.0 y v8.17.1 ^1 | v8.17.0 | La cuenta por persona incluye toda la economía |
| v8.16.0 | v8.16.0 | El consumo y los impuestos se ajustan a cuentas nacionales |
| v8.15.0 a v8.15.3 | v8.15.0 | El ingreso de los hogares se ajusta a cuentas nacionales |
| v8.12.4 a v8.14.0 | v8.12.4 | |

^1 El cambio está en la página `/NTA`. Las demás cifras publicadas son iguales a las de la v8.16.0.

Para versiones posteriores, busca `baseline` en [`manifest.json`](../../05_scripts/manifest.json). El motivo está en el [registro de cambios](../../CHANGELOG.md).

## Cómo se lee el número

En `v8.20.1`:

| Parte | Sube cuando | Ejemplo |
|---|---|---|
| **8** | Empieza una etapa nueva del proyecto | De la 7 a la 8 dejó de ser un proyecto personal y pasó a ser del CIEP |
| **20** | Entran datos, módulos o un cambio de método | La v8.20.0 cambió cómo se ordenan los hogares |
| **1** | Se corrige algo puntual y las cifras publicadas no cambian | |

## Qué versión tengo

- **En Stata:** el mensaje de bienvenida la dice al abrir la carpeta del Simulador.
- **En el sitio:** [simuladorfiscal.ciep.mx/health.php](https://simuladorfiscal.ciep.mx/health.php).

## Cómo citarla

Con la versión y la fecha de los datos:

> CIEP (2026). Simulador Fiscal CIEP v8.20.0, datos al 2026-12-27. https://github.com/rcantuc/SimuladorCIEP/releases/tag/v8.20.0

La cita de la versión más reciente está siempre en [`CITATION.cff`](../../CITATION.cff), o en el botón «Cite this repository» de GitHub.

## Cómo volver a una anterior

Descárgala de la [página de versiones](https://github.com/rcantuc/SimuladorCIEP/releases) y sigue el [manual, sección 7](../../03_help/manual-investigador-ciep.md#7-repite-un-cálculo-de-una-versión-anterior). Cada una incluye un archivo `datos-<versión>.zip` con las cifras que se publicaron.

Las versiones que se pueden repetir completas, con código y datos, empiezan en la v8.0.

## Si quieres proponer un cambio

1. Haz una copia del repositorio en tu cuenta de GitHub y trabaja en una rama.
2. **Un cambio a la vez.** El mensaje dice qué cambia y por qué: `fix(AccesoBIE): lee el nuevo formato de año del INEGI`.
3. Si mueves o renombras un archivo, corrige también su ruta en `simulador.stpr`.
4. Abre un *pull request*. Si cambia alguna cifra, di cuál, cuánto y por qué.

Las pruebas automáticas corren solas. Las que necesitan Stata las corre el CIEP antes de publicar.
