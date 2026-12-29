# Cómo construir un simulador en el que se pueda confiar

Doce reglas para quien va a hacer su propio simulador de política pública en Stata. Salieron de los errores que cometimos al construir el Simulador Fiscal CIEP.

**Qué necesitas:** Stata básico. No hace falta conocer el Simulador ni saber Git.

**Qué es un simulador aquí:** un programa que toma datos oficiales, aplica un método explícito y produce cifras que otros van a citar. Esto último es lo que obliga a cuidarlo. Un programa que corre una vez para hacer una gráfica no necesita nada de esto.

**Cómo leerla:** cada regla dice por qué existe, dónde puedes verla funcionando en este repositorio y qué hacer en el tuyo. Si solo tienes diez minutos, ve a [tu primera semana](#tu-primera-semana).

| | Regla |
|---|---|
| **Construir** | [1. Haz comandos, no un programa gigante](#1-haz-comandos-no-un-programa-gigante) |
| | [2. Cada cifra nace en un solo lugar](#2-cada-cifra-nace-en-un-solo-lugar) |
| | [3. Separa lo que se puede borrar](#3-separa-lo-que-se-puede-borrar) |
| **Cuidar los datos** | [4. Verifica que los datos sean los que crees](#4-verifica-que-los-datos-sean-los-que-crees) |
| | [5. Detente donde nace el error](#5-detente-donde-nace-el-error) |
| **Dejar rastro** | [6. Una versión publicada no se edita](#6-una-versión-publicada-no-se-edita) |
| | [7. Guarda un cambio a la vez y di por qué](#7-guarda-un-cambio-a-la-vez-y-di-por-qué) |
| **Comprobar** | [8. Demuestra que nada cambió](#8-demuestra-que-nada-cambió) |
| | [9. Que publicar lo decida una prueba](#9-que-publicar-lo-decida-una-prueba) |
| **Publicar** | [10. Las contraseñas no van en el código](#10-las-contraseñas-no-van-en-el-código) |
| | [11. Coincidir no es verificar](#11-coincidir-no-es-verificar) |
| | [12. La documentación también envejece](#12-la-documentación-también-envejece) |

## 1. Haz comandos, no un programa gigante

Cada pieza de cálculo es un comando de Stata (`.ado`) con opciones, ayuda y una sola tarea. El programa principal solo los llama en orden; no calcula.

**Por qué.** Un `.do` de 3,000 líneas funciona mientras lo opera quien lo escribió. Cuando otra persona necesita solo la parte de deuda, o correrlo con otro año, no tiene por dónde entrar.

**Míralo aquí.** En `00_comandos/` hay un comando por fuente: `Poblacion`, `PIBDeflactor`, `SCN`, `LIF`, `PEF`, `SHRFSP`. Cada uno corre solo: `SCN, anio(2026)`. `SIM.do` los llama en secuencia.

**En el tuyo.** Antes de calcular nada, haz la lista de comandos: uno por fuente y uno por bloque del método. Escribe la ayuda (`.sthlp`) el mismo día que el comando; si la dejas para después, no llega.

## 2. Cada cifra nace en un solo lugar

Todo número que sale del simulador se produce una vez, en el motor, con su tipo y su unidad. Las tablas, las gráficas y la página web solo lo muestran. Nadie lo recalcula, lo redondea a mano ni lo copia de una pantalla.

**Por qué.** Si alguien «ajusta» un número en una hoja de cálculo, las dos versiones se separan en silencio. Cuando se nota la diferencia, nadie recuerda de dónde salió. En un solo documento nuestro encontramos 89 grupos de cifras escritas a mano.

**Míralo aquí.** `escalar.ado` guarda cada cifra con su tipo: `pctpib`, `mxn`, `personas`. `scalarlatex` la lleva al libro y `scalarjson`, a la página web.

**En el tuyo.** Define los tipos cuando tengas diez cifras, no quinientas. Y pon la regla por escrito: si un número no viene del registro, no entra al documento.

## 3. Separa lo que se puede borrar

Que se vea a simple vista qué es permanente, como el código, y qué se puede volver a generar, como los datos descargados y los resultados. Borrar lo segundo siempre debe ser seguro.

**Por qué.** Si no está claro qué se puede borrar, nadie borra nada. La carpeta crece a gigabytes y un día alguien sube al repositorio, sin querer, datos pesados o contraseñas.

**Míralo aquí.** Las carpetas con número son permanentes: `01_modulos/`, `02_governance/`. Las demás se regeneran y Git las ignora: `raw/`, `master/`, `users/`. En el CIEP comprobamos, en una carpeta vacía, que los datos de una versión se pueden descargar completos.

**En el tuyo.** Crea `raw/`, `master/` y `users/`, y ponlas en `.gitignore` antes de descargar el primer archivo. De vez en cuando borra `master/` y vuelve a correr. Si algo no se reconstruye, dependía de tu computadora.

## 4. Verifica que los datos sean los que crees

Cada archivo de datos está en una lista con su nombre, su ruta, su tamaño y su huella: un código (SHA-256) que cambia si cambia un solo byte. Un comando lo descarga si falta, compara la huella y se detiene si no coincide.

**Por qué.** Los datos cambian por fuera del código: alguien actualiza un Excel, el INEGI republica una serie, un archivo se corrompe al sincronizar. Sin este candado, los resultados cambian y nada lo explica.

**Míralo aquí.** La lista es `05_scripts/manifest.json`; el candado, `ensure_asset.ado`. Los datos se publican junto a cada versión en GitHub, así que una computadora nueva baja los correctos. Si el candado te detuvo, [aquí está qué hacer](datos.md).

**En el tuyo.** Empieza la lista con tu primer archivo y haz que el candado sea la única entrada de datos. Cuando te detenga, no lo apagues «solo por hoy»: está haciendo su trabajo.

## 5. Detente donde nace el error

Si algo externo cambia, el programa se detiene en ese punto y dice qué pasó y qué sigue. No deja que el error aparezca más tarde, en otro comando y con otro nombre.

**Por qué.** En octubre de 2026 el INEGI empezó a escribir `2025 p1` donde antes escribía `2025/p1`. Nuestro programa leyó el año como texto y falló once pasos después, con un mensaje correcto e inútil: no decía qué archivo, ni por qué, ni qué hacer.

**Míralo aquí.** `AccesoBIE.ado` ahora comprueba al terminar que el año sea un número. Si no lo es, se detiene y enlista los periodos que no pudo leer.

**En el tuyo.** Después de descargar, importar o unir bases, comprueba lo que esperas: `confirm numeric variable`, `assert _N > 0`, `assert _merge == 3`. Escribe el mensaje para alguien que no puede llamarte.

## 6. Una versión publicada no se edita

Una versión es la suma de tres cosas: el código, los datos y la nota de qué cambió. Se marca con un número y ya no se toca. Si tiene un error, se publica otra.

**Por qué.** Cuando un libro cita la versión 8.2, promete que cualquiera puede volver a ella y obtener los mismos números. Editarla rompe la promesa; publicar la 8.2.1 con una nota la cumple.

El número dice qué tan grande es el cambio. Una forma común de usarlo:

| Cambia | Ejemplo | Cuándo |
|---|---|---|
| El primero | 8.4.2 a 9.0.0 | Cambió el método y los resultados ya no se comparan |
| El segundo | 8.4.2 a 8.5.0 | Entraron datos o módulos nuevos |
| El tercero | 8.4.2 a 8.4.3 | Se corrigió algo puntual |

**Míralo aquí.** Cada versión tiene su etiqueta en Git, sus datos en GitHub y su entrada en [`CHANGELOG.md`](../../CHANGELOG.md). Para volver a una: `git checkout v8.2.0`; el candado baja los datos de esa versión.

**En el tuyo.** Crea el `CHANGELOG.md` antes de la primera versión, que puede ser la `v0.1.0`. Lo importante es que exista la etiqueta.

## 7. Guarda un cambio a la vez y di por qué

Cada cambio que guardas en Git (un *commit*) contiene una sola idea y explica el motivo. Si descartaste una opción que parecía obvia, también lo dice.

**Por qué.** El historial es la única memoria que no depende de que alguien se acuerde. Si un cambio mezcla «corrige la fórmula de deuda» con «reacomoda 400 líneas», nadie puede revisar la fórmula. Y anotar lo que descartaste evita que otra persona recorra el mismo callejón.

**Míralo aquí.** [`decisiones.md`](../1_como-calcula/decisiones.md) tiene una columna para lo que se descartó y por qué.

**En el tuyo.** Si no puedes describir el cambio en una línea sin usar «y», son dos cambios.

## 8. Demuestra que nada cambió

Cuando reescribes algo que no debería mover los resultados, compara las salidas de antes y después, byte por byte. No basta con explicar por qué no deberían moverse.

**Por qué.** En julio de 2026 cambiamos cómo se guardaban nueve cifras. El razonamiento decía que no afectaba nada. La comparación encontró una línea, fuera de esas nueve, que habría detenido cada simulación en el sitio web.

**Así lo hacemos en el CIEP.** Guardamos los resultados de una corrida de referencia. Una prueba los compara con los nuevos y falla si una cifra cambió. En el [registro de cambios](../../CHANGELOG.md), cada versión dice si sus cifras se pueden comparar con las anteriores.

**En el tuyo.** Desde la primera versión que alguien cite, guarda sus salidas como referencia. Compara con `cf` o `datasignature` antes de publicar la siguiente. Si esperas diferencias, la comparación te da la lista que debes explicar.

## 9. Que publicar lo decida una prueba

Publicar es un guion, no una lista en tu cabeza. El guion revisa condiciones y se niega a seguir si una falla. Ninguna se salta «solo por esta vez»; si una estorba, se discute y se cambia.

**Por qué.** Una versión con un error sale, alguien la cita y el error se descubre semanas después. Tampoco basta con que la página abra: una vez el sitio respondía bien y el cálculo fallaba por dentro.

**Así lo hacemos en el CIEP.** Antes de publicar, un guion revisa, entre otras cosas, que la versión tenga su nota de cambios, que los datos coincidan con la lista y que la cita esté al día.

**En el tuyo.** Empieza con dos condiciones: que exista la nota de cambios y que pase la comparación de la regla 8. Cada error que se te escape se vuelve una condición nueva.

## 10. Las contraseñas no van en el código

Contraseñas, tokens y llaves nunca se guardan en archivos que suben a Git, ni aparecen en mensajes o registros. El código los lee de un archivo local que Git ignora.

**Por qué.** Git no olvida. Lo que entró una vez sigue en el historial aunque lo borres después, y hay programas que revisan los repositorios públicos en busca de tokens.

**Míralo aquí.** `set_token.template.do` es una plantilla sin valores y sí se sube. Tu copia, `set_token.do`, no. El Simulador trae a propósito un token público del INEGI; [aquí se explica por qué](../2_como-usarlo/tokens.md).

**En el tuyo.** Crea la plantilla y pon el archivo real en `.gitignore` el día que tengas tu primer token. Si uno se cuela, cámbialo primero; limpiar el historial viene después.

## 11. Coincidir no es verificar

Haz tu propia estimación, con criterios escritos, y muéstrala junto a la cifra oficial. Si coinciden, dos caminos llegaron al mismo lugar. Si no, hay un criterio que vale la pena discutir. La diferencia se enseña, no se esconde.

**Por qué.** Copiar la cifra oficial no la verifica: la repite. Y en la diferencia está lo que enseña: una cifra fiscal se construye con criterios, y cualquiera puede preguntar cuáles son y qué cambiaría con otros.

**Míralo aquí.** El [ingreso de los hogares](../1_como-calcula/1_hogares.md) dice cuánto capta la encuesta y cuánto hubo que ajustar. La idea completa está en [Independencia metodológica](../../02_governance/paquete-economico/independencia-metodologica-series.md).

**En el tuyo.** Para cada cifra principal, reporta la tuya, la oficial y la diferencia. Si es grande, no la ajustes para que cuadre: explícala.

## 12. La documentación también envejece

Los documentos se corrigen en su lugar cuando la realidad cambia, y un índice dice cuál sirve para qué. Lo que explica cómo es el programa no se mezcla con la historia de cómo llegó a serlo.

**Por qué.** El código avisa cuando falla; un documento viejo, no. Una vez encontramos 24 documentos y un índice que listaba cinco. Uno decía que una función «aún no existe» tres meses después de estar en uso.

**Míralo aquí.** [El índice de esta carpeta](../README.md) se ordena por las preguntas de quien llega, no por nuestros archivos.

**En el tuyo.** Empieza con tres: un índice, cómo funciona y qué cambió. Cada seis meses abre el índice y pregúntate si cada línea sigue siendo cierta.

## Tu primera semana

**Día 1. La estructura.** Crea las carpetas, corre `git init` y guarda solo eso.

```
mi-simulador/
├── 01_modulos/        # análisis que usan los comandos
├── 02_documentos/     # índice, cómo funciona, CHANGELOG.md
├── 05_scripts/        # manifest.json, publicar.sh
├── comandos/          # .ado y su ayuda .sthlp
├── raw/               # descargas              (Git la ignora)
├── master/            # bases procesadas       (Git la ignora)
├── users/             # resultados             (Git la ignora)
├── profile.do         # arranque
├── credenciales.template.do
└── .gitignore         # raw/ master/ users/ credenciales.do *.key *.pem *.log
```

**Día 2. Un comando.** Descarga una fuente, la limpia y la guarda en `master/`. Que acepte el año, que compruebe el resultado al final y que tenga su ayuda.

**Día 3. Una cifra.** Escribe tu comando `escalar` con tres tipos. Registra ahí el primer resultado y que de ahí salga la primera tabla.

**Día 4. El candado.** Haz `manifest.json` con el archivo del día 2 y el comando que compara su huella. Borra `raw/` y comprueba que se reconstruye.

**Día 5. La primera versión.** Escribe la nota de cambios, corre `git tag -a v0.1.0` y guarda las salidas como referencia.

De ahí en adelante, cada error te dirá qué comprobación te faltaba. Así nació esta guía.

## Para profundizar

| Tema | Documento |
|---|---|
| Cómo están conectadas las piezas del Simulador | [Arquitectura](como-esta-hecho.md) |
| Qué versiones se pueden comparar y cómo se numeran | [Versiones](../2_como-usarlo/versiones.md) |
| Qué hacer cuando el candado de datos se detiene | [Los datos](datos.md) |
| El comando `escalar` y sus auxiliares | [Programas auxiliares](../../03_help/PROGRAMAS_AUXILIARES.md) |
| Qué significa un término | [Vocabulario](../README.md#vocabulario) |
