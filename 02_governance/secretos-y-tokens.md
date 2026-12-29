# Secretos y tokens en este repositorio

Qué nunca entra al código, por qué hay un token a la vista y qué hacer si se cuela algo que no debía.

## 1. La regla

> **Cero secretos en código. Cero secretos en documentación.**

Un secreto es toda credencial que da acceso a algo que no es público: contraseñas, tokens personales, llaves SSH, certificados. Este repositorio es público: lo que entra, lo ve cualquiera, y borrarlo después no lo quita de la historia de Git.

**Si dudas, trátalo como secreto** y pregunta al investigador principal.

| Qué | Dónde va |
|---|---|
| Tu token personal del INEGI | `set_token.do`, que Git ignora. Se copia de [`set_token.template.do`](../set_token.template.do) |
| Credenciales de los servidores | `credenciales-vps.sh` y `credenciales-endpoint.sh`, que Git ignora. El repositorio solo trae sus plantillas |
| Llaves, certificados y `wp-config.php` | En el servidor que los usa. `.gitignore` los bloquea y [`verificar-gitignore.sh`](../05_scripts/pruebas/verificar-gitignore.sh) lo comprueba |

Que Git ignore un archivo no significa que pueda estar en una carpeta compartida, como Dropbox.

## 2. La única excepción: tokens de cortesía

> Un **token de cortesía** es el único valor con forma de credencial que el CIEP publica a propósito. La lista está cerrada: es el registro de abajo. Lo que no esté ahí es un secreto y se rige por la sección 1.

**Para qué existe.** Las herramientas públicas del CIEP deben funcionar recién instaladas. Algunas fuentes de datos públicos piden un token solo para identificar a quien consulta; no protegen nada. Para esas fuentes, y solo para esas, el CIEP registra un token propio y lo distribuye con el código.

**Debe cumplir las cuatro condiciones.** Si falta una, es un secreto.

1. **API pública, gratuita y de solo lectura.** No da acceso a ningún sistema, cuenta, panel, dato no público ni operación de escritura, del CIEP o de terceros. Lo peor que puede pasar es que alguien agote su cuota.
2. **Designado «de cortesía» por escrito,** por el investigador principal y antes de entrar al repositorio. Un token expuesto por accidente no se vuelve de cortesía: es un incidente, sección 3.
3. **Registrado con un correo institucional** y emitido para este fin. Nunca se reutiliza un token personal ni uno que haya servido para otra cosa.
4. **Anotado en este registro,** con dueño, lugar y fecha. Un token que aparezca en el repositorio y no esté aquí es un incidente, sección 3.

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

### Si el INEGI bloquea o agota el token

El Simulador no se cae: usa el respaldo .aspx. La señal es ese aviso en pantalla, o un 401 en la prueba de vida. Reponerlo es un solo commit, que toca un archivo de código y el `CHANGELOG.md`:

1. Registra otro correo institucional en la API de Indicadores, y en cada servicio del INEGI que se use.
2. Corre la prueba de vida, con su control negativo.
3. Cambia el valor de la constante en `AccesoBIE.ado`, el único archivo que lo contiene. Anota en `CHANGELOG.md` la fecha, el correo de registro y el resultado de la prueba. El registro de arriba solo se toca si cambia el dueño.
4. Publica como cualquier cambio: pull request, endpoint y Carpeta del Simulador.

No es un incidente ni hay que reescribir la historia de Git: ese token era público a propósito.

### Prueba de vida

Es obligatoria en toda reposición. En la misma corrida, prueba también un token inventado: es el control negativo y debe fallar.

```bash
curl -s -o /dev/null -w '%{http_code}\n' \
  "https://www.inegi.org.mx/app/api/indicadores/desarrolladores/jsonxml/CL_UNIT/null/es/BISE/2.0/<TOKEN>?type=json"
```

- `200`: activo.
- `401`: no está dado de alta en la API de Indicadores.
- **No valides con `INDICATOR`:** devuelve 200 y datos con cualquier texto.
- **No valides con la API del DENUE:** es otro servicio, con alta aparte, y responde HTTP 200 aunque rechace la clave.

### Lo que hay que saber del token del INEGI

Comprobado el 2026-11-18.

- **Es uno por correo y permanente.** No se puede revocar ni rotar. «Rotar» significa registrar otro correo.
- **Se activa por servicio.** El DENUE y la API de Indicadores se registran por separado y entregan la misma clave. Un token registrado solo en el DENUE no sirve en Indicadores; así estuvo este unos minutos el día de su designación.
- **Los datos no validan el token; los catálogos, sí.** `INDICATOR` entrega la serie con cualquier texto. `CL_*` responde 401 a un token no dado de alta.
- **Las fuentes válidas son `BIE-BISE` y `BISE`.** `BIE` a secas responde 400 con cualquier token.
- **Dónde se registra:** `https://www.inegi.org.mx/app/desarrolladores/generatoken/Usuarios/token_Verify.aspx`, el formulario que muestra `https://www.inegi.org.mx/servicios/api-indicadores/`. La dirección `…/app/api/denue/v1/tokenVerify.aspx`, que el código y la ayuda citaron hasta esa fecha, responde 404 y era de otro servicio.

## 3. Si se expone un secreto

1. **Asume lo peor** y avisa de inmediato al investigador principal, en privado. No abras un issue ni lo comentes en un pull request: son públicos.
2. **Se cambia en el servicio que lo emitió:** uno nuevo, y el viejo se revoca.
3. **Se quita del código.** Si quedó en la historia pública de Git, el investigador principal decide si se reescribe.

La política completa del CIEP sobre contraseñas y accesos es de uso interno.

---

Hasta el 2026-12-28, la sección 2 era la «Parte I, §3.4» de `politicas-institucionales.md`. Las entradas anteriores de [`CHANGELOG.md`](CHANGELOG.md) la citan con ese nombre.
