# Tokens: qué necesitas para bajar datos del INEGI

**No necesitas configurar nada.** El Simulador trae un token para consultar la API de Indicadores del INEGI y funciona recién instalado.

Un token es una clave que el INEGI usa para saber quién consulta. Es gratuito y solo sirve para leer datos públicos.

## Cuándo te conviene el tuyo

Si vas a hacer muchas descargas, replicar series completas o publicar tu propia versión del Simulador. El que viene incluido lo comparten todos los que usan el programa, y su cuota se puede agotar.

1. Pídelo en la [API de Indicadores del INEGI](https://www.inegi.org.mx/servicios/api-indicadores/). Es gratuito y te dan uno por correo electrónico.
2. Copia [`set_token.template.do`](../set_token.template.do) en la misma carpeta, con el nombre `set_token.do`.
3. Abre la copia y cambia `tu-token-aqui` por tu token.

Git ignora `set_token.do`, así que tu token no se sube al repositorio.

## Cuál se usa

`AccesoBIE` toma el primero que encuentre:

1. el que escribas en la opción `token()`;
2. el tuyo, si creaste `set_token.do`;
3. el que viene incluido.

Si la API no responde, baja la serie de la consulta pública del Banco de Información Económica, que no pide token, y te avisa en pantalla.

## Cómo saber si tu token funciona

En la terminal, cambia `<TOKEN>` por el tuyo:

```bash
curl -s -o /dev/null -w '%{http_code}\n' \
  "https://www.inegi.org.mx/app/api/indicadores/desarrolladores/jsonxml/CL_UNIT/null/es/BISE/2.0/<TOKEN>?type=json"
```

- `200`: funciona.
- `401`: no está dado de alta en la API de Indicadores. Suele pasar con un token pedido para otro servicio del INEGI, como el DENUE: hay que registrarlo también en Indicadores.

Prueba con un catálogo, como `CL_UNIT`, y no con una serie: el INEGI entrega las series con cualquier texto en el lugar del token. Lo comprobamos el 18 de noviembre de 2026.

## Por qué hay un token a la vista en el código

Está en `AccesoBIE.ado` a propósito; no es un descuido. Solo identifica al Simulador ante una API gratuita de datos públicos, y no abre nada más. **Es el único valor de este tipo que debe haber en el repositorio.**

## Si vas a contribuir

**No subas contraseñas, llaves ni tokens personales.** El repositorio es público, y borrar algo después no lo quita de la historia de Git. `.gitignore` bloquea los casos más comunes; para revisarlo:

```bash
bash 05_scripts/pruebas/verificar-gitignore.sh
```

**Si subiste uno por error,** cámbialo primero en el servicio que te lo dio; después, quítalo del código.

**Si encuentras uno ajeno o una falla de seguridad,** escribe a `ricardocantu@ciep.mx`. No abras un issue: también es público.
