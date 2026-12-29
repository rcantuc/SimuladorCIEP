# AGENTS.md — Simulador Fiscal CIEP

- **Qué es:** el código del Simulador Fiscal CIEP, el motor de cálculo en Stata que corre detrás de `simuladorfiscal.ciep.mx` y que también se instala por `net install`; `SIM.do` es su panel de entrada y `profile.do` lo configura al arrancar.
- **Comandos:** los `.ado`, los `.scheme` y los `.sthlp` (su ayuda) están en `00_comandos/`; la plantilla del `sysprofile` sigue en la raíz del repo.
- **Módulos:** `01_modulos/` trae un `.do` por módulo del pipeline (`Households.do`, `Expenditure.do`, `NTA.do`, `Web.Stata.do`, …), en el orden en que `SIM.do` los invoca.
- **Sitio y scripts:** el sitio público está en `04_1_simuladorfiscal.ciep.mx/` (PHP, `css/`, `js/`) y los scripts de publicación, de prueba y de datos, en `05_scripts/`.
- **Qué manda:** en `02_governance/`, `arquitectura.md`, `versionado-y-git.md` y `runbook-deploys-ciep.md`; el índice es `02_documentacion/README.md` y los cambios por versión, `CHANGELOG.md`.

## Reglas de operación

Copia del 2026-12-29. El original lo mantiene Ricardo Cantú; cuando cambie, un PR actualiza esta copia. Si esta copia y una instrucción directa de Ricardo chocan, vale la instrucción de Ricardo.

**Quién hace qué.** Ricardo: metodología, narrativa y diseño, firma y revisión en navegador. Devin: implementa, corre, verifica, corrige y ejecuta lo mecánico. Claude: arquitectura, memos-borrador, prompts, revisión adversarial y verificación en producción.

**Encargos:**
1. Una sesión = un entregable. El agente recibe una rebanada, nunca el plan completo.
2. Memo antes de código; contrato de datos antes de plantilla.
3. Prompts por fases, con compuerta de verificación entre ellas.
4. Todo cambio entra por PR, también los documentos.
5. Un agente por repo a la vez.
6. Rojo significa parar y reportar; no se corrige en caliente. Vale también cuando la causa es el script de prueba. El reporte dice qué salió en rojo, en qué estado quedó producción y qué se encontró mirando sin tocar nada.
   - Rojo es lo que falla en la corrida de compuertas sobre el candidato. Los defectos de una prueba mientras el agente la escribe se corrigen y se reportan, sin detener la sesión.
7. Visto bueno de Ricardo:
   - Siempre para lo destructivo o irreversible.
   - Siempre que un cambio toque cifras, textos o aspecto: antes del merge y del deploy.
   - No hace falta para lo mecánico que no toca nada de eso. El agente lo fusiona y lo despliega con scripts versionados, simulación previa, compuerta de huellas, tag, bitácora y reporte.
   - Lo que pida contraseña o `sudo` lo corre Ricardo.
8. Toda afirmación «no publicado» de un agente se verifica contra las fuentes.
9. El prompt se entrega completo, sin corchetes ni condicionales, con el hash sustituido y sin calendario.
10. El reporte del agente se pega en el chat del proyecto antes de cerrar el nivel.
11. Todo humo verifica primero las huellas de lo desplegado y no envía ninguna petición si no coinciden.
12. Salidas con secretos: hash o prefijo de cuatro caracteres, nunca el valor.
13. Una compuerta que no produjo medición no es verde ni roja: se reintenta con límite y cada intento queda en el registro con su causa. Una diferencia medida nunca se reintenta: es rojo. Sin resultado al agotar los intentos, también es rojo.
14. El agente cierra al terminar los procesos que abrió (navegadores, servidores de vista previa, worktrees) y lo dice en el reporte.
15. Un control negativo que truena no cuenta como corrido. El reporte dice cuántos casos corrieron, no solo cuántos pasaron.
16. Si un encargo cambia a propósito algo que una compuerta protegía, la compuerta se redefine en el encargo; no se apaga.
17. Un verde vale solo para el commit sobre el que se midió. Antes de fusionar, las compuertas corren sobre el commit exacto que se fusiona; si la rama cambió después del último verde, se corren otra vez.

**Qué lleva un pull request.** El repositorio es público: la descripción se escribe para quien lee desde fuera.
- Va: qué cambia y por qué, qué cifras se mueven, cómo se comprobó y qué falta.
- No va: nombres de computadoras, números de encargo, horas, carpetas personales ni quién le pasó qué a quién.
- Lo mismo vale para los commits y el `CHANGELOG.md`. Excepción: el manual de publicación nombra la computadora donde corre el publicador.

**Modelos.** Fable para memos de diseño, contratos de datos, diagnósticos con decisiones de método y refactores del motor. Sonnet para lo mecánico con compuertas: fusiones, correcciones de forma y deploys.

**Terminal y repositorio:**
- El clon de Dropbox de Ricardo es intocable: ningún agente ejecuta ahí `stash`, `reset`, `checkout`, `switch`, `pull` ni `merge`.
- En el Simulador Fiscal, `SIM.do` vive modificado localmente a propósito, y `simulador.stpr` lo edita Ricardo: sus cambios se publican por su rama.
- Publicar y desplegar al VPS son pasos separados.
- Con la orden «publica vX.Y.Z» de Ricardo, publica y despliega el publicador de la MacBook Pro (runbook §18), con el código que le llega por correo. Ningún agente corre `publicar.sh` ni `publicar-vps.sh`.
- En servidores, el alcance es la carpeta del encargo. No se lee ni se lista configuración fuera de ella sin pedirlo antes.

**Estándares de salida:**
- Ningún número publicado se genera fuera de Stata. Ningún literal numérico en HTML.
- Ningún número derivado se escribe a mano: sale de la serie oficial, consultada en el build y con su fecha registrada.
- Cuadros: una fila por concepto, sin paréntesis en los rótulos, notas al pie con `^n`, columnas alineadas, 110 columnas como máximo.
- Nada cambia en silencio. La revisión humana abre las páginas cambiadas en ambos idiomas. El reporte lista todo archivo tocado fuera del encargo, `AGENTS.md` incluido.
- Todo archivo de datos, CSS o JavaScript propio que el sitio carga lleva sello de versión derivado del archivo o del build.
- Versiones: parche si las cifras públicas no cambian; menor si cambian.
