# Políticas institucionales del CIEP

Este documento reúne dos políticas que antes vivían en archivos separados de esta carpeta (fusión del 2026-07-04; la historia de cada parte se sigue con `git log --follow` sobre este archivo):

- **Parte I — Gestión de secretos y credenciales**: qué cuenta como secreto, dónde viven, quién accede a qué, y qué hacer cuando uno se compromete.
- **Parte II — Marco de ciclo de vida de productos**: qué se conserva y qué se retira cuando un producto del Ecosistema CIEP envejece o se descontinúa (documento bandera vs. micrositio).

---

# Parte I — Política de gestión de secretos del CIEP

**Para quién es este documento:** todo el personal del CIEP que toca infraestructura digital — investigadores que generan tokens para acceder a fuentes de datos, personal técnico que administra servidores, administración que aprueba accesos, y cualquier colaborador que en el curso de su trabajo recibe una credencial institucional.

**Qué documenta:** los principios y procedimientos del CIEP para manejar credenciales (contraseñas, llaves API, tokens, certificados, llaves SSH). Define qué cuenta como secreto, dónde viven los secretos, quién tiene acceso a qué, y qué hacer cuando uno se compromete.

**Por qué importa:** un secreto institucional expuesto puede comprometer datos, suplantar al CIEP frente a terceros, o cerrar el acceso a fuentes que costó años construir. El CIEP ya vivió ese escenario una vez (ver §6, bitácora de incidentes); esta política existe para que no vuelva a pasar y, si vuelve a pasar, para que la respuesta sea rápida y ordenada.

**Alcance:** aplica hoy al ecosistema del Simulador Fiscal CIEP, y se extiende automáticamente a todo nuevo proyecto, servicio o iniciativa institucional del CIEP que requiera credenciales. Está escrita para ser portable a contextos institucionales hermanos (por ejemplo, la unidad de Análisis Fiscal y Sostenibilidad en Consejo Nuevo León). El documento es agnóstico de proyecto. Lo específico del CIEP (inventario, accesos e incidentes) vive en un registro interno.

---

## Tabla de contenido

