# Políticas institucionales del CIEP

Dos políticas en un documento:

- **Parte I. Contraseñas y otros secretos.** Qué es un secreto, dónde se guarda, quién lo ve y qué hacer si se expone.
- **Parte II. Qué hacer con un producto que envejece.** Qué se conserva siempre y qué se puede retirar.

| Si te pasa esto | Ve a |
|---|---|
| **Se expuso una contraseña o un token, o crees que se expuso** | [Parte I, 5.4](#54-compromiso-de-un-secreto). Actúa ya |
| No sabes si algo es un secreto | [Parte I, 2](#2-qué-cuenta-como-secreto) |
| Tienes que guardar o compartir una contraseña | [Parte I, 3](#3-dónde-viven-los-secretos) y [5.2](#52-acceso-temporal-por-solicitud) |
| Alguien entra al CIEP o se va | [Parte I, 5.1](#51-incorporación-de-personal), [5.3](#53-salida-de-personal) y [5.6](#56-desarrolladores-externos-de-infraestructura) |
| El INEGI bloqueó el token que trae el Simulador | [Parte I, 3.4](#34-excepción-única-tokens-de-cortesía) |
| Un micrositio ya tiene datos viejos | [Parte II, 3](#3-qué-se-hace-con-cada-cosa) |

---

# Parte I — Contraseñas y otros secretos

**Para quién:** toda persona del CIEP que recibe, crea o administra una contraseña, un token o una llave.

**Por qué importa:** con un secreto expuesto, alguien puede ver o alterar datos, hacerse pasar por el CIEP o cerrarnos una fuente que costó años construir. Ya nos pasó una vez. Estas reglas buscan que no se repita y que, si se repite, la respuesta sea rápida y ordenada.

**Dónde aplica:** hoy, en el Simulador Fiscal CIEP; de forma automática, en todo proyecto nuevo del CIEP que use credenciales. No depende de un proyecto en particular, así que otra institución puede adaptarla; por ejemplo, la unidad de Análisis Fiscal y Sostenibilidad de Consejo Nuevo León. El inventario, los accesos y los incidentes del CIEP viven en un registro interno.

## 1. Principio fundacional

> **Cero secretos en código. Cero secretos en documentación. Cero secretos compartidos por canal informal: correo, mensaje, Slack, dictado verbal o captura de pantalla.**

**Hay una sola excepción, y está cerrada:** los *tokens de cortesía* de la sección 3.4. Son tokens de datos públicos, gratuitos y de solo lectura, que el CIEP publica a propósito y enlista uno por uno.

**Por qué no hay más excepciones.** Una contraseña enviada por correo o por Slack se copia sola: en la nube del proveedor, en notas personales, en respaldos del teléfono. Desde ese momento ya no sabemos dónde está. Todos olvidamos, nos distraemos y copiamos sin pensar; por eso la protección está en la regla y no en la buena voluntad.

## 2. Qué cuenta como secreto

Es un secreto toda credencial que, en manos equivocadas, da acceso no autorizado a un sistema, dato o servicio del CIEP.

| Tipo | Qué es | Ejemplo |
|---|---|---|
| Cuentas en servicios web | Contraseñas de plataformas externas | Cuenta institucional en el Banco de Indicadores Económicos (BIE) del INEGI |
| Tokens de API | Llaves con que un programa entra a un servicio sin teclear contraseña | Token personal de un investigador para la API de Indicadores del INEGI (`set_token.do`). El token de cortesía de `AccesoBIE.ado` no es un secreto: sección 3.4 |
| Llaves SSH y certificados | Archivos que prueban identidad ante un servidor o una autoridad de certificación | Llave SSH al VPS de IONOS; certificado SSL de `simuladorfiscal.ciep.mx` |
| Correo institucional | Sobre todo, las direcciones que verifican un dominio o recuperan una cuenta | `hostmaster.ciep.mx` |
| Infraestructura | Acceso de administrador a servidores, bases de datos y servicios en la nube | Acceso root al VPS de IONOS |
| Tokens personales | Los que un investigador genera en su propia cuenta (PAT) para tareas que tocan datos o servicios del CIEP | PAT de GitHub para guiones que publican versiones |

**Si dudas, trátalo como secreto** hasta que el investigador principal diga lo contrario.

## 3. Dónde viven los secretos

> Los valores reales viven en el **gestor de secretos institucional del CIEP**. Ningún otro lugar está autorizado.

El CIEP todavía no adopta la herramienta. La elige la administración, en consulta con el investigador principal.

### 3.1 Criterios que debe cumplir el gestor

Si falla en uno, no califica.

- **Permisos por persona y por carpeta,** no todo o nada.
- **Registro de accesos:** quién vio qué credencial y cuándo.
- **Recuperación:** si alguien se va, un administrador recupera el control de lo que esa persona gestionaba.
- **Caducidad** configurable para cada credencial compartida.
- **Cifrado** al guardar y al transmitir.

**1Password Teams** y **Bitwarden Teams** cumplen los cinco.

### 3.2 Qué NO califica como gestor

Puedes usarlos para lo personal, pero no para secretos del CIEP:

- **Apple Keychain y los gestores de Chrome, Firefox o Safari.** Son cuentas individuales; el CIEP no las administra.
- **Apple Notes, Google Keep o un Notion personal.** No cifran lo suficiente ni registran accesos.
- **Archivos cifrados sueltos, en disco o en Dropbox.** No permiten dar permisos por persona ni saber quién entró.
- **Correos a ti mismo o mensajes archivados.** Los prohíbe la sección 1.

### 3.3 Carpetas sincronizadas: Dropbox y similares

> **Ninguna credencial de producción vive en una carpeta sincronizada,** esté o no en Git. Ni llaves TLS, ni `.env`, ni `wp-config.php`, ni tokens.

El archivo con el valor real vive en el servidor que lo usa. Su respaldo, en el gestor; nunca en una carpeta que se copia a las máquinas del equipo.

**De dónde salió.** Se agregó el 2026-08-01, después de encontrar en carpetas de Dropbox una llave privada TLS, dos `wp-config.php` con contraseñas de MySQL y dos `.env`. Con quince años de historia y cambios de personal, es imposible saber quién tuvo acceso. En Git no había nada.

**Que Git ignore un archivo no significa que pueda estar ahí.** La sección 3 de `05_scripts/pruebas/verificar-gitignore.sh` revisa los archivos como red de seguridad, pero no sustituye esta regla.

### 3.4 Excepción única: tokens de cortesía

> Un **token de cortesía** es el único valor con forma de credencial que el CIEP publica a propósito. La lista está cerrada: es el registro de abajo. Lo que no esté ahí se rige por las secciones 1 y 3.

**Para qué existe.** Las herramientas públicas del CIEP deben funcionar recién instaladas. Algunas fuentes de datos públicos piden un token solo para identificar a quien consulta; no protegen nada. Para esas fuentes, y solo para esas, el CIEP registra un token propio y lo distribuye con el código.

**Debe cumplir las cuatro condiciones.** Si falta una, es un secreto.

1. **API pública, gratuita y de solo lectura.** No da acceso a ningún sistema, cuenta, panel, dato no público ni operación de escritura, del CIEP o de terceros. Lo peor que puede pasar es que alguien agote su cuota.
2. **Designado «de cortesía» por escrito,** por el investigador principal y antes de entrar al repositorio. Un token expuesto por accidente no se vuelve de cortesía: es un incidente, sección 5.4.
3. **Registrado con un correo institucional** y emitido para este fin. Nunca se reutiliza un token personal ni uno que haya servido para otra cosa.
4. **Anotado en este registro,** con dueño, lugar y fecha. Un token que aparezca en el repositorio y no esté aquí es un incidente, sección 5.4.

**No cubre:** los tokens personales, aunque sean de la misma API (viven en `set_token.do`, que Git ignora, y nunca se versionan); las API con costo, con escritura o con datos no públicos; contraseñas, llaves y credenciales de infraestructura; ni tokens expuestos por accidente.

**Registro de tokens de cortesía**

| Token | Servicio | Dueño (correo de registro) | Dónde vive | Designado | Estado |
|---|---|---|---|---|---|
| Token de cortesía de `AccesoBIE` | API de Indicadores del INEGI (BIE y BISE) | `info@ciep.mx` | Ver la constante `BIE_TOKEN_CORTESIA` en `AccesoBIE.ado`: es el único archivo de este repo que contiene el valor; en la familia lo traen además `motor/AccesoBIE.ado` del repo privado `SimuladorTabaco` (desde su `v1.0.0`, 2026-11-18) y `paises/MX/ciep/AccesoBIE.ado` del repo privado `heei` (copia sin modificar de `v8.19.1`, desde su rama `precios/pesos-2026`, 2026-11-19; propuesta `v1.1.0`). Ni esta tabla, ni la plantilla, ni la ayuda lo repiten. | 2026-11-18, investigador principal | Activo. Prueba de vida 2026-11-18: 200 (control negativo: 401). Las reposiciones se registran en `CHANGELOG.md`. |

**Por qué puede ser público.** La API es gratuita y sirve datos públicos, y el token no abre ningún otro sistema del CIEP. Lo único que se arriesga es la cuota, y para eso hay respaldo. El 2026-11-18 revisamos los Términos de uso del sitio (`inegi.org.mx/inegi/terminos.html`), que no mencionan el token, y la página de la API de Indicadores, que solo dice cómo obtenerlo y dónde ponerlo. Ninguno prohíbe compartirlo. No encontramos términos específicos de la API.

**Cómo se usa.** `AccesoBIE` toma el primero que exista:

1. la opción `token()`;
2. la global `$BIE_API_TOKEN`, el token personal que carga `set_token.do`;
3. el token de cortesía.

Si la API no entrega la serie, con cualquiera de los tres, el comando la baja de la consulta pública del BIE (.aspx) y lo avisa.

#### Si el INEGI bloquea o agota el token

El Simulador no se cae: usa el respaldo .aspx. La señal es ese aviso en pantalla, o un 401 en la prueba de vida. Reponerlo es un solo commit, que toca un archivo de código y el `CHANGELOG.md`:

1. Registra otro correo institucional en la API de Indicadores, y en cada servicio del INEGI que se use.
2. Corre la prueba de vida, con su control negativo.
3. Cambia el valor de la constante en `AccesoBIE.ado`, el único archivo que lo contiene. Anota en `CHANGELOG.md` la fecha, el correo de registro y el resultado de la prueba. El registro de arriba solo se toca si cambia el dueño.
4. Publica como cualquier cambio: pull request, endpoint y Carpeta del Simulador.

No es un incidente de la sección 6 ni hay que reescribir la historia de Git: ese token era público a propósito.

#### Prueba de vida

Es obligatoria en toda reposición. En la misma corrida, prueba también un token inventado: es el control negativo y debe fallar.

```bash
curl -s -o /dev/null -w '%{http_code}\n' \
  "https://www.inegi.org.mx/app/api/indicadores/desarrolladores/jsonxml/CL_UNIT/null/es/BISE/2.0/<TOKEN>?type=json"
```

- `200`: activo.
- `401`: no está dado de alta en la API de Indicadores.
- **No valides con `INDICATOR`:** devuelve 200 y datos con cualquier texto.
- **No valides con la API del DENUE:** es otro servicio, con alta aparte, y responde HTTP 200 aunque rechace la clave.

#### Lo que hay que saber del token del INEGI

Comprobado el 2026-11-18.

- **Es uno por correo y permanente.** No se puede revocar ni rotar. «Rotar» significa registrar otro correo.
- **Se activa por servicio.** El DENUE y la API de Indicadores se registran por separado y entregan la misma clave. Un token registrado solo en el DENUE no sirve en Indicadores; así estuvo este unos minutos el día de su designación.
- **Los datos no validan el token; los catálogos, sí.** `INDICATOR` entrega la serie con cualquier texto. `CL_*` responde 401 a un token no dado de alta.
- **Las fuentes válidas son `BIE-BISE` y `BISE`.** `BIE` a secas responde 400 con cualquier token.
- **Dónde se registra:** `https://www.inegi.org.mx/app/desarrolladores/generatoken/Usuarios/token_Verify.aspx`, el formulario que muestra `https://www.inegi.org.mx/servicios/api-indicadores/`. La dirección `…/app/api/denue/v1/tokenVerify.aspx`, que el código y la ayuda citaron hasta esa fecha, responde 404 y era de otro servicio.

## 4. Roles y matriz de acceso

El acceso depende de la función, no de la persona. Alguien puede tener varias a la vez.

| Rol | A qué secretos accede |
|---|---|
| **Investigador principal** | A todos, de forma permanente |
| **Investigador colaborador, mantenimiento de infraestructura** | Permanente, a los de su función: SSL del servidor web, VPS de IONOS, publicación del sitio y correos de administración de dominio |
| **Investigador colaborador, análisis fiscal** | Permanente, a los de su trabajo: token BIE y cuentas en plataformas de datos económicos. Sin acceso a infraestructura |
| **Desarrollador externo de infraestructura** | Permanente, solo a la infraestructura que opera (por ejemplo, Cloudways), incluso como superusuario si hace falta. Sin acceso por defecto a las demás (por ejemplo, IONOS) |
| **Investigador colaborador temporal:** becario, consultor externo o residente | Temporal, caso por caso, otorgado por el investigador principal. La caducidad se configura en el gestor; no se confía en acordarse de quitarlo |
| **Investigador CIEP que solo usa el Simulador** | A ninguno. Correr comandos, leer resultados y citar versiones no lo requiere |
| **Persona externa al CIEP** | A ninguno |

**Quién da el acceso.** El investigador principal, en consulta con la administración del CIEP. Queda registrado en el gestor al concederlo.

**Sobre el desarrollador externo de infraestructura.** Trabaja por honorarios o contrato de servicios y opera hosting, dominios o sistemas de contenido. No toca el código de los Simuladores CIEP ni las decisiones de método. Se le puede consultar lo técnico, pero no decide quién entra, quién cambia de alcance ni quién sale: eso lo decide el investigador principal.

## 5. Procedimientos

### 5.1 Incorporación de personal

Cuando alguien entra al CIEP con un rol que necesita secretos.

1. El investigador principal define su rol o roles y, con eso, a qué secretos accede.
2. Le crea una cuenta en el gestor.
3. Le da acceso de lectura a lo de su rol. Permiso para modificar, solo con una justificación escrita.
4. La persona confirma que tiene acceso y acepta por escrito estas reglas, en particular la sección 1. Basta un correo.

### 5.2 Acceso temporal por solicitud

Cuando alguien con acceso permanente necesita delegarlo por un tiempo: vacaciones, renovar un certificado o el trabajo puntual de un consultor externo.

1. Identifica qué credenciales hacen falta y por cuánto tiempo; de preferencia días, no semanas.
2. Crea el acceso en el gestor, con caducidad al final del periodo.
3. Avisa a quien lo recibe: cuánto dura, para qué es y que no puede sacar la credencial del gestor.
4. Al vencer, el gestor retira el acceso solo. Nadie tiene que acordarse.

### 5.3 Salida de personal

Cuando alguien deja el CIEP o pasa a un rol sin secretos.

1. El investigador principal le retira todos los accesos en el gestor.
2. Revisa en el registro si hubo accesos recientes inusuales. Es prevención, no sospecha.
3. Considera cambiar las credenciales más sensibles, como tokens de API críticos y llaves SSH de servidores de producción, si la salida no fue amistosa o si el registro muestra algo raro.
4. Confirma el retiro por un segundo camino cuando aplique. Por ejemplo, cambia la contraseña root del VPS si la persona entró hace poco al servidor por otra vía, aunque no tuviera esa contraseña.

### 5.4 Compromiso de un secreto

Cuando un secreto se expuso o se sospecha: apareció en código publicado, se mandó a un correo equivocado, se vio en una grabación de pantalla o en una captura, o salió por cualquier otra vía no autorizada.

1. **Asume lo peor.** Si dudas, trátalo como expuesto. Cambiarlo de más cuesta poco; no cambiarlo puede costar mucho.
2. **Cámbialo de inmediato** en el servicio: genera uno nuevo y revoca el viejo.
3. **Actualiza el gestor** con el valor nuevo y borra el viejo, para que nadie los confunda.
4. **Si estaba en el código,** sustitúyelo en la siguiente actualización. Si quedó en la historia pública de Git, hay que planear reescribirla. Esa operación destruye historia: se coordina con el investigador principal y con todos los que tengan una copia del repositorio.
5. **Regístralo,** como dice la sección 6. No se señalan culpables: se anota cómo pasó, qué se hizo y qué mejoró.

### 5.5 Rotación periódica

Cambiar credenciales por prevención, aunque no haya pasado nada. El calendario es sugerido y se ajusta con el investigador principal según el riesgo.

| Cada cuándo | Qué |
|---|---|
| Un año | Contraseñas de servicios externos que no aceptan llaves SSH ni tokens |
| Seis meses | Tokens de API de datos críticos, como el BIE del INEGI. La fecha del último cambio se anota en el gestor, junto a la credencial ^1 |
| Cada renovación del certificado SSL | Llaves SSL del servidor web, si la renovación genera una nueva |
| De inmediato | Toda credencial expuesta o sospechosa: sección 5.4 |

^1 El INEGI no permite rotar ni revocar: ahí se registra otro correo, sección 3.4.

### 5.6 Desarrolladores externos de infraestructura

Cuando una persona externa va a operar infraestructura del CIEP (Cloudways, IONOS u otra), cambia de alcance o deja de colaborar.

**Entrada**

1. El investigador principal define qué infraestructura va a operar y con qué privilegios.
2. Decide si otorga el acceso. Puede consultar lo técnico con quien ya opere esa infraestructura, pero la decisión es suya.
3. Se crea la cuenta con los privilegios mínimos para ese trabajo.
4. La persona firma que conoce estas reglas, en particular la sección 1.

**Cambio de alcance.** Para darle otra infraestructura, o más privilegios en la misma, se repiten los pasos de entrada para lo nuevo. Decide el investigador principal.

**Salida**

1. **Se retiran de inmediato todos sus accesos,** aunque la salida sea amistosa.
2. **Se cambian las credenciales** de toda infraestructura que administró: contraseñas maestras (Cloudways, IONOS u otra), llaves SSH y cualquier otra que haya podido conocer.
3. **Si la salida es amistosa y planeada,** transfiere lo que sabe antes de la fecha de retiro. Después de esa fecha no hay periodo de gracia.
4. **Si es conflictiva o súbita,** se retira y se cambia todo sin transición. Lo que sabía se reconstruye con la documentación.

Cambiar las credenciales no es desconfianza. Se hace igual en toda salida: lo que alguien conoció deja de servir cuando se va.

## 6. Bitácora de incidentes

Cada incidente se registra con fecha, cómo se expuso, qué se hizo y qué mejoró. Lo lleva el investigador principal en un registro interno, fuera de este repositorio, que es público. Las reglas que salieron de cada incidente están en las secciones 3 a 5.

## 7. Compromisos pendientes

Se siguen en el mismo registro interno.

---

# Parte II — Qué hacer con un producto que envejece

> **Es un marco de decisión, no una política ratificada.** Falta que lo valide la dirección del CIEP. Hasta entonces, nadie ejerce la autoridad de la sección 4 en un caso concreto.

**Qué resuelve.** Antes, cada vez que un producto envejecía se decidía sin criterio escrito. Aquí está qué se conserva, qué se puede retirar y quién lo decide.

## 1. A qué aplica

A todos los productos del **Ecosistema CIEP**: los Simuladores CIEP, los Micrositios, el sitio `ciep.mx` y la infraestructura que comparten. La definición está en el vocabulario del [README](README.md#vocabulario). Cómo se organizan y distribuyen los Simuladores está en [`arquitectura.md`](arquitectura.md).

## 2. La distinción central: documento bandera y micrositio

| | Documento bandera | Micrositio |
|---|---|---|
| **Qué es** | El estudio, análisis o informe: método, datos y hallazgos | El sitio web que lo explica de forma visual a más personas |
| **¿Se cita?** | Sí, en artículos académicos y en prensa | No es la fuente |
| **¿Se puede retirar?** | Nunca. Queda en `ciep.mx`, permanente y sin cambios | Sí: con aviso, archivado o dado de baja |

**Un ejemplo imaginario.** El CIEP publica en 2017 un estudio sobre pensiones. El PDF con el análisis es el documento bandera. El sitio `pensionesenmexico.ciep.mx`, con gráficas interactivas, es el micrositio. Con los años, los datos del sitio envejecen; el PDF no pierde valor, porque sigue siendo la fuente que se cita.

Por eso la pregunta no es «¿conservamos el producto?», sino «¿de cuál de los dos hablamos?».

## 3. Qué se hace con cada cosa

| Qué es | Qué se hace | Por qué |
|---|---|---|
| **Documento bandera** | Queda accesible para siempre en `ciep.mx`, sin cambios | Es lo que se cita. Un enlace roto dice que el CIEP no cuida lo que produce |
| **Micrositio con datos viejos, con documento bandera vigente y accesible** | Se queda en línea con un aviso visible en su página de inicio: «Datos de [año]. Este micrositio no se actualiza actualmente.» | Cuesta poco y no rompe los enlaces que ya circulan. Avisar es transparencia, no debilidad |
| **Micrositio sin documento bandera, o producto técnico descontinuado** | Se da de baja. El código y el contenido se guardan en el repositorio institucional o en Dropbox, según corresponda | No hay nada citable que proteger; mantenerlo solo suma trabajo |

**Descontinuar cualquier producto lo propone el investigador principal y lo valida la dirección del CIEP.**

## 4. Quién decide

1. El **investigador principal** escribe la propuesta: qué producto, por qué, qué destino propone (baja, archivo o mantener con aviso) y si tiene documento bandera vigente. Antes revisa lo técnico: que ese documento exista y qué enlaces externos apuntan al producto.
2. La **dirección del CIEP** revisa y valida antes de cualquier acción. Le toca lo institucional: si es prudente y si hay compromisos externos.

**Por qué no es una decisión técnica.** Nuestros productos están citados en prensa, en notas de política y en presentaciones y documentos de otros. Bajar uno sin revisar puede contradecir algo que el CIEP ya dijo en público.

## 5. Productos pendientes de clasificar

**Ningún destino está decidido aquí.** Para cada producto faltan dos cosas:

1. Confirmar si tiene un documento bandera vigente y accesible en `ciep.mx`. Es probable que la mayoría sí, pero nadie lo ha verificado uno por uno.
2. La validación de la dirección, para descontinuar cualquiera.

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

**ITED y Comunidad CIEP** se mencionaron como descontinuados al escribir este marco. Aunque ya no estén activos, su baja formal también requiere la validación de la dirección.

## 6. Qué sigue

1. Verificar qué micrositios de la sección 5 tienen documento bandera vigente en `ciep.mx`.
2. Presentar este marco a la dirección del CIEP para que lo valide.
3. Aplicarlo producto por producto, con la autorización correspondiente.

---

## Historial de este documento

<details>
<summary>Parte I: versión 1.2.1</summary>

| Fecha | Versión | Cambios |
|---|---|---|
| 2026-05-12 | 1.0 | Versión inicial. Articula el principio fundacional (cero secretos en código, documentación o canales informales), define categorías de secretos, criterios para el gestor institucional, matriz de acceso por rol, cinco procedimientos operativos (incorporación, acceso temporal, salida, compromiso, rotación), y la bitácora de incidentes arrancando con la exposición histórica del token BIE (2018-2026). Diseñada para ser portable a contextos institucionales hermanos; el apéndice A aplica la política al caso específico del Simulador Fiscal CIEP. |
| 2026-05-14 | 1.1 | Incorpora la categoría de rol **desarrollador externo de infraestructura** (§4) y su procedimiento (§5.6). |
| 2026-11-18 | 1.1 + §3.4 | Agrega **§3.4 (Excepción única: tokens de cortesía)**: cuatro condiciones acumulativas, registro cerrado con su primera fila (token de la API de Indicadores del INEGI, `info@ciep.mx`; el valor vive solo en `AccesoBIE.ado`), hechos del token del INEGI (uno por correo, sin revocación, activación por servicio), prueba de vida con `CL_UNIT` y procedimiento de reposición. Punteros en §1, §2, §5.5 y A.1; cierre del incidente del token del BIE en §6 (sin revocación posible; riesgo residual aceptado). No consume la v1.2, reservada en A.5. |
| 2026-11-19 | 1.1 + §3.4 | Registro de §3.4: el token de cortesía de `AccesoBIE` vive también en `paises/MX/ciep/AccesoBIE.ado` del repo privado `heei` (copia sin modificar de `v8.19.1`, propuesta `v1.1.0` de HEEI). Solo cambia la celda «Dónde vive» del registro. |
| 2026-12-25 | 1.2 | El documento conserva solo las reglas. Lo específico de la operación pasa a un registro interno. Las reglas no cambian. |
| 2026-12-28 | 1.2.1 | Reescrito para personas, por decisión de Ricardo Cantú. Las reglas y la numeración no cambian. |

</details>

<details>
<summary>Parte II: versión 1.0.1</summary>

| Versión | Fecha | Cambio |
|---|---|---|
| v1.0 | 2026-05-15 | Creación del documento. Marco de cuatro reglas; distinción documento bandera vs. micrositio; autoridad de decisión; once productos listados como pendientes de clasificar. |
| v1.0.1 | 2026-12-28 | Reescrito para personas, por decisión de Ricardo Cantú. Las reglas no cambian. |

</details>

Las dos partes eran archivos separados hasta el 2026-07-04. La historia de cada una se sigue con `git log --follow` sobre este archivo.
