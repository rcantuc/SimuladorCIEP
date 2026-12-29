# Los datos: de dónde vienen y cómo cambiarlos

El Simulador comprueba que cada archivo de datos sea exactamente el que espera. Si no lo es, se detiene. Aquí está por qué, y qué hacer cuando pasa.

## Se detuvo y dice «SHA-256 no coincide»

El SHA-256 es la huella de un archivo: cambia si cambia un solo byte. El mensaje quiere decir que el archivo en tu computadora no es el de esta versión.

| ¿Tú cambiaste el archivo? | Qué hacer |
|---|---|
| **No** | Bórralo y vuelve a correr. El Simulador lo descarga otra vez |
| **Sí, a propósito** | **No lo borres:** perderías tus cambios. Sigue los pasos de abajo |

## Usa tus propios datos

Por ejemplo, para probar otra Ley de Ingresos.

1. **Trabaja en una copia del Simulador completo,** para poder comparar con el original.
2. **Guarda tu archivo con el mismo nombre y en la misma carpeta.** El Simulador busca el nombre exacto: `LIFs_2027.xlsx` no sirve en lugar de `LIFs.xlsx`.
3. **Conserva las hojas y las columnas** como están.
4. **Declara la huella nueva.** Al detenerse, el mensaje te da dos valores: `sha256` y `size_bytes`. Cópialos en `05_scripts/manifest.json`, en la entrada de ese archivo.
5. **Vuelve a correr.** Si no aparece el aviso, ya usa tus datos.

**Para probar varias veces seguidas,** quita las diagonales de esta línea al inicio de `SIM.do`. El Simulador avisará de la diferencia sin detenerse:

```stata
//global rawwip "rawwip"
```

**La huella no dice que los datos estén bien.** Solo dice cuáles son. Revisa totales, años y unidades antes de confiar en el resultado.

**Si publicas un resultado con tus datos,** aclara que los cambiaste. Ya no son las cifras del CIEP.

## Qué archivos usa

Se descargan solos la primera vez, de la [página de versiones](https://github.com/rcantuc/SimuladorCIEP/releases). Son cerca de 1.6 GB.

| Archivo | Qué trae | Fuente |
|---|---|---|
| `raw/ENIGH/` | Encuesta de ingresos y gastos de los hogares, de 2014 a 2024 | INEGI |
| `raw/PEFs/` | Cuenta Pública desde 2013, presupuesto aprobado y proyecto | Secretaría de Hacienda |
| `raw/LIFs/LIFs.xlsx` | Leyes de Ingresos | Secretaría de Hacienda |
| `raw/CONAPO/` | Población por edad, sexo y entidad | CONAPO |
| `raw/SCN/` | Cuentas nacionales por sector | INEGI |
| `raw/ITAN/` | ISR por rango de ingreso, de los Informes Trimestrales | Secretaría de Hacienda |

La lista completa, con la huella de cada uno, está en [`manifest.json`](../../05_scripts/manifest.json).

**Las cuentas nacionales y los Informes Trimestrales no se editan a mano.** Un programa los descarga y los guarda con su fecha de consulta. Las celdas que usa el Simulador están en [este inventario](../_para-el-generador/scn-celdas.md).

## Por qué están fijos

El INEGI y Hacienda revisan sus cifras. Si el Simulador tomara siempre la más reciente, el mismo cálculo daría otro número sin que nada lo explicara. Por eso cada versión trae sus datos, y una revisión entra solo en una versión nueva, con una nota de qué cambió.

La excepción son algunas series que se consultan en vivo. Lo explica el [manual, sección 7](../../03_help/manual-investigador-ciep.md#7-repite-un-cálculo-de-una-versión-anterior).

## Si crees que un dato está mal

Escribe a <ricardocantu@ciep.mx> con el archivo, la celda, el valor que esperabas y tu fuente.
