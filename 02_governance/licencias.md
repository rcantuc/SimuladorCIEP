# Licencias del Simulador Fiscal CIEP

Puedes usar, copiar, estudiar y modificar el Simulador. A cambio, da crédito al CIEP y, si compartes una versión modificada o la pones en línea, comparte también su código.

Copyright © 2026 Centro de Investigación Económica y Presupuestaria, A.C. (CIEP). Diseño y autoría principal: Ricardo Cantú Calderón.

| Qué | Licencia | Texto |
|---|---|---|
| Código | GNU Affero General Public License, versión 3 (`AGPL-3.0-only`) | [`LICENSE`](../LICENSE) |
| Datos y textos propios | Creative Commons Atribución 4.0 Internacional (`CC-BY-4.0`) | [`LICENSE-datos`](../LICENSE-datos) |
| Material de terceros | La de cada autor | [Sección 5](#5-lo-que-no-cubren-estas-licencias) |

Las licencias valen para todas las versiones del Simulador publicadas en este repositorio, también las anteriores al archivo `LICENSE`. La [sección 5](#5-lo-que-no-cubren-estas-licencias) dice qué queda fuera de esas versiones.

Este documento explica y delimita; si contradice el texto de una licencia, vale la licencia, salvo los permisos y términos adicionales de la sección 4.

## 1. Qué puedes hacer y qué te pedimos

| Si vas a… | Entonces… |
|---|---|
| Usar el Simulador, también con fines comerciales | Puedes, sin pedir permiso |
| Modificarlo solo para ti o dentro de tu organización | Puedes, sin obligación de publicar los cambios |
| Distribuir una copia o una versión modificada | Entrégala con su código, con esta misma licencia, con los créditos y con aviso de lo que cambiaste |
| Poner en línea una versión modificada | Ofrece el código de tu versión, gratis, a quienes la usan |
| Publicar nuestros datos, gráficas o textos | Da crédito al CIEP, enlaza la licencia y di si los modificaste |

## 2. Qué es código y qué son datos y textos

- **Código:** los programas de `00_comandos/` con su ayuda, `01_modulos/`, `05_scripts/`, los `.do` de la raíz y los programas propios de `04_1_simuladorfiscal.ciep.mx/`.
- **Datos y textos propios:** la documentación de `02_governance/` y `03_help/`; los textos y resultados que muestra el sitio, y el corte de datos `datos-<versión>.zip` de cada versión.

## 3. Cómo dar crédito

> CIEP (año). Simulador Fiscal CIEP, versión, datos a la fecha del corte. Liga de la versión.

La cita exacta de cada versión está en [`CITATION.cff`](../CITATION.cff). Si usas datos que parten de una fuente oficial, cita también esa fuente.

En una publicación académica te pedimos citar el Simulador aunque solo lo hayas usado para calcular. Es una petición, no una condición de la AGPL. Si reproduces nuestros datos o textos, el crédito sí es obligatorio, por la licencia CC BY.

## 4. Permisos y términos adicionales

Conforme a la sección 7 de la AGPL, versión 3, para el código del CIEP:

1. **Permiso adicional.** Si modificas este programa, o una obra basada en él, enlazándolo o combinándolo con FusionCharts, con Stata o con la plantilla web que se describe en la sección 5, o con versiones modificadas de ellos, el CIEP te da permiso adicional de distribuir la obra resultante. Este permiso no te da derechos sobre esos productos: su licencia la obtienes de sus titulares.
2. **Créditos.** Conserva los avisos de autoría y de derechos del CIEP en el código y en los avisos legales que muestre tu versión.
3. **Origen.** No presentes una versión modificada como si fuera la original. Márcala como distinta.
4. **Nombre y logotipos.** Estas licencias no dan derecho a usar como marca los nombres «CIEP» y «Simulador Fiscal CIEP» ni sus logotipos. Sí puedes decir «basado en el Simulador Fiscal CIEP».

## 5. Lo que no cubren estas licencias

**Datos oficiales.** Los insumos del INEGI, la SHCP, el CONAPO y otras instituciones conservan los términos de su fuente, también cuando los redistribuimos en una versión. El INEGI pide que se le dé crédito y que se avise si la información se transformó. El Simulador los transforma: sus resultados son del CIEP, no del INEGI.

**Librerías del sitio.** Están en `04_1_simuladorfiscal.ciep.mx/plugins/`, y cada una conserva su licencia:

| Librería | Licencia |
|---|---|
| ApexCharts 3.6.12, Bootstrap 4.3.1, DataTables, ekko-lightbox 5.3.0, Flot, Idle Timer, jQuery 3.4.1, jQuery blockUI, jQuery UI 1.12.1, Popper, Select2 4.0.10, slimScroll | MIT ^1 |
| Sparkline 2.1.2 | BSD |
| ExplorerCanvas, `flot/excanvas.js` | Apache 2.0 |
| Font Awesome Free 5.5.0 | CC BY 4.0 los íconos, SIL OFL 1.1 las tipografías y MIT el código |

Nota 1: blockUI y slimScroll se ofrecen además con la GPL.

**FusionCharts.** Dibuja los Sankeys. Es un producto comercial: no está en este repositorio y el sitio lo carga desde el servidor de su proveedor. Si montas tu propio sitio, necesitas tu propia licencia o cambiar de librería.

**Plantilla web.** Los archivos `connect.css`, `connect.min.css`, `connect.js`, `connect.min.js` y `js/pages/`, y las imágenes `404*.svg`, `500*.svg` y `login*.svg`, son de una plantilla cuyo origen estamos confirmando. No los licenciamos. En las páginas que la usan, `index.php` e `index-en.php`, la licencia cubre solo lo que escribió el CIEP.

**Versiones anteriores del sitio.** `04_3_anteriores/` es un archivo histórico con material de muchos autores. Se puede consultar; no se licencia.

**Aportes de otras personas en versiones anteriores.** Antes de que existiera el archivo `LICENSE`, algunas versiones incluyeron textos, imágenes y programas de colaboradores. De esos aportes licenciamos solo aquello sobre lo que el CIEP tiene derechos. No cubrimos las imágenes de ayuda del `README.md` ni los textos que las acompañaban.

**Otros materiales.** Los logotipos, la portada del libro, los íconos de redes sociales, y las citas de obras ajenas en la documentación.

## 6. Si aportas al Simulador

Al abrir un pull request declaras que lo que envías es tuyo, o que tienes permiso de aportarlo, y lo entregas con estas mismas licencias: AGPL-3.0 para código y CC BY 4.0 para datos y textos. Conservas tu autoría.

## 7. Garantía

El Simulador se ofrece como está, sin garantía. Sus resultados son estimaciones con supuestos declarados.

¿Dudas, o necesitas otro permiso? Escribe a `ricardocantu@ciep.mx`.