1. [Principio fundacional](#1-principio-fundacional)
2. [Qué cuenta como secreto](#2-qué-cuenta-como-secreto)
3. [Dónde viven los secretos](#3-dónde-viven-los-secretos)
4. [Roles y matriz de acceso](#4-roles-y-matriz-de-acceso)
5. [Procedimientos](#5-procedimientos)
6. [Bitácora de incidentes](#6-bitácora-de-incidentes)
7. [Compromisos institucionales pendientes](#7-compromisos-institucionales-pendientes)

---

## 1. Principio fundacional

*Qué aprendes en esta sección:* la regla central de la cual se derivan todas las demás.

> **Cero secretos en código. Cero secretos en documentación. Cero secretos compartidos por canal informal (correo, mensaje, Slack, dictado verbal, captura de pantalla).**

**Única excepción, cerrada.** Los *tokens de cortesía* de §3.4: tokens de APIs públicas, gratuitas y de solo lectura que el CIEP publica a propósito y que están listados ahí, uno por uno. Nada más queda fuera de esta regla.

**Qué cuenta como "secreto"** para efectos de esta política: cualquier credencial que, si cae en manos equivocadas, permite acceso no autorizado a un sistema, dato o servicio del CIEP. La sección 2 lo desglosa por categoría.

**Por qué la regla es absoluta y no condicionada.** Una credencial compartida por canal informal queda fuera del control del CIEP a partir de ese momento: vive en la cache de correo del receptor, en el historial de Slack que sincroniza con la nube del proveedor, en notas personales, en respaldos automáticos del dispositivo. El control institucional sobre dónde está esa credencial se pierde. La política no asume disciplina permanente del personal; asume que las personas olvidan, se distraen, copian y pegan sin pensar, y migra el riesgo al diseño en lugar de al voluntarismo individual.

---

## 2. Qué cuenta como secreto

*Qué aprendes en esta sección:* las categorías de credenciales que esta política cubre, con ejemplos del CIEP.

| Categoría | Qué es | Ejemplo en el CIEP |
|---|---|---|
| Credenciales de servicios web | Contraseñas de cuentas en plataformas externas. | Cuenta institucional en el Banco de Indicadores Económicos (BIE) de INEGI. |
| Tokens API | Llaves que autentican acceso programático a servicios externos sin contraseña interactiva. | Token personal de un investigador para la API de Indicadores del INEGI (`set_token.do`). El token de cortesía que trae `AccesoBIE.ado` no es un secreto: §3.4. |
| Llaves SSH y certificados | Archivos digitales que prueban identidad ante un servidor o ante una autoridad de certificación. | Llave SSH al VPS de IONOS; certificado SSL de `simuladorfiscal.ciep.mx`. |
| Contraseñas de correo institucional | Especialmente las direcciones que sirven como destino de verificación de dominio o de recuperación de cuentas. | `hostmaster.ciep.mx`. |
| Credenciales de infraestructura | Acceso administrativo a servidores, bases de datos, servicios en la nube. | Acceso root al VPS de IONOS. |
| Tokens personales | Tokens de acceso personal (PAT) que un investigador genera contra su propia cuenta para automatizar tareas que tocan datos o servicios institucionales. | PAT de GitHub para scripts que publican releases. |

Si un valor encaja en alguna de estas categorías, esta política lo gobierna. Si hay duda razonable sobre si algo es un secreto, se trata como secreto hasta que el investigador principal determine lo contrario.

---

## 3. Dónde viven los secretos

*Qué aprendes en esta sección:* el único lugar autorizado para almacenar valores reales de credenciales.

> Los valores reales de los secretos viven en una herramienta especializada llamada **gestor de secretos institucional del CIEP**. Ningún otro lugar es autorizado.

### 3.1 Criterios que debe cumplir el gestor de secretos institucional

La herramienta concreta es decisión administrativa, separada de esta política. Cualquier herramienta que adopte el CIEP debe cumplir los siguientes criterios. Si una herramienta falla en uno solo de estos, no califica.

- **Acceso granular** por usuario y por carpeta (no todo o nada).
- **Log de auditoría** que registra quién accedió a qué credencial y cuándo.
- **Recuperación administrativa** si un usuario sale del CIEP (un administrador puede recuperar el control de las credenciales que ese usuario gestionaba).
- **Compartir con caducidad** configurable por credencial.
- **Cifrado en reposo y en tránsito.**

Herramientas como **1Password Teams** o **Bitwarden Teams** cumplen estos criterios y son ejemplos válidos. La elección final corresponde a la administración del CIEP en consulta con el investigador principal.

### 3.2 Qué NO califica como gestor institucional

Las siguientes herramientas son útiles para uso personal y no están prohibidas para el día a día individual, pero **no son adecuadas para almacenar secretos institucionales del CIEP**:

- Apple Keychain personal, gestores integrados en navegadores (Chrome, Firefox, Safari) — son cuentas individuales sin acceso administrativo institucional.
- Notas en aplicaciones como Apple Notes, Google Keep, Notion personal — no cifran al nivel requerido y no registran acceso.
- Archivos cifrados sueltos en disco o en Dropbox — no permiten acceso granular ni auditoría.
- Correos electrónicos a uno mismo, mensajes personales archivados — explícitamente prohibido por la regla del §1.

### 3.3 Carpetas sincronizadas (Dropbox y similares)

> **Ninguna credencial de producción vive en una carpeta sincronizada**, esté o no bajo control de versiones. Ni llaves TLS, ni `.env`, ni `wp-config.php`, ni tokens. El archivo con el valor real vive en el servidor que lo usa; su respaldo, en el gestor de secretos institucional — nunca en una carpeta que se replica a las máquinas del equipo.

Regla añadida el 2026-08-01 (Entrega 1.5, boceto Paquete 2027). El hallazgo que la motivó no fue de git —el repositorio y su historia estaban limpios— sino de Dropbox: una llave privada TLS, dos `wp-config.php` con credenciales de MySQL y dos `.env` en carpetas sincronizadas con quince años de historia y rotación de personal, donde el alcance del acceso es incognoscible. La sección 3 del verificador `05_scripts/pruebas/verificar-gitignore.sh` escanea el árbol real como red de seguridad para git, pero el escaneo no sustituye esta regla: que un archivo de credenciales esté ignorado no significa que deba estar ahí.

### 3.4 Excepción única: tokens de cortesía

> Un **token de cortesía** es el único valor con forma de credencial que el CIEP publica a propósito. No es una categoría abierta: es la lista cerrada del registro de abajo. Todo valor que no esté en ese registro se rige por §1 y §3 sin excepción.

**Para qué existe.** Las herramientas públicas del CIEP deben funcionar recién instaladas. Algunas fuentes de datos públicos piden un token solo para identificar a quien consulta; no protegen nada. Para esas fuentes, y solo para esas, el CIEP registra un token propio y lo distribuye con el código.

**Condiciones (las cuatro a la vez; si falta una, el valor es un secreto y aplica §1).**

1. **API pública, gratuita y de solo lectura.** El token solo identifica al consumidor ante una API de datos públicos sin costo. No da acceso a ningún sistema, cuenta, panel, dato no público ni operación de escritura, del CIEP o de terceros. El peor uso indebido posible es consumir la cuota del propio token.
2. **Designado explícitamente «de cortesía».** Es decisión escrita del investigador principal, tomada antes de que el valor entre al repositorio. Ningún token «se vuelve» de cortesía por haber quedado expuesto: eso es un incidente (§5.4).
3. **Registrado a un correo institucional**, no al de una persona, y emitido para este fin: nunca se reutiliza un token personal ni uno que haya servido para otra cosa.
4. **Listado en el registro de esta sección**, con dueño, lugar donde vive y fecha. Un valor con forma de token que aparezca en el repositorio y no esté en el registro es un incidente (§5.4).

**Lo que la excepción no cubre.** Los tokens personales de los investigadores, aunque sean de la misma API (viven en `set_token.do`, ignorado, y nunca se versionan). Tokens de APIs con costo, con escritura o con datos no públicos. Contraseñas, llaves y cualquier credencial de infraestructura. Tokens expuestos por accidente.

**Registro de tokens de cortesía (lista cerrada).**

| Token | Servicio | Dueño (correo de registro) | Dónde vive | Designado | Estado |
|---|---|---|---|---|---|
| Token de cortesía de `AccesoBIE` | API de Indicadores del INEGI (BIE y BISE) | `info@ciep.mx` | Ver la constante `BIE_TOKEN_CORTESIA` en `AccesoBIE.ado`: es el único archivo de este repo que contiene el valor; en la familia lo traen además `motor/AccesoBIE.ado` del repo privado `SimuladorTabaco` (desde su `v1.0.0`, 2026-11-18) y `paises/MX/ciep/AccesoBIE.ado` del repo privado `heei` (copia sin modificar de `v8.19.1`, desde su rama `precios/pesos-2026`, 2026-11-19; propuesta `v1.1.0`). Ni esta tabla, ni la plantilla, ni la ayuda lo repiten. | 2026-11-18, investigador principal | Activo. Prueba de vida 2026-11-18: 200 (control negativo: 401). Las reposiciones se registran en `CHANGELOG.md`. |

**Cómo se usa.** `AccesoBIE` busca el token en este orden y usa el primero que exista: opción `token()`, global `$BIE_API_TOKEN` (token personal, de `set_token.do`), token de cortesía. La consulta pública de exportación del BIE (.aspx) queda como respaldo en runtime de los tres niveles: si la API no entrega la serie, el comando la baja por ahí y lo avisa.

**Lo que hay que saber del token del INEGI** (constatado el 2026-11-18):

- Es uno por correo, permanente, sin mecanismo de revocación ni de rotación. «Rotar» significa registrar otro correo.
- Se activa por servicio. El DENUE y la API de Indicadores se registran por separado y entregan la misma clave; un token registrado solo en el DENUE no está enrolado en Indicadores (así estuvo este token unos minutos el día de su designación).
- El servicio de datos (`INDICATOR`) no valida el token: entrega la serie con cualquier cadena. Los catálogos (`CL_*`) sí lo validan: responden 401 a un token no enrolado.
- Las fuentes de datos válidas son `BIE-BISE` y `BISE`. La fuente `BIE` a secas responde 400 con cualquier token.
- Registro en la API de Indicadores: `https://www.inegi.org.mx/app/desarrolladores/generatoken/Usuarios/token_Verify.aspx` (es el formulario que muestra `https://www.inegi.org.mx/servicios/api-indicadores/`). La dirección `…/app/api/denue/v1/tokenVerify.aspx`, que el código y la ayuda citaron hasta esta fecha, responde 404 y además era de otro servicio.

**Prueba de vida** (obligatoria en toda reposición, con un token inventado como control negativo en la misma corrida):

```bash
curl -s -o /dev/null -w '%{http_code}\n' \
  "https://www.inegi.org.mx/app/api/indicadores/desarrolladores/jsonxml/CL_UNIT/null/es/BISE/2.0/<TOKEN>?type=json"
```

`200` = activo; `401` = no enrolado en la API de Indicadores. Nunca se valida con `INDICATOR` (devuelve 200 y datos con cualquier cadena) ni con la API del DENUE (es otro servicio, con enrolamiento aparte, y responde HTTP 200 incluso cuando rechaza la clave).

**Si el INEGI bloquea o agota el token de cortesía.** El Simulador no se cae: `AccesoBIE` pasa al respaldo .aspx y lo avisa en pantalla; ese aviso, o un 401 en la prueba de vida, es la señal. La reposición es un solo commit, que toca un archivo de código y el CHANGELOG:

1. Registrar otro correo institucional en la API de Indicadores (y en cada servicio del INEGI que se use).
2. Correr la prueba de vida con su control negativo.
3. Sustituir el valor de la constante en `AccesoBIE.ado` —el único archivo que lo contiene— y anotar la reposición en `CHANGELOG.md`: fecha, correo de registro y resultado de la prueba de vida. La fila del registro solo se toca si cambia el dueño.
4. Publicar como cualquier cambio (pull request, endpoint y Carpeta del Simulador).

No es un incidente de §6, porque no hay secreto comprometido, y no hay historia que reescribir: el token retirado era público por diseño.

**Por qué es aceptable que sea público.** La API es gratuita y sirve datos públicos; el token no autentica al CIEP ante ningún otro sistema; el único riesgo es el consumo de su cuota, y el respaldo .aspx lo absorbe. Consultados el 2026-11-18, los Términos de uso del sitio (`inegi.org.mx/inegi/terminos.html`) no mencionan el token, y la página de la API de Indicadores lo menciona solo para decir cómo se obtiene y dónde va en la consulta; ninguno de los dos prohíbe compartirlo. No se localizó un documento de términos específico de la API.

---

## 4. Roles y matriz de acceso

*Qué aprendes en esta sección:* quién puede acceder a qué tipo de secreto, según su rol en el CIEP.

| Rol | Acceso a secretos del CIEP |
|---|---|
| **Investigador principal** | Permanente, a todos los secretos. |
| **Investigador colaborador con rol de mantenimiento de infraestructura** | Permanente, a secretos relacionados con su rol: SSL del servidor web, VPS de IONOS, deploys del sitio web público, correos de administración de dominio. |
| **Investigador colaborador con rol de análisis fiscal** | Permanente, a secretos relacionados con su trabajo: token BIE, credenciales de cuentas en plataformas de datos económicos. Sin acceso a infraestructura. |
| **Desarrollador externo de infraestructura** | Permanente, granularidad por infraestructura. Acceso administrativo (incluyendo superusuario cuando aplique) a la infraestructura específica que opera (ejemplo: Cloudways). Sin acceso por defecto a otras infraestructuras del CIEP (ejemplo: IONOS). |
| **Investigador colaborador temporal** (becario, consultor externo, residente) | Acceso temporal con caducidad explícita, otorgado caso por caso por el investigador principal. La caducidad se configura en el gestor de secretos, no se asume disciplina manual de revocación. |
| **Investigador CIEP que solo usa el Simulador como herramienta** | Sin acceso a secretos. Su interacción con el Simulador (correr comandos en Stata, leer outputs, citar versiones publicadas) no requiere credenciales. |
| **Cualquier persona externa al CIEP** | Sin acceso. |

**Notas sobre la tabla:**

- "Rol" significa **función dentro del CIEP**, no persona individual. Una misma persona puede tener varios roles simultáneos (por ejemplo, un investigador colaborador puede tener rol de análisis fiscal y rol de mantenimiento de infraestructura a la vez).
- Asignar un rol con acceso a secretos es decisión del investigador principal en consulta con la administración del CIEP. La decisión queda registrada en el gestor de secretos al momento de conceder el acceso.
- **Sobre el desarrollador externo de infraestructura:** este rol cubre a personas contratadas por el CIEP bajo régimen externo (honorarios, contrato de servicios) que operan infraestructura institucional (hosting, dominios, sistemas de gestión de contenido). A diferencia del investigador colaborador, no toca código de los Simuladores CIEP ni decisiones metodológicas; su trabajo es la operación de la infraestructura. El acceso de este rol es por infraestructura específica, no global. Las decisiones administrativas sobre quién recibe acceso (incorporación, modificación, revocación) las toma el investigador principal en consulta técnica con el desarrollador externo de infraestructura, no el desarrollador externo por sí mismo.

---

## 5. Procedimientos

*Qué aprendes en esta sección:* los cinco procedimientos operativos que materializan la política en el día a día.

### 5.1 Incorporación de personal al ecosistema de secretos

**Cuándo aplica:** cuando un nuevo colaborador entra al CIEP con un rol que requiere acceso a uno o más secretos.

1. El investigador principal define qué rol(es) tiene el nuevo colaborador y, en consecuencia, a qué secretos accede.
2. El investigador principal crea la cuenta del nuevo colaborador en el gestor de secretos institucional.
3. El investigador principal le concede acceso a los secretos correspondientes a su rol, con permisos de lectura (no de modificación, salvo justificación documentada).
4. El nuevo colaborador confirma que tiene acceso y reconoce por escrito (un correo de confirmación basta) las reglas de esta política, en particular la regla del §1.

### 5.2 Acceso temporal por solicitud

**Cuándo aplica:** cuando alguien con acceso permanente necesita delegar acceso a un colaborador por una ventana limitada — vacaciones del titular, renovación de certificado programada, intervención puntual de un consultor externo.

1. Identificar la(s) credencial(es) específica(s) requerida(s) y el periodo (idealmente medido en días, no semanas).
2. Crear el acceso en el gestor de secretos con caducidad configurada al final del periodo.
3. Notificar al receptor explicando duración, propósito y la regla del §1 (no propagar la credencial fuera del gestor).
4. Al expirar la caducidad, el gestor revoca el acceso automáticamente. No se requiere intervención manual del titular.

### 5.3 Salida de personal

**Cuándo aplica:** cuando un colaborador deja el CIEP, o cambia a un rol sin acceso a secretos.

1. El investigador principal revoca el acceso del colaborador a todos los secretos en el gestor de secretos institucional.
2. Revisar el log de auditoría para detectar accesos recientes inusuales. El objetivo es prevención, no sospecha por defecto.
3. Considerar rotación de credenciales especialmente sensibles (tokens API críticos, llaves SSH a servidores de producción) si la salida no fue amistosa o si el log muestra patrones inusuales.
4. Confirmar la revocación con un segundo procedimiento independiente cuando aplique. Por ejemplo: cambiar la contraseña root del VPS aunque el ex-colaborador no la tuviera directamente, si tuvo acceso reciente al servidor por otros caminos.

### 5.4 Compromiso de un secreto

**Cuándo aplica:** cuando se detecta o sospecha que un secreto fue expuesto — encontrado en código publicado, enviado por correo a destinatario equivocado, visible en pantalla compartida grabada, presente en una captura de pantalla, o cualquier otra ruta no autorizada.

1. **Asume lo peor.** Si hay duda, trata el secreto como expuesto y procede como si lo estuviera. El costo de una rotación innecesaria es bajo; el costo de no rotar un secreto realmente comprometido puede ser muy alto.
2. **Rotar la credencial** inmediatamente en el servicio externo correspondiente: generar nueva, revocar la vieja.
3. **Actualizar el gestor de secretos** institucional con el nuevo valor. Borrar el viejo del gestor para evitar confusión.
4. **Si el secreto está en código,** sustituirlo en la siguiente actualización del código. Si está expuesto en historia pública de Git, planear la reescritura de historia (operación destructiva, requiere coordinación específica con el investigador principal y con todos los colaboradores que tengan clones del repositorio).
5. **Registrar el incidente** en la bitácora del §6 de este documento. El registro no señala culpables; describe modo de exposición, respuesta, y mejora aplicada.

### 5.5 Rotación periódica

**Cuándo aplica:** como mantenimiento preventivo, sin que medie compromiso conocido.

Calendario sugerido (afinable con el investigador principal según riesgo del secreto):

- **Anual:** contraseñas de cuentas en servicios externos que no soportan llaves SSH o tokens (servicios que se acceden únicamente por contraseña tradicional).
- **Cada 6 meses:** tokens API de servicios de datos críticos (BIE de INEGI y similares). Mantener registro de la fecha de la última rotación en el gestor de secretos, junto a la credencial. (El INEGI no ofrece rotación ni revocación: ahí «rotar» es registrar otro correo; ver §3.4.)
- **Cada renovación de certificado SSL:** llaves SSL del servidor web, si la renovación implica generar nueva llave (depende del flujo elegido).
- **Inmediato y sin esperar calendario:** cualquier credencial expuesta o sospechada de exposición, según §5.4.

### 5.6 Incorporación, modificación y salida de desarrolladores externos de infraestructura

**Cuándo aplica:** cuando una persona contratada por el CIEP bajo régimen externo va a operar infraestructura institucional (Cloudways, IONOS, u otras que el CIEP adopte en el futuro), o cuando un desarrollador externo de infraestructura existente cambia de alcance o deja de colaborar.

**Incorporación.** El procedimiento mínimo:

1. El investigador principal define qué infraestructura específica va a operar el nuevo desarrollador externo y con qué nivel de privilegio.
2. El investigador principal toma la decisión administrativa de otorgar acceso. Si hay un desarrollador externo de infraestructura ya activo en esa infraestructura (caso típico: incorporar a alguien a un equipo donde otro ya opera), puede consultar técnicamente con esa persona, pero la decisión sigue siendo del investigador principal.
3. Se crea cuenta en la infraestructura correspondiente con los privilegios mínimos necesarios para el trabajo definido (no más).
4. El nuevo desarrollador firma reconocimiento por escrito de las reglas de esta política, en particular el principio del §1 (cero secretos en canales informales).

**Modificación de alcance.** Si un desarrollador externo de infraestructura va a recibir acceso a una infraestructura adicional, o ampliar privilegios en la que ya opera, aplica el mismo procedimiento de incorporación para la infraestructura nueva o el privilegio nuevo. La decisión la toma el investigador principal.

**Salida.** Cuando un desarrollador externo de infraestructura deja de colaborar con el CIEP:

1. **Revocación inmediata de todos sus accesos** a las infraestructuras del CIEP. La revocación no se posterga aunque la salida sea amistosa.
2. **Rotación de credenciales** de las infraestructuras a las que tuvo acceso administrativo. Esto incluye cambiar contraseñas maestras de la cuenta (Cloudways, IONOS u otra), generar nuevas llaves SSH si las había, y cualquier otra credencial que él pudo haber conocido en años de operación.
3. **Período de transición previo a la salida (cuando es amistosa y planificada):** si la salida está agendada con anticipación, el desarrollador externo puede transferir conocimiento operativo en el período previo a la fecha de revocación. La transición NO es ventana de gracia post-revocación; es ventana de transferencia pre-revocación.
4. **Si la salida es conflictiva o súbita:** revocación inmediata y rotación sin período de transición. El conocimiento operativo se reconstruye desde lo que la documentación operativa del CIEP capture.

**Nota institucional sobre rotación:** la rotación tras la salida de un desarrollador externo de infraestructura no implica desconfianza personal. Es práctica estándar de seguridad institucional, aplicada por igual a salidas amistosas y conflictivas. Una vez que alguien sale del CIEP, las credenciales que conoció dejan de ser válidas, independientemente de la naturaleza de la salida.

---

## 6. Bitácora de incidentes

Cada incidente se registra con fecha, modo de exposición, respuesta y mejora aplicada. El registro es interno: lo lleva el investigador principal fuera de este repositorio, que es público. Las reglas que salieron de cada incidente están en las secciones 3 a 5.

---

## 7. Compromisos institucionales pendientes

Se siguen en el mismo registro interno.

---

## Bitácora de cambios de este documento

| Fecha | Versión | Cambios |
|---|---|---|
| 2026-05-12 | 1.0 | Versión inicial. Articula el principio fundacional (cero secretos en código, documentación o canales informales), define categorías de secretos, criterios para el gestor institucional, matriz de acceso por rol, cinco procedimientos operativos (incorporación, acceso temporal, salida, compromiso, rotación), y la bitácora de incidentes arrancando con la exposición histórica del token BIE (2018-2026). Diseñada para ser portable a contextos institucionales hermanos; el apéndice A aplica la política al caso específico del Simulador Fiscal CIEP. |
| 2026-05-14 | 1.1 | Incorpora la categoría de rol **desarrollador externo de infraestructura** (§4) y su procedimiento (§5.6). |
| 2026-11-18 | 1.1 + §3.4 | Agrega **§3.4 (Excepción única: tokens de cortesía)**: cuatro condiciones acumulativas, registro cerrado con su primera fila (token de la API de Indicadores del INEGI, `info@ciep.mx`; el valor vive solo en `AccesoBIE.ado`), hechos del token del INEGI (uno por correo, sin revocación, activación por servicio), prueba de vida con `CL_UNIT` y procedimiento de reposición. Punteros en §1, §2, §5.5 y A.1; cierre del incidente del token del BIE en §6 (sin revocación posible; riesgo residual aceptado). No consume la v1.2, reservada en A.5. |
| 2026-11-19 | 1.1 + §3.4 | Registro de §3.4: el token de cortesía de `AccesoBIE` vive también en `paises/MX/ciep/AccesoBIE.ado` del repo privado `heei` (copia sin modificar de `v8.19.1`, propuesta `v1.1.0` de HEEI). Solo cambia la celda «Dónde vive» del registro. |
| 2026-12-25 | 1.2 | El documento conserva solo las reglas. Lo específico de la operación pasa a un registro interno. Las reglas no cambian. |

---

# Parte II — Marco de ciclo de vida de productos del Ecosistema CIEP

**Versión:** v1.0 — punto de partida, pendiente de validación de dirección del CIEP  
**Fecha:** 2026-05-15  
**Estado:** marco de decisión. NO es política ratificada. La autoridad de decisión definida en la sección 5 requiere validación de dirección del CIEP antes de ejercerse caso por caso.

---

**Qué resuelve este marco.** Antes de este documento, las decisiones sobre qué hacer con un producto del Ecosistema CIEP cuando envejece o se descontinúa se tomaban caso por caso, sin criterio escrito. Este marco formaliza el criterio: qué se conserva, qué se puede retirar, y quién tiene la autoridad para decidirlo en cada caso concreto.

---

## Tabla de contenido

1. [Ubicación en el Ecosistema CIEP](#1-ubicación-en-el-ecosistema-ciep)
2. [La distinción central: documento bandera vs. micrositio](#2-la-distinción-central-documento-bandera-vs-micrositio)
3. [El marco de decisión](#3-el-marco-de-decisión)
4. [Autoridad de decisión](#4-autoridad-de-decisión)
5. [Productos pendientes de clasificar](#5-productos-pendientes-de-clasificar)
6. [Estado del documento](#6-estado-del-documento)
7. [Bitácora de cambios](#7-bitácora-de-cambios)

---

## 1. Ubicación en el Ecosistema CIEP

*Qué aprendes en esta sección:* cómo encaja este marco en la arquitectura general del Ecosistema CIEP.

El **Ecosistema CIEP** es el conjunto completo de productos digitales, infraestructura y dominios del CIEP (definición formal en el vocabulario de `02_governance/README.md`). Sus componentes incluyen los Simuladores CIEP (herramientas interactivas de análisis fiscal), los Micrositios (sitios web narrativos que presentan estudios y análisis al público general), el sitio principal `ciep.mx`, y la infraestructura compartida.

La arquitectura y la distribución de los **Simuladores CIEP** están descritas en `arquitectura.md`. Este documento aplica a un conjunto más amplio: todos los productos del Ecosistema CIEP, incluyendo los Micrositios, cuando enfrentan la decisión de qué hacer con ellos al envejecer o descontinuarse.

---

## 2. La distinción central: documento bandera vs. micrositio

*Qué aprendes en esta sección:* por qué el activo con valor citable no es el micrositio, y qué consecuencias prácticas tiene esa distinción.

Antes de decidir el destino de cualquier producto del CIEP, hay que tener clara una distinción que cambia por completo el análisis:

### El documento bandera

El **documento bandera** es el estudio, análisis o informe del CIEP en sí: el texto con la metodología, los datos y los hallazgos. Es lo que se cita en artículos académicos, lo que aparece referenciado en prensa, lo que tiene valor de conservación permanente. Una vez publicado, su acceso debe mantenerse indefinidamente en `ciep.mx`.

### El micrositio

El **micrositio** es el contenedor web que explica el documento bandera de manera visual e interactiva para una audiencia más amplia. Es la capa de presentación: lo que un ciudadano ve cuando entra a `nombredelestudio.ciep.mx`. El micrositio no es la fuente citable — es la interfaz didáctica hacia el documento bandera.

### Un ejemplo concreto

Imagina un estudio del CIEP sobre pensiones publicado en 2017. El **documento bandera** es el PDF del informe con el análisis, los datos y las conclusiones: ese documento se cita, se referencia, se descarga. El **micrositio** `pensionesenmexico.ciep.mx` es el sitio web que explica visualmente ese mismo informe con gráficas interactivas.

Con el tiempo, los datos del micrositio envejecen. Pero el documento bandera no pierde valor porque sigue siendo la fuente original citada. La pregunta de governance no es "¿conservamos el producto?", sino "¿de cuál de los dos estamos hablando?".

### Por qué esta distinción importa

Disuelve la tensión entre "conservar lo citable" y "limpiar productos viejos":

- El **documento bandera** se conserva permanente e inmutable en `ciep.mx`. Punto. No hay decisión que tomar.
- El **micrositio** es reemplazable. Se puede mantener con un aviso de desactualización, archivar, o dar de baja, sin destruir el valor citable que vive en el documento bandera.

---

## 3. El marco de decisión

*Qué aprendes en esta sección:* las cuatro reglas que determinan el destino de cada elemento del Ecosistema CIEP.

| Elemento | Destino | Razón |
|---|---|---|
| **Documento bandera** (el estudio, análisis o informe del CIEP) | Permanece accesible de forma permanente en `ciep.mx`. Inmutable. | Es el activo citable. Romper su acceso daña la credibilidad institucional del CIEP como think tank. Un artículo que lo cita y encuentra un enlace roto manda la señal de que el CIEP no cuida su producción intelectual. |
| **Micrositio con datos viejos, pero cuyo documento bandera sigue vigente y accesible** | Se mantiene en vivo con un aviso visible en la página de inicio: "Datos de [año]. Este micrositio no se actualiza actualmente." | Bajo costo de mantenimiento. No rompe los enlaces históricos que circulan en redes, prensa y documentos externos. El valor citable está protegido aparte, en el documento bandera. El aviso de desactualización es transparencia institucional, no debilidad. |
| **Micrositio sin documento bandera asociado, o producto técnico descontinuado** | Se da de baja del aire. El código y el contenido se conservan en el repositorio institucional o en Dropbox, según corresponda. | No hay activo citable que proteger. Mantener el producto vivo solo suma deuda operativa sin beneficio institucional. La baja es limpieza, no pérdida. |
| **Cualquier decisión de descontinuar un producto del Ecosistema CIEP** | El investigador principal propone; la dirección del CIEP valida. | Descontinuar un producto no es una decisión técnica de infraestructura. Es una decisión sobre qué representa públicamente el CIEP. Requiere validación institucional explícita. (Ver sección 4.) |

---

## 4. Autoridad de decisión

*Qué aprendes en esta sección:* quién decide qué, y por qué la cadena de autoridad es la que es.

Para **cualquier decisión de descontinuar un producto** del Ecosistema CIEP, el proceso es:

1. El **investigador principal** documenta la propuesta: qué producto, por qué, qué destino propone (baja, archivo, mantener con aviso), y si hay documento bandera asociado vigente.
2. La **dirección del CIEP** revisa y valida antes de que se ejecute cualquier acción.

**Por qué este proceso.** La tentación de tratar la descontinuación como decisión técnica ("ya no lo mantenemos, lo bajamos") es comprensible, pero equivocada. Los productos del CIEP tienen presencia pública: están referenciados en prensa, en notas de política, en presentaciones de terceros, en documentos de otros think tanks. Dar de baja un producto sin validación institucional puede crear inconsistencias públicas que el CIEP no anticipó. La dirección tiene el contexto institucional para evaluar ese riesgo.

La validación técnica (¿existe el documento bandera?, ¿qué enlaces externos apuntan a este producto?) la hace el investigador principal. La validación institucional (¿es prudente para el CIEP?, ¿hay compromisos externos que considerar?) la hace la dirección.

---

## 5. Productos pendientes de clasificar

*Qué encuentras en esta sección:* la lista de productos cuyo destino bajo este marco aún no ha sido determinado, con las razones por las que la clasificación está pendiente.

El marco de decisión está definido. Su aplicación caso por caso requiere dos confirmaciones que aún no se tienen:

1. **Confirmación de qué micrositios tienen documento bandera asociado vigente y accesible en `ciep.mx`.** La mayoría de los micrositios narrativos probablemente tienen uno, pero no está verificado producto por producto.
2. **Validación de la dirección del CIEP** para cualquier descontinuación concreta.

Hasta que ambas confirmaciones existan para cada producto, **ningún destino está pre-decidido aquí**. La siguiente tabla registra los productos que requieren clasificación, con la información disponible:

| Producto | Datos aproximados | Situación conocida |
|---|---|---|
| Las pensiones en México | 2017 | Micrositio activo o archivado; clasificación pendiente |
| Gasto educativo | 2015 | Micrositio activo o archivado; clasificación pendiente |
| Ingresos públicos en México | 2021 | Micrositio activo o archivado; clasificación pendiente |
| La Vacuna Contra la Desigualdad | 2021 | Micrositio activo o archivado; clasificación pendiente |
| Energía y Finanzas Públicas | 2023 | Micrositio activo o archivado; clasificación pendiente |
| Desarrollo Sostenible | 2023 | Micrositio activo o archivado; clasificación pendiente |
| Aportación fiscal PEMEX | — | Clasificación pendiente |
| Simulador Singapur | — | Clasificación pendiente |
| Tu dinero tu gobierno | — | Clasificación pendiente |
| ITED | — | Producto mencionado en sesión como descontinuado; requiere validación de dirección para ejecutar la baja formal |
| Comunidad CIEP | — | Producto mencionado en sesión como descontinuado; requiere validación de dirección para ejecutar la baja formal |

**Nota sobre ITED y Comunidad CIEP.** Ambos fueron mencionados en la sesión de trabajo donde se construyó este marco como ejemplos del caso "micrositio sin documento bandera asociado o producto técnico descontinuado". Sin embargo, la baja formal de cualquier producto —aunque técnicamente ya no esté activo— requiere la validación de dirección del CIEP establecida en la sección 4. El criterio técnico ya existe; la validación institucional está pendiente.

**Esta sección es negative documentation** — documenta explícitamente lo que no se sabe y lo que no se ha decidido. Es trabajo pendiente, no omisión.

---

## 6. Estado del documento

- **Versión:** v1.0
- **Naturaleza:** marco de decisión, punto de partida. NO es política ratificada.
- **Pendiente:** validación de dirección del CIEP antes de que la autoridad de decisión definida en la sección 4 se ejerza en cualquier caso concreto.
- **Próximos pasos:** (1) verificar qué micrositios de la lista de la sección 5 tienen documento bandera asociado vigente en `ciep.mx`; (2) presentar el marco a la dirección del CIEP para validación; (3) aplicar el marco producto por producto con la autorización correspondiente.

---

## 7. Bitácora de cambios

| Versión | Fecha | Cambio |
|---|---|---|
| v1.0 | 2026-05-15 | Creación del documento. Marco de cuatro reglas; distinción documento bandera vs. micrositio; autoridad de decisión; once productos listados como pendientes de clasificar. |
