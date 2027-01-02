# Runbook de publicación — Simulador Fiscal CIEP

Guía operativa para publicar un release a las tres caras (Git → endpoint Stata →
VPS web). Complementa la governance (`02_governance/`); aquí van los comandos.

---

## 0. ¿Qué tipo de release es?

| Pregunta | Patch (v8.1.x) | Minor (v8.x.0) |
|---|---|---|
| ¿Qué cambió? | Fixes acotados de código; datos sin cambio estructural | Rediseño, reclasificación, cambios grandes de datos o esquema |
| Deployment VPS | **El mismo directorio** (rsync incremental sobre `v8.1`) | **Directorio NUEVO** (`v8.2`) — deja el anterior como rollback |
| Rollback disponible | El backup de Fase 0 (solo config Apache) | **El deployment anterior completo** — un comando de symlink |
| Ejemplo | v8.0.12 → v8.0.13 | v8.0.13 → v8.1.0 |

Regla de bolsillo: **si los números publicados cambian de forma visible o el
esquema de datos cambió, merece deployment nuevo.** El costo es una
transferencia completa (GB, tarda); el beneficio es rollback instantáneo real.

Recordatorio commit ≠ versión: solo hay release si cambió **lo distribuido**
(.ado publicados o motor/datos del sitio). Governance/docs/profile.do se
commitean sin bump.

---

## 1. Pre-flight (siempre, antes de todo)

Todo se corre desde la raíz del **worktree de publicación** (fuera de Dropbox;
qué es y cómo se pone en el commit correcto: §10):

```bash
cd "$HOME/CIEP_Simuladores/SimuladorCIEP-release-vX.Y.Z"   # el worktree de publicación, NO el clon de Dropbox
git status          # ¿árbol limpio? ¿HEAD es el commit de master que se publica?
git log --oneline -3
```

### Los tres artefactos que hay que conocer

**`CHANGELOG.md`** — la historia pública de qué cambió en cada
versión, en formato "Keep a Changelog": una sección `[vX.Y.Z]` por release con
sus cambios en prosa. El Gate 1 de `publicar.sh` **aborta si no existe la
sección de la versión que se está publicando** — el CHANGELOG se escribe ANTES
de publicar, no después. Las notas del GitHub Release se generan de aquí.

**`05_scripts/manifest.json`** — la fuente de verdad de qué se distribuye:
la versión del motor (`version`), el tag del Release (`release_tag`), la URL
base de los assets (`release_url_prefix`), la fecha de frescura de los datos
(`data_updated`), y la lista de **assets del sidecar de datos** (los .xlsx/.zip
de ENIGH, PEFs, LIFs...) con su **SHA-256** — el hash con que `ensure_asset`
verifica cada descarga. Reglas:
- `version`/`release_tag`/`release_url_prefix` deben decir la versión nueva
  (el Gate 3 lo verifica).
- `data_updated` SOLO se cambia si hubo reprocesamiento real de datos (nuevo
  Paquete Económico, corrección de bases) — no en cada release de código.
- Si un asset cambió (se editó un .xlsx), su SHA debe recalcularse
  (`shasum -a 256 archivo`) y actualizarse aquí, o la verificación
  post-Release fallará.

**`05_scripts/endpoint/manifiesto-endpoint.toml`** — qué archivos de CÓDIGO viajan al
endpoint Stata (.ado, .sthlp, .pkg). Solo se toca si se agrega/quita un
comando publicado. El Gate 4 verifica que todos existan.

### Checklist

- [ ] **Working tree limpio o solo con lo del release.** Si hay cambios míos
      mezclados: identificarlos (`git diff --stat`) y decidir si entran.
      El tag debe apuntar al árbol **que se probó** — si excluyo archivos que
      estaban presentes durante los tests, lo probado ≠ lo publicado.
- [ ] **CHANGELOG** tiene la sección `[vX.Y.Z]` escrita.
- [ ] **manifest.json** sincronizado (versión/tag/prefix; `data_updated` y
      SHAs solo si aplica — ver arriba).
- [ ] **SIM.do completo corrido en local** si los datos/master cambiaron —
      regenera `master/`, `users/ricardo/bootstraps/` y el manifiesto del
      default (`output.txt` + `sankey-*.json`). El gate de frescura
      (Fase 3b-ter del deploy) aborta si el default es más viejo que
      `master/PEF.dta`.
      **La corrida que alimenta el sitio tiene tres condiciones** (incidente
      del deploy v8.4, 2026-10-01: la página abrió con valores vacíos):
      (1) `global output "output"` activa; (2) llega hasta `TOUCH-DOWN`
      — si se interrumpe en PerfilDeVida, `output.txt` queda con 11 llaves y
      sin `GASTOS`/`INGRESOS`/`PIBY` (el gate de contenido de la Fase
      3b-ter lo detiene: 15 llaves obligatorias); (3) `set linesize 255`
      antes del `log using` (ya está en `SIM.do`) o en batch, para que
      Stata no parta las líneas con `> `. **La corrida que se publica** se hace
      desde estado cero (`global update`), en StataNow 19.5 y con `set processors 1`
      (§9); las fuentes INEGI/SHCP son las del día. Para una corrida rápida de
      desarrollo, descomenta `global nographs` y `global output` en `SIM.do` §0.4
      (o genera una copia con ellos, como hacen los scripts: §9.5) y corre en batch:
      ```bash
      printf 'capture set processors 1\nsysdir set SITE "%s/"\nadopath ++SITE\nadopath ++ "%s/00_comandos"\ncd "%s"\ndo SIM.do\n' "$PWD" "$PWD" "$PWD" > /tmp/wrap.do
      /Applications/StataNow/StataSE.app/Contents/MacOS/stata-se -b do /tmp/wrap.do   # ~11 min con cachés
      grep -c '^>' users/ricardo/output.txt      # debe ser 0
      ```
- [ ] Cruce de cifras hecho (si el release corrige datos): las series nuevas
      contra publicaciones CIEP / fuentes oficiales. **Sin este sí, no hay tag.**
- [ ] **El sitio está en git y coincide con el docroot** (desde v8.11a el
      `04_1_simuladorfiscal.ciep.mx/` completo se versiona — PHP, `css/`, `js/`,
      `images/`, `plugins/`, `favicon.ico`, `.htaccess`; fuera quedan `ssl/`,
      `logs/`, `*.log` y `simuladorfiscalv7.png`). Si editaste el sitio, va en
      el commit del release; el Gate 7 de `publicar-vps.sh` aborta si el docroot
      trae archivos sin versionar o si falta alguno versionado. **Nunca** se
      completa un docroot copiando de Dropbox a mano: esa práctica causó los
      fantasmas de v8.8–v8.10.

### Gráficas del sitio (`images/TE_*.png`, `images/GastoPC_*.png`)

Las 10 gráficas históricas que `index.php` abre en lightbox (4 tasas efectivas, 6
gastos per cápita) **no** las produce la corrida estándar de `SIM.do`: salen de
`01_modulos/visualizations/Graphs_TE.do` y `Graphs_PC.do`, cuyas líneas `do` están
**comentadas** en `SIM.do` (§4.6 justo antes de «4.7 Tasas Efectivas», y §5.1 antes
de «5.2 Gasto per cápita»; la de PC es muy tardada). Viven en git como **snapshot**
(`04_1_simuladorfiscal.ciep.mx/images/`), así que un checkout fresco despliega sin
abortar; la Fase 1b de `publicar-vps.sh` las sustituye por las de
`users/ricardo/graphs/` cuando existen y avisa cuántas salen del snapshot.

Receta para refrescarlas (cuando cambian los datos que grafican — nueva LIF/PEF,
nueva ENIGH — o al menos una vez por Paquete):

```bash
# 1. En SIM.do, descomenta las dos líneas (quita el * inicial):
#      do "${SIMROOT}/01_modulos/visualizations/Graphs_TE.do"
#      do "${SIMROOT}/01_modulos/visualizations/Graphs_PC.do"
# 2. Corre SIM.do completo SIN `global nographs` (las gráficas necesitan ventana
#    de gráficos; en batch funciona igual, solo no actives nographs).
#    → escribe users/<id>/graphs/TE_Trabajo|Capital|Consumo|Organismos.png
#      y GastoPC_Educacion|Salud|Pensiones|Energia|Otros|Transferencias.png
# 3. Vuelve a comentar las dos líneas antes de commitear SIM.do.
# 4. El deploy (Fase 1b) copia las 10 al docroot y te recuerda commitearlas:
git add 04_1_simuladorfiscal.ciep.mx/images && git commit -m "chore(sitio): gráficas TE_/GastoPC_ de la corrida <fecha>"
```

---

## 2. Commit + tag

```bash
# el commit del release (manifest, CHANGELOG, ...) entra a master por PR, como todo (branch
# protection: no hay push directo). Candado: jamás `git add -A` — siempre archivos explícitos.
git add 05_scripts/manifest.json CHANGELOG.md <lo demás del release>
git commit -m "release(vX.Y.Z): ..."
git push -u origin release/vX.Y.Z && gh pr create --base master   # CI (gates-sin-stata) se pone verde/rojo aquí
# tras el merge, en el worktree de publicación (§10.3):
git fetch origin && git checkout --detach origin/master
git tag -a vX.Y.Z -m "vX.Y.Z: resumen del release"
git push origin vX.Y.Z
```

Los tags son **inmutables** una vez publicado el Release: si algo se olvidó,
es commit nuevo y (si amerita) versión nueva — el tag no se mueve.

> **El tag NO es el release.** `05_scripts/manifest.json` apunta
> `release_url_prefix` a `releases/download/vX.Y.Z/`: desde que `master`
> lleva ese manifest, **toda** máquina sin `raw/` (instalación limpia, clon
> nuevo, caché borrada, el runner) descarga los assets de la Release
> `vX.Y.Z`. Si la Release no existe o está vacía, `ensure_asset` da 404 y
> `SIM.do` aborta. Por eso el paso §3 (`publicar.sh`) es **obligatorio e
> inmediato** tras el tag, y **nunca** se crea la Release a mano
> (`gh release create`, botón "Draft a new release"): eso deja una Release
> sin assets que parece terminada. Incidente 2026-10-05: v8.6.1, v8.7.0 y
> v8.7.1 se crearon desde los tags sin assets; el `SIM.do` nacional pidió
> los ZIP de la ENIGH a v8.7.1 y recibió 404 hasta espejar los 26 assets.

---

## 3. Endpoint Stata (Cloudways) — siempre ANTES que el VPS

El sitio enlaza al Release tag, que debe existir primero.

```bash
bash 05_scripts/publicar/publicar.sh vX.Y.Z
```

Hace: gates 1-11 → Release en GitHub + **los 27 assets del data sidecar**
(todos, en cada versión: el Release es inmutable y autocontenido, código +
datos) → verificación SHA-256 post-Release → rsync al endpoint con pin de
versión inyectado. **Es idempotente**: si falla a medias (p. ej. SSH),
re-correr salta lo ya hecho; si la Release ya existe la respeta y solo sube
los assets que falten.

**Gate 8 — Release remota completa** (`--check` y publicación): si la Release
`vX.Y.Z` ya existe en GitHub pero le falta algún asset del manifest (o difiere
el tamaño), aborta y dice cómo repararlo. Reparación de una Release creada a
mano o interrumpida:
```bash
bash 05_scripts/publicar/publicar.sh vX.Y.Z --solo-assets   # sube lo que falta y verifica SHA; sin tag, sin push, sin endpoint
```
Antes de dar por cerrado cualquier release: `bash 05_scripts/publicar/publicar.sh vX.Y.Z --check`
debe decir "los 11 gates pasaron" (el 8 consulta GitHub; el 9 exige el sidecar de datos).

**Modo fuente remota (desde v8.8.0).** `publicar.sh` ya no exige `raw/` local
completo: la máquina de producción puede no tenerlo (los Releases son la fuente de
verdad). Para cada asset del manifest, si no está en `raw/` local pero la Release
ya lo trae con el **digest sha256 que GitHub calcula al subir** igual al del
manifest, cuenta como verificado y no se re-sube; solo aborta lo que falta en los
dos lados. El Gate 8 y la verificación post-Release también comparan ese digest
(descargan únicamente los assets de Releases antiguas sin digest). Para volver a
tener los archivos en la máquina:
```bash
bash 05_scripts/publicar/publicar.sh vX.Y.Z --poblar-raw     # baja a raw/ los assets del manifest que falten, verifica SHA; sin tag, sin push
```
Prueba 2026-10-06: 26/26 assets de v8.7.2 coinciden por digest con el manifest;
un digest adulterado se detecta; `--poblar-raw` restauró `LIFs.xlsx` y
`Diccionario.csv` con el SHA del manifest.

**Secuencia completa de un release, de punta a punta** (la que falló en
v8.6.1–v8.7.1 por saltarse el paso 4):

| # | Paso | Comando / artefacto | Quién |
|---|---|---|---|
| 1 | CHANGELOG + manifest (`version`, `release_tag`, `release_url_prefix`) en el PR | §1 pre-flight | autor del cambio |
| 2 | Merge a `master` | GitHub | Ricardo |
| 3 | Tag anotado + push del tag | §2 | Ricardo |
| 4 | **Release + 27 assets + verificación SHA + endpoint** | `bash 05_scripts/publicar/publicar.sh vX.Y.Z` (en el clon de desarrollo, no en la Carpeta de investigadores; sin `raw/` completo, los assets ya publicados se verifican por digest) | Ricardo, **inmediatamente después del tag** |
| 5 | Prueba de la promesa pública | `bash 05_scripts/pruebas/prueba-maquina-virgen.sh --download` (N/N assets desde la Release) | Ricardo |
| 5b | Endpoint fresco y usable por un externo | el gate de frescura de `publicar-endpoint.sh` en verde (si falla: purga y `--verificar`, «Caché del endpoint») y `bash 05_scripts/pruebas/prueba-maquina-virgen.sh --net-install --endpoint https://ciep.mx/simuladorfiscal/` | Ricardo |
| 6 | VPS según tipo de release | §4 | Ricardo |
| 7 | «Calcular» de humo automático (Fase 6) + gate humano de lo que el humo no prueba | §6 | pipeline + Ricardo |
| 8 | Pull en la Carpeta de investigadores (Dropbox) | manual | Ricardo |

**¿Por qué no anclar los assets a una Release fija y dejar de subir 1.3 GB
por versión?** Se evaluó el 2026-10-05 y se descartó por ahora: (i) el
contrato de v8.0 es "código + datos + endpoint reproducibles en la misma
versión" (`git checkout vX.Y.Z` basta), y el modo *pinned* de `ensure_asset`
lee el manifest del tag instalado — una Release de datos aparte añade un
segundo eje de versiones (datos vs código) que hoy nadie gobierna y que
`publicar.sh` (gate de prefix, post-verify), `prueba-maquina-virgen.sh` y el
endpoint tendrían que aprender; (ii) el costo real es ~10 min de subida
idempotente por release y GitHub no cobra ni limita el almacenamiento de
assets (2 GB por archivo); (iii) el fallo no fue de diseño sino de proceso: el
paso existía y no se ejecutó. Si en el futuro los assets crecen (varias ENIGH
nuevas, >5 GB) se reabre con una propuesta formal: campo
`assets_release_tag` en el manifest, bumpeado solo cuando cambia
`data_updated`, con los tres scripts adaptados en el mismo PR.

Verificación:
```bash
curl -sI https://ciep.mx/simuladorfiscal/PEF.ado | head -1     # HTTP 200
bash 05_scripts/pruebas/prueba-maquina-virgen.sh --download              # N/N assets desde la Release, SHA ok
```
El segundo comando es la promesa pública del endpoint hecha prueba: SITE
falso en `/tmp`, `raw/` vacío, y las invocaciones reales de `ensure_asset`
de los módulos contra la Release recién publicada (~1.3 GB). Su capa
estática (`--cobertura`: todo asset del manifest lo pide algún módulo) ya
corre como Gate 6 dentro de `publicar.sh`; en v8.3.0 habría atrapado el
`PPEF.2027.xlsx` publicado que ningún módulo solicitaba.

**Durante un release en curso** (el manifest ya dice vX.Y.Z pero la Release
aún no existe — el huevo-y-gallina del 2026-10-16) o para poblar el `raw/` de
un worktree sin copiar nada de otro clon:
```bash
bash 05_scripts/pruebas/prueba-maquina-virgen.sh --download --from v8.9.0               # prueba: ¿los assets de la Release anterior siguen siendo los del manifest?
bash 05_scripts/pruebas/prueba-maquina-virgen.sh --download --from v8.9.0 --into "$PWD"  # además los deja en raw/<local_path> del worktree
```
Sin Stata (usa `gh`); cada asset se deposita en su `local_path` del manifest y
se verifica con el SHA del manifest **local**: un asset que cambió entre la
Release `--from` y el manifest de hoy se reporta y no se instala.

### Caché del endpoint (Varnish de Cloudways) y gate de frescura — desde v8.19.1

**Qué pasó.** En v8.19.0 el rsync dejó los archivos nuevos en el disco del servidor y `net install AccesoBIE`
siguió entregando la versión anterior: delante del endpoint está el Varnish de Cloudways con el perfil
WordPress de `ciep.mx`, que fija `beresp.ttl = 30d` (`/etc/varnish/backend_response/wordpress.vcl` →
`varnish_default_ttl.vcl`) y respondía `x-cache: HIT` con `age` de horas. El aviso de la Fase 5 («stata.toc
remoto NO contiene versión…») era solo un `WARN` y el deploy se dio por bueno.

**Las dos defensas.**

1. **`.htaccess` de la carpeta del endpoint**, versionado en `05_scripts/endpoint/endpoint.htaccess` (`[package] htaccess`
   de `manifiesto-endpoint.toml`; `publicar-endpoint.sh` lo sube y el Gate 4 de `publicar.sh` exige que exista):
   `Cache-Control: no-cache, no-store, must-revalidate, max-age=0` para `.ado`, `.toc`, `.pkg` y `.sthlp`.
   **Verificado el 2026-11-19 en el servidor real** (carpeta de prueba, borrada después): con el `.htaccess`, cada
   GET sale `x-cache: MISS` y un cambio en disco se ve en el GET siguiente; sin él, la misma prueba dio `HIT` y la
   versión vieja. Varnish respeta la cabecera: el objeto se vuelve no cacheable. **No arregla lo que ya está en
   caché**: un objeto guardado antes de que existiera la cabecera (o si alguien borra el `.htaccess`) se queda
   hasta 30 días.
2. **Gate de frescura** al final de `publicar-endpoint.sh` (y por lo tanto de `publicar.sh`): descarga por la
   URL pública, sin parámetros (como Stata), `stata.toc`, `AccesoBIE.ado` y `ensure_asset.ado`, y compara su
   sha256 con el disco del servidor (`sha256sum` por SSH) y el disco con lo publicado. URL ≠ disco = caché
   vieja; disco ≠ publicado = deploy incompleto. Si falla, el script sale con **exit 3**, registra
   `STALE-CACHE` en `02_governance/deploys/endpoint-stata.log` e imprime la purga.

**Si el gate falla por caché, la purga es obligatoria antes de cerrar el release** (una URL a la vez, desde el
propio servidor; el VCL de Cloudways acepta `URLPURGE` desde localhost):
```bash
source 05_scripts/publicar/credenciales-endpoint.sh
ssh "$SSH_ALIAS" "cd '$REMOTE_PATH' && for f in stata.toc *.ado *.pkg *.sthlp; do curl -s -o /dev/null -X URLPURGE -H 'Host: ciep.mx' -H 'X-Application: wordpress' \"http://127.0.0.1:8080/simuladorfiscal/\$f\"; done"
bash 05_scripts/publicar/publicar-endpoint.sh --verificar vX.Y.Z    # solo el gate, sin backup ni rsync: debe decir 3/3
```
Alternativa sin SSH: panel de Cloudways → aplicación de `ciep.mx` → **Purge Varnish** (purga TODO el sitio
`ciep.mx`, no solo el endpoint). Después, el mismo `--verificar`.

**La prueba del usuario externo.** Tras publicar, `bash 05_scripts/pruebas/prueba-maquina-virgen.sh --net-install --endpoint
https://ciep.mx/simuladorfiscal/`: un Stata limpio (sin `SIMROOT`, sin `profile.do`, sin token) instala
`AccesoBIE` por `net install` y baja una serie real con el token de cortesía. Sin `--endpoint` corre contra un
endpoint local armado con el árbol de la rama (antes de publicar). Contra el endpoint de v8.19.0 falla con
`FileNotFoundError: /raw/temp/AccesoBIE/…` (el defecto que corrige v8.19.1).

### Si falla la conexión SSH a Cloudways
Cloudways **whitelistea IPs** para SSH. Síntoma: `Operation timed out` al 22.
```bash
curl -sI https://ciep.mx/simuladorfiscal/ | head -1   # ¿servidor vivo? (415/200 = sí)
nc -zv 104.248.223.143 22                             # ¿puerto bloqueado?
curl -4 -s ifconfig.me                                # mi IPv4 actual (¡-4! la v6 no cuenta)
```
Panel Cloudways → servidor → **Security** → agregar la IPv4 actual. Esperar
~1 min y reintentar.

---

## 4. VPS (IONOS) — según el tipo de release

Gates locales que `publicar-vps.sh` corre antes de tocar el VPS (abortan con la
receta en el mensaje; todos corren también en `--dry-run`):

| Gate | Qué exige | Incidente que lo originó |
|---|---|---|
| 2 | working tree sin cambios | — |
| 6 | `manifest.json` `version` = vN.M.x del deployment pedido (`v8.10` sirve `v8.10.x`) | deploy v8.8 que shipeó código v8.7.2 (2026-10-07) |
| 5 | `master/`, `users/ricardo/bootstraps/<B>/*RECprom.dta`, `health.php` | r(601) del 2026-07-09; v8.10.0 |
| 7 | docroot = `git ls-files 04_1/` (nada versionado falta, nada sin versionar sobra) + activos de humo presentes | deploy v8.10 sin css/js/plugins (2026-10-16) |
| 4 | estructura `vN.M` / `N.M` en el VPS (o la crea con `crear-deployment`) | — |

Y tras el cutover, la **Fase 6** exige HTTP 200 de `health.php`, el commit
desplegado **y un activo por clase del esqueleto** (css, js, plugins, imagen,
favicon, `cargaDefault.php`, `jsonSankey.php`, y la ruta `/NTA` de la sección
de método — 15 entradas; una sin extensión es una ruta servida por
`<entrada>/index.php`); si alguno falla, rollback automático. Correr desde el clon cuyo `04_1_simuladorfiscal.ciep.mx/` es el
del repo (credentials `LOCAL_SITE_ROOT` = `LOCAL_REPO_ROOT/04_1_…`); si
apunta a otro sitio, el Gate 7 solo verifica existencia y lo avisa.

### 4a. Patch (mismo deployment)

```bash
bash 05_scripts/publicar/publicar-vps.sh vA.B      # el deployment vigente, p. ej. v8.1
```
Password al pedirlo; **de corrido, sin interrumpir** (una interrupción a media
Fase 3 deja permisos rotos → 403). El swap preguntará `current: vA.B → vA.B`
(mismo destino): confirmar.

### 4b. Minor (deployment nuevo) — TRES pasos, el primero DENTRO del VPS

**Paso 1 — Crear la estructura en el VPS.** Los directorios viven en rutas
de root y el `chown` a `ciepmx` es indispensable (sin él, el rsync no puede
escribir). Hay dos caminos:

**1a. Automático (I.4, desde 2026-10-01); `crear-deployment` ya está instalado
en el VPS (Gate 4 lo usó el 2026-10-30 para crear v8.14):** no haces nada; el Gate 4 de `publicar-vps.sh` detecta
que el deployment no existe y lo crea con `sudo -n crear-deployment vA.B`
— el único comando que `ciepmx` puede correr con `sudo` sin contraseña.
Salta al Paso 2.

*Instalación única de `crear-deployment` (requiere tu contraseña de `sudo`;
la contraseña NO se comparte ni se guarda en credentials):*
```bash
# desde el clon de desarrollo: sube el script a tu home del VPS
scp 05_scripts/publicar/vps/crear-deployment 05_scripts/publicar/vps/ciepmx-deploy.sudoers ciepmx@66.179.250.191:~/

ssh ciepmx@66.179.250.191
sudo install -o root -g root -m 0755 ~/crear-deployment /usr/local/sbin/crear-deployment
sudo visudo -cf ~/ciepmx-deploy.sudoers                 # valida sintaxis: debe decir "parsed OK"
sudo install -o root -g root -m 0440 ~/ciepmx-deploy.sudoers /etc/sudoers.d/ciepmx-deploy
sudo -n /usr/local/sbin/crear-deployment v0.0           # prueba sin contraseña: crea v0.0 y 0.0
sudo rm -r /var/www/html/v0.0 /SIM/OUT/0.0              # limpia la prueba
sudo -n true                                            # debe seguir diciendo "a password is required"
rm ~/crear-deployment ~/ciepmx-deploy.sudoers
exit
```
Qué queda autorizado: exactamente `/usr/local/sbin/crear-deployment`, que
solo acepta `vN.M` (regex estricta, sin rutas ni patch) y solo hace `mkdir` +
`chown ciepmx` de `/var/www/html/vN.M` y `/SIM/OUT/N.M`. Todo lo demás sigue
pidiendo contraseña. Para revocarlo: `sudo rm /etc/sudoers.d/ciepmx-deploy`.

**1b. Manual (si `crear-deployment` no está instalado):** el Gate 4 aborta
con esta misma receta en su mensaje:

```bash
ssh ciepmx@66.179.250.191
sudo mkdir /var/www/html/vA.B
sudo mkdir /SIM/OUT/A.B
sudo chown ciepmx:ciepmx /var/www/html/vA.B /SIM/OUT/A.B
ls -ld /var/www/html/vA.B /SIM/OUT/A.B    # verificar: owner ciepmx en ambos
exit
```

**Convención asimétrica de nombres (no es typo):**
`/var/www/html/` lleva prefijo "v" (`v8.1`); `/SIM/OUT/` no (`8.1`).

**Paso 2 — Deploy** (transferencia COMPLETA: sitio + motor + master de GB —
tarda mucho más que un patch; no interrumpir):

```bash
bash 05_scripts/publicar/publicar-vps.sh vA.B
```

**Paso 3 — El cutover.** El swap preguntará
`current: v<anterior> → vA.B` — es el cambio real de producción; confirmar
con `y`. El pipeline imprime al final el **comando de rollback** al
deployment anterior: guardarlo hasta pasar el gate humano (§6). Qué es y
cómo usar ese rollback: §7.

---

### 4c. El corte de datos citable (v8.14b): `datos-<versión>.zip` + `manifest-datos.json`

Lo que el VPS sirve como escenario default y páginas de método es también lo que se **cita**: `publicar.sh` (§3,
antes de crear la Release) empaqueta desde `users/ricardo/` del worktree de publicación `output.txt`, los 10
sankeys, `NTA/*` (los JSON y el reporte de texto; **no** el microdato `nta-persona.dta`: el zip es de salidas publicadas
y el microdato se reproduce con `SIM.do` o la receta de DoD 1), `SankeyNTA/sankey-v3-grupoedad.json`, las 32
carpetas `<ABREV>/` (9 JSON cada una) y `entidades.json` + `entidades-pibe32.json` en
`users/_sidecar/<versión>/datos-<versión>.zip` (306 archivos, 3.7 MB sin comprimir, zip ≈ 1.2 MB; reproducible con
fecha fija) y escribe
`manifest-datos.json` al lado: `sha256` y `bytes` por archivo, `version`, `commit`, `data_updated`, la cita sugerida y
el bloque `vintages` **tal como los registra el motor** (`enigh_vintage` del manifest, `cache/sello.txt`, `procedencia`
y `anclas` de `NTA/nta-grupoedad.json`, `base_generada` de los 32 `master/PIBDeflactor<ABREV>.meta`, los vintages de
la banda que declara `NL/sankey-quintil.json`). Los dos archivos suben a la Release como assets y
`release_post_verify` los verifica por digest sha256 como a los 26 crudos.

```bash
bash 05_scripts/publicar/publicar.sh vX.Y.Z --empaquetar-datos   # solo el sidecar (tras SIM.do + contrato-32.sh); lo exige --check
bash 05_scripts/publicar/publicar.sh vX.Y.Z --check              # Gate 9: existe y cuadra (manifest ↔ zip ↔ users/ricardo); Gate 10: CITATION.cff
bash 05_scripts/publicar/publicar.sh --citation                  # regenera CITATION.cff desde el manifest (version, data_updated); commitear
```

Reglas: el Gate 9 aplica desde v8.14.0 y se omite en `--ci` (sin `users/`); si `users/ricardo/` cambia después de
empaquetar, el gate lo detecta (sha por archivo) y hay que re-empaquetar; `CITATION.cff` se regenera en el mismo PR
que bumpea el manifest (el Gate 10 corre también en CI). Sin DOI externo (sin Zenodo): la referencia es la Release.

---

## 5. Verificación post-deploy

```bash
curl -s https://simuladorfiscal.ciep.mx/health.php | grep -i "version\|commit"
# → Version: vX.Y.Z y el commit del HEAD tagueado

curl -s https://simuladorfiscal.ciep.mx/cargaDefault.php | head -c 300
# → JSON con los números de MI corrida local fresca (no fósiles)

curl -s https://simuladorfiscal.ciep.mx/jsonSankey.php | head -c 300
# → JSON no vacío del escenario fresco

for p in css/custom.css js/stataCalcula.js plugins/bootstrap/css/bootstrap.min.css images/TE_Trabajo.png favicon.ico; do
  printf '%-45s %s\n' "$p" "$(curl -sL -o /dev/null -w '%{http_code}' "https://simuladorfiscal.ciep.mx/$p")"
done
# → 200 en todos (la Fase 6 ya lo exige; aquí es la comprobación a ojo del esqueleto)
```

---

## 6. Gate humano (navegador) — desde v8.12.1 el «Calcular» lo da el pipeline

**El clic «Calcular» ya es automático**: la Fase 6 de `publicar-vps.sh` corre
`05_scripts/pruebas/humo-calcular.sh` tras el swap (y tras 125 s de espera por el caché de
realpath de PHP): POST del escenario default a `calculaStata.php` como lo hace el
JS, números en la respuesta (el `output.txt` de la sesión), `PIBY` igual al de la base
(`fixtures/output-default.txt`, 1e-12 relativo, desde v8.20.0: detecta un Stata en `float`) y los 5 `jsonSankey*.php`
de ESA sesión (no el fallback `ciepmx`); y, desde v8.17.1, **un GET a cada endpoint del
default que las páginas piden** (`05_scripts/datos/manifiesto-default.py --endpoints --entidades NL`:
`cargaDefault.php`, los 5 `jsonSankey*.php`, `jsonSankeyNTA.php?corte=v4-economia|v3-grupoedad`
y `?cuenta=grupoedad|panel-grupoedad-sexo|identidad`, `jsonEntidad.php?producto=indice` y los 9
productos de NL) más el default de `jsonSankeyNTA.php`: cada uno 200 con el archivo de
`users/ciepmx/` que la Fase 3b-ter embarcó (la misma derivación). Si algo falla → rollback
automático (Fase 7) con la cola del log de Stata de la sesión en pantalla. Lo que sigue abajo es lo que el
humo NO prueba (interacción, módulos, brecha fiscal con inputs distintos al default).

En Chrome (o Firefox sin VPN):
1. **Abrir la página**: los defaults y Sankeys iniciales muestran la corrida
   fresca.
2. **Simulación completa** que toque la **brecha fiscal** (ejercita
   FiscalGap → escalar → contrato de params en producción).
3. **Módulos de gasto** (perfiles, incidencia) — la ruta de PEF/Simulador.
4. Health de rutina ya cubierto por el paso 5.

Si truena → correr el **rollback impreso** por el pipeline, y diagnosticar
con el sitio anterior sirviendo.

---

## 7. Rollback — qué es, cuándo, y cómo

### Qué significa

El VPS sirve el sitio a través de dos **symlinks** (accesos directos a nivel
de sistema de archivos): `/var/www/html/current` apunta al deployment del
sitio activo, y `/SIM/OUT/current` al del motor Stata. Apache y los PHP solo
conocen `current` — nunca una versión concreta. **Hacer rollback = re-apuntar
esos dos symlinks al deployment anterior.** Es instantáneo (no copia nada),
no borra el deployment nuevo (queda ahí para diagnóstico), y es reversible
(re-apuntar de vuelta).

### Cuándo hacerlo

Cuando el gate humano falla tras un cutover: el sitio no carga, las
simulaciones truenan, los números salen absurdos — y el diagnóstico no es
obvio en minutos. **Regla: producción sana primero, diagnóstico después.**
Con el rollback hecho, el sitio anterior sirve mientras se investiga el nuevo
con calma.

### Cómo (el comando exacto)

El pipeline lo imprime al final de cada corrida ("Rollback manual si lo
necesitas"). Su forma general — re-apuntar AMBOS symlinks al deployment
anterior:

```bash
ssh ciepmx@66.179.250.191 "ln -sfn '/var/www/html/v<ANTERIOR>' '/var/www/html/current' && ln -sfn '/SIM/OUT/<ANTERIOR>' '/SIM/OUT/current'"
```

(ejemplo real tras el cutover v8.0 → v8.1: `v<ANTERIOR>` = `v8.0` y
`<ANTERIOR>` = `8.0`). Verificar de inmediato:

```bash
curl -sI https://simuladorfiscal.ciep.mx/health.php | head -1     # 200
curl -s https://simuladorfiscal.ciep.mx/health.php | grep -i version  # la versión ANTERIOR
```

### El límite que hay que tener claro

El rollback de symlink **solo existe entre deployments distintos** (tras un
minor). En un release **patch**, el rsync escribe **sobre el mismo
directorio**: no hay "anterior" completo al cual volver — solo el backup de
Fase 0, que cubre únicamente la config de Apache, no el sitio ni los datos.
Esa es exactamente la razón de la regla del §0: cambios grandes → deployment
nuevo. Si un patch sale mal, el camino es fix-forward (corregir y
re-desplegar), no rollback.

### Después de un rollback

1. Diagnosticar el deployment nuevo (sigue intacto en su directorio).
2. Corregir → commit → (si amerita) versión nueva.
3. Re-desplegar y re-apuntar `current` con el mismo mecanismo.

---

## 8. Después del deploy (según el release)

> **Cronómetro del «Calcular» (v8.12.2):** los segundos de la cuenta regresiva viven en un solo archivo, `04_1_simuladorfiscal.ciep.mx/js/config-tiempos.js` (`CIEP_TIEMPOS`, una constante por flujo = tiempo del VPS + ~25 %). Si un release cambia lo que tarda el motor, re-medir (el «Calcular» de humo de la Fase 6 imprime el tiempo del principal en el VPS) y ajustar ahí; el reloj es cosmético, el fin lo dicta la respuesta.

- Regenerar `.tex` (`$export`) + **compilar el libro** si los números del
  libro cambiaron; pasada de prosa donde las cifras se movieron.
- Comunicado/nota de corrección si aplica (decisión institucional).
- Bitácora del endpoint: `02_governance/deploys/endpoint-stata.log`, **local** (`*.log` no se versiona; `publicar.sh` y `publicar-endpoint.sh` crean la carpeta al escribir).
- Museo `/anteriores/` (cuarto canal, ciclo de vida propio, fuera de `current`; decisión 2026-10-01): solo si cambió `04_3_anteriores/`, `bash 05_scripts/publicar/publicar-anteriores.sh [--dry-run]` (credenciales del VPS; su Gate 2 es `05_scripts/pruebas/verificar-anteriores.py`: 0 recursos rotos y 0 hosts de desarrollo). Un release del motor no lo toca.

---

## 9. Fuentes y reproducibilidad — SCN congelado desde v8.15b; el resto, en vivo

**El SCN no se lee en caliente** (política de fuente SCN, firmada el 2026-10-30:
`CUAD-0.md` §4 bis). `UpdateSCN` lee solo el asset congelado
`raw/SCN/scn-congelado-<anio>.zip` (las 525 series BIE completas y los 7 cuadros CSI,
con sha256, fecha de consulta y etiqueta INEGI en `manifest.json: scn_vintage`); sin
asset aborta (salvo `rawwip`, que descarga y lo declara). Un cambio de INEGI entra solo
por PR de datos (`refrescar-scn.sh`, `runbook-actualizar-assets.md` §2d).

**Lo demás sigue en vivo** (decisión 2026-10-15): `DatosAbiertos` baja de la SHCP y
`pibe-32.sh` baja las bases de PIBE/deflactor de las 32 (§13.1) cada vez que corren. La
SHCP agrega meses e INEGI revisa sus series, así que dos corridas en fechas distintas
pueden dar `output.txt` distintos sin que el código cambie. **Se asume esa
consecuencia** para esas fuentes: el `output.txt` que se publica es el del día en que
se corrió, y no se garantiza regenerarlo al byte después.

Entre v8.2 y v8.9 existió un mecanismo de "fuentes congeladas" (`global fuentes`,
asset `fuentes-AAAA-MM-DD.zip`, `05_scripts/ancla-reproducibilidad.json`, modo
`prueba-maquina-virgen.sh --reproducibilidad`, Gate 9 de `publicar.sh`) que fijaba esas
descargas a una fecha para reproducir el ancla publicada. Se retiró por decisión de
Ricardo (minimalismo); el SCN volvió a congelarse en v8.15b por otro camino (asset del
manifest, no `global fuentes`). El asset
`fuentes-2026-10-06.zip` sigue en la Release v8.9.0 solo como histórico. Lo que sí se
conserva de aquella etapa, porque mueve números con independencia de las fuentes:

| Pieza | Por qué importa |
|---|---|
| Estado cero al publicar (`global update`: borra `raw/temp/` y `master/<anioenigh>/*_pc`, `deducciones`) | los cachés micro solo se crean si faltan; sin `update` se heredan de versiones anteriores del código |
| StataNow 19.5 | Stata 17 vs 19.5 difieren en ~52 de ~5,000 valores (xtile/probit/Mata) y Stata 17 no descarga de la SHCP |
| `set processors 1` en batch | `collapse (sum)` en MP depende del número de hilos; con 1, MP = SE al bit (solo afecta los `sankey-*.json` a 16 dígitos) |
| `quietly { log using … log off }` en bloque | con `do`, el eco del comando caía dentro de `output.txt` |

### 9.5 Toggles en batch: la copia `SIM_run.do`

Los toggles de `SIM.do` §0.4 (`nographs`, `output`, `update`, `entidad`, `hasta`,
`textbook`, `export`) se activan descomentando la línea en `SIM.do`. Los scripts que
corren en batch **no tocan `SIM.do`**: generan una copia `SIM_run.do` con (a) la ruta
de la copia/clon en la línea `global SIMROOT` y (b) los globals que necesitan
insertados justo después de `macro drop _all` (así sobreviven al borrado de macros y
mandan sobre los `//global` comentados). Lo hacen `prueba-maquina-virgen.sh` (`sim_run`,
modo `--zip`) y `compuertas-entidad.sh`. (Hasta 2026-10-15 esto se hacía con un
`SIM-local.do` gitignored que `SIM.do` §0.5 ejecutaba; se retiró.)

### 9.6 Reglas de calibración del IVA (desde v8.8.0)

- **Informalidad/evasión (`IVAT[13]`, `SIM.do` §4.5)** es la fila "Informalidad %"
  que imprime `Expenditure.do` §5: (IVA potencial ENIGH − IVA observado)/potencial,
  ambos en % del PIB del año de la ENIGH. **Desde el 30-dic-2026 no se copia a mano:**
  `Expenditure.do` la guarda en `consumption_categ_iva.dta` y `SIM.do` §4.2 la lee,
  redondeada a un decimal, en cada corrida completa. Lo mismo con la informalidad de
  asalariados, `DED[1,4]`, que mide `Households.do` §11.1 y va a dos decimales. Si
  cambian los perfiles (`perfilpc`, nueva ENIGH) o las fuentes (PIB del SCN,
  recaudación observada), el valor cambia solo: se ve en las llaves `IVA` e `ISRDEDU`
  de `output.txt` y su causa se anota en el CHANGELOG. Sigue a mano, POR CONFIRMAR,
  la de personas físicas (76.84): el modelo no la mide. La de personas morales (66.53) salió
  del formulario y del motor el 31-dic-2026, por decisión de Ricardo Cantú del 30-dic-2026: el
  impuesto es de sociedades y el modelo no les asigna informalidad.
- **Regla de tres del IVA (`IVA_Mod.do`), desde el 1-ene-2027** (decisión de Ricardo
  Cantú del 28-dic-2026: que el sitio, sin cambios, dé la cifra de Hacienda). El IVA
  simulado (el que da la ley sobre el consumo de la ENIGH, llevado al año del Paquete
  con precios, productividad y población, × (1 − informalidad)) se multiplica por un
  cociente: cifra de la Ley de Ingresos / resultado del módulo con los parámetros por
  omisión. Lo calcula `SIM.do` §4.5b en cada corrida completa y queda en
  `master/iva-cociente.do`; sin el archivo, el módulo se detiene. **No se escribe a
  mano**: el `4.249/4.495` que v8.8.0 retiró (calibración del Paquete 2022) caducó por
  eso. Hasta el 31-dic-2026 la diferencia se declaraba como residuo. El cociente la
  absorbe, no la explica: el cuadro de `SIM.do` §4.5b imprime las dos cifras.

---

### 9.7 `global entidad`: el motor entidad-consciente (2026-10-10)

`SIM.do` §0.4 trae `//global entidad "Nuevo León"` comentado y se activa descomentándolo
(o en la copia `SIM_run.do` de los scripts, §9.5). **Regla de oro:** todo lo de
entidad vive dentro de `if "$entidad" != ""`; con el global vacío no corre ni una línea
nueva ni se escribe un archivo nuevo, así que los archivos nacionales no cambian. Con el global puesto:

| Pieza | Qué hace | Dónde escribe |
|---|---|---|
| `SIM.do` §0.6 | `SIMentidad` valida el nombre contra el catálogo (`$entidadesL`; posición = clave INEGI de la ENIGH, `substr(folioviv,1,2)`) y deriva la abreviatura (`$entidadesC`, la misma que `Poblacion.ado` usa en sus escalares). Nombre mal escrito = error accionable con el catálogo | `users/<id>/<ABREV>/` |
| `SIM.do` §1 | `Poblacion if entidad == "<nombre>"` (CONAPO): tarjeta demográfica y escalares `pob*<ABREV>` | `graphs/` (si hay gráficas) |
| `SIM.do` §8.2 → `SankeySF.do` | tras los 5 Sankeys nacionales, los de la entidad: `keep if` por clave INEGI sobre `aportaciones.dta`; corte **quintil estatal** (re-ranking dentro de la entidad con el criterio de ingreso de `Households.do` §12: ingreso bruto más pensiones, `ingconpension` de `master/<anioenigh>/households.dta`) en lugar del decil nacional, más grupoedad, sexo, rural y escol; renglones per cápita con la población ENIGH de la entidad (fórmula actual) y renglones `% PIB × pibY` repartidos por población (`entidad_macro`, supuesto declarado en el CHANGELOG); banda de vintages ENIGH y sellos de muestra como campos del JSON | `users/<id>/<ABREV>/sankey-{quintil,grupoedad,sexo,rural,escol}.json` |
| `SIM.do` §8.2 → `CicloEntidad.do` (2026-10-11) | tras los Sankeys de entidad, la gráfica "La carga fiscal por edades" del sitio nacional (`PerfilDeVida.ado` `graphpiramide` → `APORT*` de `output.txt`) filtrada a la entidad: `AportacionesNetas = ImpuestosAportaciones − Transferencias` por quinquenio × sexo × grupo de deciles nacionales, en % del neto total de la entidad (`pct`) y del nacional (`pct_nac`: Σ de las 32 entidades = `APORT*`), con `n`, `pob`, `aporta`, `recibe`, `top1_*` y `sello` por celda; rejilla completa (46 celdas), nada se suaviza | `users/<id>/<ABREV>/ciclo-vida.json` (JSON plano) |

Reglas fijas (2026-10-15, antes globals de SIM.do §0.4): banda de vintages ENIGH 2016-2024
(los que existan en `users/<id>-v<t>/aportaciones.dta`; `compuertas-entidad.do` la omite para
las 31 entidades que no son la de la sesión pasando `"0"` como 4.º argumento de `SankeySF.do`),
renglones macro repartidos por población (`pob`), cuotas IMSS dentro de "Imp al trabajo" como el
nacional, sellos n < 100 personas y top1 > 25 %, series de `ciclo-vida.json` por grupos de deciles
nacionales. El JSON de entidad lleva
un bloque `entidad:{nombre, clave, abrev, corte, pobEnt, pobNac, macro, cuotas, selloN,
selloTop1, vintages, celdas:[{celda, n, hog, pob}]}` y, en cada enlace micro, `n`, `top1`,
`sello` (0/1), `bmin`, `bmax` y `v<t>` (valor de la celda con cada vintage: participación
de la celda de la entidad en el total nacional de la familia × total nacional vigente).

Compuertas de salida del PR (evidencia en `diag-pivote-entidad-2026-10-10/F1/`):
1. paridad nacional con `entidad` vacío: `prueba-maquina-virgen.sh --zip`;
2. aditividad: Σ de los 32 Sankeys de entidad = Sankey nacional (`05_scripts/pruebas/compuertas-entidad.sh`, que corre
   `SIM.do` + `compuertas-entidad.do` en una sesión y verifica con `compuertas-entidad.py`);
3. testigo: NL por quintil estatal reproduce las participaciones selladas del sprint (`dis<fam>nle<dec>` del
   `statajson_entidad-nl.json`, 90 celdas, reldif ~1e-15);
4. segundo estado (Jalisco u otro): produce outputs y sus sellos de muestra se activan donde n < umbral.

## 10. Topología de trabajo: dónde vive cada cosa y el «baile de master»

Lo que hubo que preguntar tres veces la semana del 13 al 18 de octubre de 2026; queda escrito.
Un solo repositorio git con **varios árboles de trabajo** (`git worktree`): comparten objetos,
ramas y tags (un commit o un tag hecho en cualquiera lo ven todos al instante, sin fetch),
pero cada uno tiene su propio checkout y **una rama no puede estar extraída en dos árboles a
la vez** — de ahí el baile.

### 10.1 Los tres tipos de árbol

| Árbol | Dónde | Qué tiene extraído | Para qué sirve | Qué NO se hace ahí |
|---|---|---|---|---|
| **Clon de Dropbox — la casa de `master`** | `~/Library/CloudStorage/Dropbox-CIEP/Ricardo Cantú/CIEP_Simuladores/SimuladorCIEP` (el repo principal: su `.git` es el de todos los worktrees) | la rama `master`, siempre | ser la copia de referencia que Dropbox mantiene sincronizada (la que abre el IDE y la opción 1 «master, Dropbox» del `sysprofile.do`); `git pull --ff-only` después de cada merge; leer, buscar, consultar | **ninguna operación pesada**: Dropbox sube en vivo cada archivo que cambia (una corrida de `SIM.do` escribe GB en `users/`, `publicar.sh` baja/sube assets, los worktrees de sesión generan logs). Tampoco credenciales (`credenciales-vps.sh`, `credenciales-endpoint.sh`, `set_token.do` con token real): Dropbox las copiaría a la nube. Tampoco commits de trabajo ni `git add -A` (archivos `conflicted copy`, `.DS_Store`). |
| **Worktree de publicación** | fuera de Dropbox: `~/CIEP_Simuladores/SimuladorCIEP-release-vX.Y.Z` | **HEAD desprendido** (`detached`) en el commit de `master` que se publica, o en el tag | correr los rituales que necesitan Stata, assets o credenciales: `SIM.do` completo, `publicar.sh vX.Y.Z` (`--check` y real), `publicar-vps.sh`, `prueba-maquina-virgen.sh --download`, `perfilar-web.sh`, `compuertas-entidad.sh`. Tiene el marker `.clon-desarrollo`, los dos `*-credentials.sh`, `raw/`, `master/` y `users/ricardo/` (bootstraps, `*RECprom.dta`). Es el único árbol que habla con el VPS y con Cloudways. | extraer `master` (está en Dropbox: git lo rechaza, y así debe ser); editar código a mano (si hay que corregir, es un PR desde un worktree de sesión). |
| **Worktrees de sesión** (agentes y ramas de Ricardo) | fuera de Dropbox: `~/CIEP_Simuladores/SimuladorCIEP-<tema>` | una rama propia (`perf/...`, `fix/...`, `ci/...`) creada desde `origin/master` | desarrollar, probar, abrir el PR. Desechables: no tienen `raw/` ni `users/` ni credenciales; si la sesión necesita assets, los pide con `prueba-maquina-virgen.sh --download --into "$PWD"` o apunta `--root` al worktree de publicación (como hace `perfilar-web.sh`). | tocar `master`; publicar; copiar credenciales. Se borran al mergear (`git worktree remove`). |

> Pendiente (FLAG, 2026-10-18): `Web.Stata.do` §0.1 y el `sysprofile.do` de la Mac todavía apuntan
> el SITE de Stata al clon de Dropbox; mientras no se muevan al worktree de publicación, una corrida
> local del flujo web escribe `users/<id>/` (≈ 900 MB) dentro de Dropbox. `perfilar-web.sh --root`
> ya lo evita para el perfilado; el resto es decisión de Ricardo.

Regla de bolsillo: **Dropbox = leer; publicación = rituales; sesión = cambiar.** `master` solo se
mueve en GitHub, por PR (branch protection); ningún árbol local hace `git push origin master`.

**El cuarto árbol: `-datos`.** `~/CIEP_Simuladores/SimuladorCIEP-datos` es el clon con los **datos
canónicos**: `raw/` (12 GB), `master/` (5 GB, con los 32 `PIBDeflactor<ABREV>.{dta,meta}` del sello pibe-32)
y `users/ricardo/` de la última corrida completa que reprodujo el baseline (`compuerta-numeros.sh` verde ahí).
Las corridas de evidencia de una sesión **no** se hacen en Dropbox ni en `-datos`: se hacen en worktrees
desechables que **clonan** `raw/` y `master/` de `-datos` con `cp -Rc` (clon APFS, gratis) y copian
`set_token.do` y `.clon-desarrollo`; `users/` nace vacío. Máximo tres corridas a la vez (30 min cada
una a 1 procesador; cuatro suben a 55 min). Al terminar: `git worktree remove --force` y se conserva solo
la carpeta `~/CIEP_Simuladores/diag-<tema>-<fecha>/` (wrap.log, output.txt, JSON, gate, `pr-body.md`).
El `users/ricardo/output.txt` del clon de Dropbox está vacío por diseño: el gate de números se corre
contra `-datos` o contra la carpeta diag de la corrida. `-datos/users/ricardo-v{2016..2024}/` guarda las cinco
bases de la banda de vintages (v8.14b: las de la receta); un worktree de corrida que vaya a producir Sankeys de
entidad las clona también.

### 10.2 Crear y tirar un worktree de sesión

```bash
cd "$HOME/Library/CloudStorage/Dropbox-CIEP/Ricardo Cantú/CIEP_Simuladores/SimuladorCIEP"   # cualquier árbol del repo sirve
git fetch origin
git worktree add -b fix/<tema> "$HOME/CIEP_Simuladores/SimuladorCIEP-<tema>" origin/master
cd "$HOME/CIEP_Simuladores/SimuladorCIEP-<tema>"       # trabajar, commitear (archivos explícitos), push, gh pr create
# al terminar (PR mergeado o descartado):
git worktree remove "$HOME/CIEP_Simuladores/SimuladorCIEP-<tema>"
git branch -d fix/<tema>                                   # -D si se descartó sin mergear
git worktree list                                          # inventario: qué árboles existen y en qué están
```

### 10.3 El «baile de master» (cada vez que un PR entra)

1. **GitHub**: el PR se mergea a `master` (con el check `gates-sin-stata` verde, §11).
2. **Clon de Dropbox: intocable** (firma CUAD-1-2 §C, 8.16b). Ninguna sesión ni ningún script hace ahí
   `stash`, `reset`, `checkout`, `switch`, `pull` ni `merge`, ni escribe archivos: es el árbol que abre el IDE y
   el que Dropbox sincroniza, y lo que tenga (rama, cambios sin commit, conflictos) es de Ricardo. Si Ricardo
   quiere traer el merge, lo hace él, a mano y cuando quiera. El `baile` ya no lo toca.
3. **Clon de publicación `-datos`** (`~/CIEP_Simuladores/SimuladorCIEP-datos`): tiene `master` extraído desde
   8.18a y los datos canónicos. El paso `baile` de `ritual.sh` hace aquí `fetch` + `checkout master` +
   `pull --ff-only` y exige HEAD = hash del merge y árbol limpio.
   ```bash
   cd "$HOME/CIEP_Simuladores/SimuladorCIEP-datos"
   git status                       # limpio (lo que generan los rituales está en .gitignore: users/, raw/, master/, logs)
   git fetch origin --tags
   git checkout master && git pull --ff-only
   git log --oneline -1             # debe ser el hash del merge
   ```
   Desde aquí corren §1–§5 (pre-flight, tag, `publicar.sh`, `publicar-vps.sh`). El tag creado
   aquí (`git tag -a ... && git push origin vX.Y.Z`) lo ven todos los árboles.
4. **Minor con deployment nuevo**: en vez de reutilizar el worktree anterior, se crea uno
   (`git worktree add --detach "$HOME/CIEP_Simuladores/SimuladorCIEP-release-vX.Y.0" origin/master`)
   y se le copian a mano, **una vez**, `.clon-desarrollo` y los dos `*-credentials.sh` del
   anterior (gitignored; no viajan solos). `raw/` se puebla con `prueba-maquina-virgen.sh --download --into "$PWD"`;
   `master/` y `users/ricardo/` los produce `SIM.do`. El worktree viejo se queda como rollback
   local hasta que el deployment nuevo esté verificado (§5–§6); después, `git worktree remove`.
5. **Worktrees de sesión** abiertos: no se tocan; cada rama se rebasa o se vuelve a crear desde
   `origin/master` cuando toque.

Síntomas y causa:

| Síntoma | Causa | Qué hacer |
|---|---|---|
| `fatal: 'master' is already checked out at '…/Dropbox-CIEP/…'` | `master` quedó extraído en el clon de Dropbox y `ritual.sh baile` intenta extraerlo en `-datos` | el ritual no toca Dropbox (firma §C): Ricardo mueve el clon de Dropbox a otra rama o a HEAD desprendido cuando quiera; mientras, `-datos` puede correr en `git checkout --detach <hash>` a mano |
| `git pull` en Dropbox dice "Not possible to fast-forward" | alguien commiteó en el clon de Dropbox | `git log origin/master..master` para ver qué es; moverlo a una rama (`git branch rescate/<tema>`) y `git reset --hard origin/master` |
| `publicar.sh` aborta "NO está marcado como clon de desarrollo" | se corrió desde Dropbox o desde un worktree de sesión | ir al worktree de publicación; si es uno nuevo, `touch .clon-desarrollo` (10.3.4) |
| El sitio o `raw/` están incompletos en el worktree de publicación | se creó el worktree y se copió a mano | `git checkout -- 04_1_simuladorfiscal.ciep.mx` (nunca copiar de Dropbox); `prueba-maquina-virgen.sh --download --into "$PWD"` |

### 10.4 Lo obligatorio, en cinco líneas (v8.14)

1. **El baile es obligatorio** en cada merge (§10.3) y **solo mueve `-datos`**: GitHub mergea → `-datos`
   `git checkout master && git pull --ff-only` (paso `baile` de `ritual.sh`). El clon de Dropbox es intocable
   (firma CUAD-1-2 §C, 8.16b): si se queda atrás, el IDE edita sobre viejo y eso lo resuelve Ricardo, no un script.
2. **El tag se crea sobre el hash explícito**, no sobre «lo que esté extraído»: `git tag -a vX.Y.Z <hash>
   -m "…"` con el hash que `git log --oneline -1 origin/master` acaba de mostrar y que coincide con el
   `version` del manifest (Gate 3). Después `git push origin vX.Y.Z`. Un tag sobre HEAD de un worktree
   desprendido en el commit equivocado es irreversible una vez empujado (incidente v8.8: código v8.7.2 bajo
   el letrero v8.8).
3. **La versión de deployment no es la del código** (§0 y Gate 6 de `publicar-vps.sh`): `publicar-vps.sh
   vN.M` despliega al directorio `vN.M` y exige que el manifest diga `vN.M.x`. Minor = directorio nuevo
   (rollback instantáneo); patch = el mismo.
4. **El candado del ritual** (v8.14): `publicar.sh` (también `--check`) y `publicar-vps.sh` abortan si hay
   una corrida viva (`pgrep`: `correr-sim.sh`, `contrato-32.sh`, `compuertas-entidad.sh`, `pibe-32.sh`,
   `prueba-maquina-virgen.sh`, `vintage-aportaciones`, cualquier `stata-se|mp -b`) o si el `wrap*.log` /
   `SIM*.log` más reciente bajo `SIM_EVIDENCIA` (default `~/CIEP_Simuladores`, profundidad 3) o en la raíz
   del repo **no termina en «end of do-file»** (una corrida que murió termina en `r(###);`; una viva no ha
   cerrado). No hay bandera para saltarlo: se espera a la corrida o se repite. Antes del ritual, cierra o
   mueve fuera de `SIM_EVIDENCIA` los logs de corridas abandonadas.
5. **Los números del PR salen de `-datos` o de la carpeta diag de una corrida completa** (10.1, cuarto
   árbol), nunca de una corrida suelta sobre el `households.dta` del clon de Dropbox (difiere del canónico).

### 10.5 Lo que es de un solo clon: las palancas de `SIM.do` §0.4 y `simulador.stpr`

Dos cosas de la raíz son estado de **un** clon, no del proyecto, y cada una se trata distinto:

- **Las palancas de desarrollo de `SIM.do` §0.4** (`hasta` 1–7 = paro temprano al cerrar la sección, `nographs`, `update` en §0.6, `textbook`,
  `rawwip`, `export`, `entidad` en §0.5, `output` en §0.7) **se editan localmente, descomentando su línea en §0.4, y no se commitean**:
  `master` las lleva todas comentadas y los clones de corrida (`-datos`, los worktrees del ritual) llevan el `SIM.do` de `master` sin tocar.
  Decisión de Ricardo (2026-11-08, ejecutada en la sesión 8.18): el mecanismo `config-local.do` + `SIM.do` §0.1b de 8.17 Bloque 0 (PR #67)
  se revirtió; `SIM.do` vuelve a ser el único panel y `id` vuelve a `c(username)`. Lo que `SIM.do` fija sin condición (`bootstrap`, `seed`,
  `algebra`, los parámetros firmados de §0.8–§0.8c) no es palanca: los valores alternos de Cuadratura entran como globals extra de
  `correr-sim.sh`, que los inserta en su copia `SIM_run.do`. Antes de `git add SIM.do` se revisa el diff: §0.4 debe quedar como en `master`
  (el hotfix 49f65fb viajó con `global hasta "3"` activo y es el incidente que motivó las dos soluciones).
- **`simulador.stpr` (versionado).** Sigue en git (decisión 2026-07-04, `arquitectura.md` §2.8): es el mapa del proyecto
  para quien abre Stata. Pero Stata lo reescribe en cada save del Project Manager, así que en un clon personal (el de
  Dropbox, el experimental del manual) conviene decirle a git que ignore los cambios locales sin sacarlo del repo:

  ```bash
  git update-index --skip-worktree simulador.stpr       # git deja de ver los saves automáticos de Stata
  git ls-files -v | grep '^S'                            # inventario: qué archivos están en skip-worktree
  git update-index --no-skip-worktree simulador.stpr    # para commitear un cambio INTENCIONAL del árbol del proyecto
  ```

  Si `master` trae un `.stpr` nuevo, `git pull` se queja de que el archivo local cambiaría: `--no-skip-worktree`,
  `git checkout -- simulador.stpr`, `pull`, y de nuevo `--skip-worktree`. Los worktrees de sesión y de corrida no lo
  necesitan (no abren el Project Manager). No usar `assume-unchanged` para esto: es una pista de rendimiento, no una
  promesa, y git la descarta cuando le conviene. Un PR que mueve o renombra archivos actualiza sus rutas en el panel
  en el mismo PR, y el Gate 12 de `publicar.sh` lo verifica: `versionado-y-git.md` §2.5.

---

## 11. Qué gate corre dónde: CI (GitHub Actions) vs. sesión

Desde v8.11c, `.github/workflows/gates-sin-stata.yml` corre en **cada PR a `master`** (y en cada
push a `master`) todo lo que se puede verificar sin Stata, sin assets pesados y sin
credenciales. Lo demás sigue siendo ritual de sesión (Stata no está en CI: licencia).

| Gate | En CI | Fuera de CI (sesión / ritual) | Por qué |
|---|---|---|---|
| `shellcheck` de `05_scripts/*/*.sh` (el nombre del check conserva `05_scripts/*.sh`: es el check requerido) | **sí**, severidad `error` bloquea; `warning` se imprime y no bloquea (17 avisos heredados, la mayoría falsos positivos: comas dentro de `--chmod=…`, `do` literal en strings) | — | estático |
| `verificar-gitignore.sh` (85 casos) | **sí** | — | estático |
| `php -l` de los PHP del sitio | **sí** | — | estático |
| Harness de seguridad del sitio (`prueba-sitio-seguridad.sh`: `php -S` + Stata falso; payloads de inyección/traversal → 400, válido → 200 con `.do` limpio) | **sí** | — | no necesita Stata: el falso registra la llamada y el `.do` nunca se ejecuta |
| Sitio auto-contenido (`verificar-sitio-autocontenido.sh`: docroot == `git ls-files 04_1/`, sin fantasmas, activos referenciados existen; roturas conocidas en `05_scripts/pruebas/fixtures/sitio-referencias-rotas-conocidas.txt`) | **sí** | el Gate 7 de `publicar-vps.sh` lo repite sobre el worktree de publicación antes del rsync | estático; en CI protege contra el enlace a un archivo que no viaja en git |
| `/NTA` (`prueba-sitio-nta.sh`: `php -S` + el Sankey v2 y la cuenta del motor como fixtures; la ruta responde, `jsonSankeyNTA.php` sirve el v2 por default y valida `corte`/`cuenta`, mismo conteo de nodos/enlaces que el origen (52/174 con el fixture), la página no trae números, lo que FusionCharts dibuja es idéntico, como cadena, al JSON de origen y las cifras de «Anchoring and residual» se llenan desde `?cuenta=grupoedad`; `--png` exporta la captura) | **sí** (Chrome headless) | sin argumentos toma `users/ricardo/SankeyNTA/sankey-v2-grupoedad.json` y `users/ricardo/NTA/nta-grupoedad.json` de la corrida local (o `--json`/`--cuenta`), antes de desplegar | no necesita Stata: lee los JSON ya emitidos |
| `/metodo` (`prueba-sitio-metodo.sh`, 8.18: `metodo.py --check` regenera del repo y exige bytes idénticos a `04_1/metodo/`; `php -l`; `php -S`: índice, cap0, `metodo.json` y cada capítulo responden 200; cero literales de 4+ dígitos en PHP/JS/CSS; Chrome headless: cada página pinta desde `metodo.json`, 10 secciones por capítulo con tabla o párrafo o su FLAG, índice con el sello del JSON, cap0 con la columna «Otro país» vacía, sin errores de JS, enlaces internos 200) | **sí** (Chrome headless) | lo mismo, localmente, antes del PR; `metodo.py --reporte` para leer sellos y secciones vacías | no necesita Stata: lee el repo (§16) |
| Sellos de versión (`prueba-sitio-sellos.sh`: Chrome headless sobre `php -S` abre la portada, `/metodo` (índice, cap0 y un capítulo), `/NTA`, `/entidades` y una entidad, en español y en inglés; todo GET propio de datos, CSS o JS lleva `?v=`: sha1 del contenido (10 hex) si es un archivo del docroot, sha1 de `DEPLOYED_COMMIT` si lo sirve un PHP; `plugins/`, los POST de la portada, imágenes y fuentes quedan fuera; control negativo incluido) | **sí** (Chrome headless) | lo mismo, localmente, antes del PR; `--json <archivo>` deja el censo de peticiones | sin Stata; ver `04_1/sellos.php` (`sello_url()`) y `selloUrl()` en `js/metodo-sankey.js` |
| Terceros (`prueba-sitio-terceros.sh`: estático, ningún `/latest/` ni `<!--[if …]>` en el docroot fuera de `plugins/` y ningún script o CSS de otro origen escrito a mano en un PHP salvo Google Tag Manager; Chrome headless sobre `php -S` en las páginas del de sellos, es y en: cero peticiones `/latest/`, todo script o CSS de otro origen con `integrity` + `crossorigin="anonymous"` salvo GTM y el CSS de Google Fonts, ningún host fuera de la lista del `.js`, a `cdn.fusioncharts.com` solo lo que fija `terceros.php`, ninguna petición fallida ni error de JS, FusionCharts en su versión fija y dibujando; control negativo con un hash alterado y con la versión «latest») | **sí** (Chrome headless; usa la red: el CDN de FusionCharts) | lo mismo, localmente, antes del PR | sin Stata; la versión y los hashes de FusionCharts viven en `04_1/terceros.php`, con el procedimiento para cambiar de versión |
| `publicar.sh` Gate 1 (CHANGELOG tiene la versión del manifest) | **sí** (`--ci`) | — | estático |
| `publicar.sh` Gate 2 (tag anotado) | **no** | `publicar.sh vX.Y.Z --check` en el worktree de publicación, tras crear el tag | el tag lo crea el ritual; un PR de release lleva el manifest bumpeado antes del tag |
| `publicar.sh` Gate 3 (manifest sincronizado) | **sí** | — | estático |
| `publicar.sh` Gate 4 (archivos del manifest-endpoint existen) | **sí** | — | estático |
| `publicar.sh` Gate 5 (raw declarado) | **parcial**: solo `SIM.do` sin `global rawwip` activo | SHA de cada asset presente en `raw/`: `--check` en el worktree de publicación | en CI no hay `raw/` |
| `publicar.sh` Gate 6 (cobertura de assets, `prueba-maquina-virgen.sh --cobertura`) | **sí** | — | estático (grep de `ensure_asset`) |
| `publicar.sh` Gate 7 (clausura transitiva de los `.pkg`) | **sí** | — | estático |
| `publicar.sh` Gate 8 (Release remota completa) | **sí** (solo lectura con `gh` y el token del workflow) | — | red, sin descarga; si la Release aún no existe, pasa |
| `publicar.sh` Gate 9 (corte de datos citable existe y cuadra, §4c) | **no** | `--empaquetar-datos` + `--check` en el worktree de publicación, tras `SIM.do` + `contrato-32.sh` | exige `users/ricardo/` |
| `publicar.sh` Gate 10 (`CITATION.cff` = manifest) | **sí** | — | estático (`--citation` lo regenera) |
| `publicar.sh` Gate 11 (`baseline` declarado y existe como tag; desde v8.15.0, `CUAD-0.md` §4 ter) | **sí** | — | estático |
| Corridas: `SIM.do`, `Web.Stata.do`, `perfilar-web.sh`, `compuertas-entidad.sh` | **no** | worktree de publicación | Stata |
| Paridad local/web, aditividad de entidades, byte-identidad de `output.txt` y de los escalares (`scalarlatex-baseline.txt`) | **no** | sesión, con su evidencia en `diag-*/` y en el PR | Stata |
| Identidad NTA por individuo (`prueba-nta-identidad.sh`, NTA-1/1b/1c): sobre `users/<id>/NTA/nta-persona.dta`, identidad **sin ancla** `C − YL − ImpProd − (τ⁺ − τ⁻) − (YA − YA_ajuste − S_sinancla) − intra = 0` por grupo de edad y por quinquenio × sexo (1e-9 relativo; con ancla, residual = `S_ajuste` declarado), Σ intra-hogar = 0 nacional y por hogar, Σ S sin ancla vs B.8n S.14 (factor y brecha; con ancla multiplicativa Σ S = B.8n), anclas S.14 por construcción (Σ `CpubInd` = D.63, Σ `ImpProd` = D.21 − D.31, Σ `YA_d8` = D.8, Σ τ⁺ efectivo = D.62 + D.759, Σ `YA_base` = B.2n + ⅓B.3n + D.4 neto; escalares de `SCN.ado`), JSON por grupo = base; y, sin Stata, conservación de flujo en todo nodo del Sankey v2.1 (`SankeyNTA/sankey-v2-grupoedad.json`, nodos del contrato, conteo nodos/enlaces) | **no** (la mitad Stata exige `master/SCN.dta` y la base por persona, que no están en git; la mitad Python se puede correr con `--sin-stata` sobre una corrida local) | después de `SIM.do` hasta §3 (o de `NTA.do` suelto), antes de abrir el PR: `bash 05_scripts/pruebas/prueba-nta-identidad.sh` | Stata + `users/` |
| `prueba-maquina-virgen.sh --download` (1.3 GB desde la Release) | **no** | después de `publicar.sh`, antes de anunciar | assets |
| `publicar-vps.sh` (gates con VPS, rsync, health) | **no** | ritual de deploy | credenciales, SSH, producción |
| «Calcular» de humo (`humo-calcular.sh`, Fase 6 de `publicar-vps.sh`) | rojo/verde con Stata falso (`prueba-humo-calcular.sh`, job `sitio-seguridad`) | el real, contra el VPS, en cada deploy | Stata + producción |
| Gate humano del navegador (§6, lo que el humo no prueba) | **no** | Ricardo | humano |

**Gates de sesión (con Stata; v8.14, lo que un PR que toca el motor debe traer en su descripción):**

| Gate de sesión | Qué exige | Cómo se corre |
|---|---|---|
| `compuerta-numeros.sh` | `output.txt` byte-idéntico al baseline y los 10 sankeys ≤ 1e-9 | sobre `users/ricardo` de una corrida completa (`05_scripts/pruebas/correr-sim.sh`; en el ritual, el paso `sim` de `ritual.sh`) |
| Dos caminos | `output.txt` y los 11 JSON byte-idénticos entre una corrida con `master/SCN.dta` enriquecido y otra con las 18 series S.14 borradas (`strip-s14.do`) | dos worktrees desechables, `comparar.py` |
| `prueba-web-batch.sh` (v8.14, FLAG-5) | el «Calcular» default (Web.Stata.do con las llaves de `users/ricardo/output.txt`) reproduce las **47/47 llaves** (46 + `CUADRATURA`, v8.15.0; v8.15.1: `Web.Stata.do` §7.3 carga `master/<anioenigh>/cuadratura.do`) de `output.txt` como cadena | `bash 05_scripts/pruebas/prueba-web-batch.sh --root <worktree con la corrida>` (~2 min) |
| `prueba-web-batch.sh --regla-de-tres` (29-dic-2026) | con el submódulo ISR encendido y sin cambios, el sitio da la cifra de Hacienda en ISR de salarios, de personas físicas y de personas morales, y en cuotas del IMSS: a 1e-9 antes de redondear e igual a tres decimales. Con la última tasa de la tarifa en 36 suben los dos ISR de personas. Tres controles negativos sobre copias temporales de `master/isr-cocientes.do`: sin el archivo y con el año de otro Paquete el módulo se detiene; con un cociente alterado en 1 % la comprobación sale en rojo. Además, las tasas por omisión de `index.php` e `index-en.php` son las que usa la prueba y, desde el 30-dic-2026, los límites y las cuotas fijas que pintan son los de `01_modulos/ISR_Tarifa.do`. Desde el 1-ene-2027, también el IVA con su submódulo encendido: sin cambios da la cifra de la Ley de Ingresos a 1e-9 y todas las llaves del batch; con la tasa general en 17, con «Consumo fuera del hogar» a tasa cero y con cinco puntos menos de informalidad se mueve en la proporción que la prueba calcula aparte; y los mismos tres controles negativos sobre copias de `master/iva-cociente.do`. Desde el 2-ene-2027, también la tasa tope, antes del cociente: con todo gravado, el IVA entre el gasto da t/(1+t), y con una tasa pareja, el ISR de salarios entre su base da esa tasa; dos tasas de cada uno y dos controles negativos. Donde la propiedad no se cumple, la prueba se mide y se imprime con su razón, pero no decide. Reporta cuántos casos corrieron y cuántos pasaron | `bash 05_scripts/pruebas/prueba-web-batch.sh --root <worktree con la corrida> --regla-de-tres` (quince corridas de «Calcular», tres a la vez; con `--a-la-vez 1`, en fila). Con `--con-apagadas`, las pruebas apagadas de la tasa tope también deciden (2-ene-2027). Con `--solo-medir` corre una, con los dos submódulos encendidos, y no decide: imprime las cinco cifras contra Hacienda y los segundos. Con `--solo-medir --cambio llave=valor`, que se puede repetir, corre además cada cambio e imprime las cifras sin él y con él (31-dic-2026) |
| `prueba-nta-identidad.sh` | identidad NTA sin ancla a 1e-9, anclas S.14 por construcción, conservación del v2 y del v3 en ambas unidades, panel | `bash 05_scripts/pruebas/prueba-nta-identidad.sh --dir <worktree>/users/ricardo` |
| `contrato-32.sh` → `compuertas-entidad.py` / `contrato-32.py` | paridad nacional, Σ32 = nacional, testigo NL (`05_scripts/pruebas/fixtures/statajson_entidad-nl.json`, v8.14; regenerado v8.16.0), ciclo de vida Σ32 = `aportaciones-nacional.json` (sin redondear, 8.16b), sellos, banda en las 32 (exige `users/ricardo-v<t>/`: sin las 5 bases aborta, 8.16b) | §13 |
| `prueba-maquina-virgen.sh --download --vintages` | la receta de las cinco bases de la banda (DoD 1, v8.14) deja `users/<usuario>-v<t>/aportaciones.dta` | §13, bases precedentes |
| `prueba-precache-manifest.sh` (regresión del hotfix v8.15.0) | `_precache_manifest.ado` lee `version`/`data_updated`/`baseline` del manifest real y de uno con texto hostil (acentos graves, comillas) sin r(132) | `bash 05_scripts/pruebas/prueba-precache-manifest.sh`, obligatorio si el PR toca texto libre de `05_scripts/manifest.json` o `_precache_manifest.ado` |
| `verificar-nodo.sh` (nodos de `01_modulos/nodos/`, Paquete Económico y ciep.mx) | las seis reglas del nodo (página sin números, contrato con procedencia, determinismo con dos corridas de Stata, raíz sin `.md`) | `bash 05_scripts/pruebas/verificar-nodo.sh [deuda-publica\|portada\|indicadores]` antes de publicar un nodo; no es del ritual del Simulador |
| `prueba-sitio-nta.sh --png`, `prueba-sitio-entidades.sh --png` | lo mismo que CI pero sobre los JSON de la corrida (no los fixtures) y con la captura que se adjunta al PR | `--json/--cuenta/--panel`, `--users` |

**`prueba-sitio-transitorios.sh` local vs CI.** Desde 2026-10-29 el gate falla a veces en local («ReferenceError:
$ is not defined» en la portada, `prueba-sitio-transitorios.js:34`) sobre ramas que en CI (ubuntu) pasan con la
misma portada byte a byte; no se encontró la causa (¿carga del equipo con Stata + Chrome?). **El veredicto lo da
CI**: un rojo local de ese gate no implica regresión; si CI también falla, mirar el orden de carga de
`plugins/jquery` y la espera `networkidle2` + 2.5 s de `abrir()`.

Correr lo mismo que CI, localmente, antes de abrir el PR (todo en segundos):
```bash
shellcheck -S error 05_scripts/*/*.sh && bash 05_scripts/pruebas/verificar-gitignore.sh && \
for f in 04_1_simuladorfiscal.ciep.mx/*.php; do php -l "$f" >/dev/null || echo "ERR $f"; done && \
bash 05_scripts/pruebas/prueba-sitio-seguridad.sh && bash 05_scripts/pruebas/prueba-humo-calcular.sh && bash 05_scripts/pruebas/prueba-sitio-transitorios.sh && bash 05_scripts/pruebas/prueba-sitio-nta.sh && bash 05_scripts/pruebas/verificar-sitio-autocontenido.sh && bash 05_scripts/publicar/publicar.sh --ci
```

**Branch protection (lo hace Ricardo, a mano, una vez que vea el check verde en un PR):** Settings →
Branches → `master` → *Require status checks to pass before merging* → marcar los **once** checks de
`gates-sin-stata` (`shellcheck`, `gitignore`, `php-lint`, `sitio-seguridad`, `sitio-autocontenido`,
`sitio-transitorios`, `sitio-nta`, `sitio-entidades`, `sitio-metodo`, `sitio-sellos`, `publicar-check`). El nombre del check es el `name:` del job
(no su id): cambiarlo rompe la protección. Por línea de comandos (v8.14 añadió `sitio-entidades`; 8.18 añade `sitio-metodo`: el JSON completo con los diez está en el reporte del PR de 8.18 y abajo):
```bash
gh api -X PATCH repos/rcantuc/SimuladorCIEP/branches/master/protection/required_status_checks \
  --input - <<'JSON'
{"strict": true, "contexts": [
  "shellcheck 05_scripts/*.sh (severidad error)",
  "verify_gitignore.sh (85 casos)",
  "php -l de los PHP del sitio",
  "harness de seguridad del sitio (php -S + Stata falso)",
  "sitio auto-contenido (docroot == git ls-files 04_1/)",
  "efectos transitorios del Calcular (Chrome headless + Stata falso)",
  "/NTA: Sankey NTA idéntico al JSON del motor (Chrome headless)",
  "/entidades: 32 páginas generadas, 4 productos y sellos = JSON del motor (Chrome headless)",
  "/metodo: capítulos generados del repo = publicados (Chrome headless)",
  "sellos de versión: todo recurso propio de datos, CSS y JS (Chrome headless)",
  "publicar.sh --ci (gates 1, 3, 4, 5*, 6, 7, 8)"
]}
JSON
gh api repos/rcantuc/SimuladorCIEP/branches/master/protection/required_status_checks --jq '.contexts[]'
```

**Efectos transitorios (v8.12.3):** un efecto de ~1 s (el parpadeo `blink-1` de las tablas tras «Calcular», el refresco de los 5 Sankeys, «Finalizando…») no deja rastro en el DOM final, así que una captura del estado final no lo ve. `bash 05_scripts/pruebas/prueba-sitio-transitorios.sh` los muestrea cada ~100 ms con Chrome headless y corre en CI (job `sitio-transitorios`). Todo cambio al cierre del «Calcular» (`complete`/`success` en `stataCalcula*.js`) debe pasarlo; ojo con las claves duplicadas en el objeto de `$.ajax` (la última gana en silencio).

---

## 12. Regla: el motor solo lee lo que `publicar-vps.sh` embarca (v8.12.1)

**Incidente 2026-10-18 (deploy v8.12).** `_precache_manifest.ado` (candado 2 del cache de
Precache) lee `data_updated` de `${SIMROOT}/05_scripts/manifest.json`. En el VPS `SIMROOT` es el
deployment (`/SIM/OUT/8.12`) y `publicar-vps.sh` nunca había embarcado `05_scripts/`: «Calcular»
abortó con `r(601)` — el candado hizo lo correcto — hasta copiar el archivo a mano. Health check
y esqueleto habían pasado. Segundo deploy consecutivo (v8.10: sitio sin css/js; v8.12: motor sin su
insumo) que rompe el run interactivo y solo lo cacha un clic humano. Los candados se habían
probado en el worktree del agente, nunca contra el layout del deployment.

**Regla.** Un `.ado`/`.do` del motor web solo puede leer, bajo `${SIMROOT}/`, lo que la Fase 3
(motor), 3b (`master/`), 3b-bis (`users/ricardo/bootstraps`, `users/ricardo/cache`) y 3b-ter
(`users/ciepmx`) de `publicar-vps.sh` embarcan. Lo que no embarca, **se embarca** (se añade a la
fase y a `MOTOR_LECTURAS_VPS`) **o no se lee**. Para `users/ciepmx/` (v8.17.1) no hay lista que
añadir: la Fase 3b-ter y `MOTOR_LECTURAS_VPS` la derivan con `05_scripts/datos/manifiesto-default.py` de lo
que las páginas piden; una página que pide un producto nuevo lo mete sola (lección 20). El **Gate 5-remoto** de `publicar-vps.sh` comprueba
en el destino, antes del swap, que cada ruta de `MOTOR_LECTURAS_VPS` existe (y que
`05_scripts/manifest.json` es idéntico al local); la Fase 6 da el clic «Calcular» real.

**Inventario (2026-10-18)** — `grep -rnoE '\$\{?SIMROOT\}?/…' 00_comandos/*.ado *.do 01_modulos/` excluyendo
`master/`, `users/`, `raw/`:

| Ruta bajo `${SIMROOT}/` | Quién la lee | Flujo | Decisión |
|---|---|---|---|
| `05_scripts/manifest.json` | `_precache_manifest.ado` | **web** y batch | **embarcar** (Fase 3a, v8.12.1) |
| `master/<anioenigh>/cuadratura.do` (producto de `Households.do` §9.1: los diez `Cuad*`/`Cuad*PIB` en `%21x`) | `Web.Stata.do` §7.3 → `output.do` (`CUADRATURA`) | **web** (batch los calcula) | **embarcar**: viaja con `master/<anio>/` completo (Fase 3b) y está en `MOTOR_LECTURAS_VPS` (v8.15.1; incidente: `publicar-vps.sh` v8.15 revirtió por `r(111)` en el humo) |
| `master/isr-cocientes.do` (producto de `SIM.do` §4.4b, que corre `ISR_Mod.do calibrar`: año del Paquete, fecha y, para ISR de salarios, de personas físicas y de personas morales y cuotas del IMSS, la cifra de Hacienda, el resultado del módulo con los parámetros por omisión y su cociente, en `%21x`; desde el 30-dic-2026, también los parámetros vigentes, matrices `ISRVig*`, y desde el 1-ene-2027, las tres de la ley del IMSS, `ISRVigLSS*`) | `ISR_Mod.do`, cuando alguien cambia el ISR o las cuotas en el sitio (`moduloCambio = 1`) | **web** (batch lo escribe) | **embarcar**: regla 5b de la Fase 3b (no es `.dta`), revisión local en el Gate 5 y `MOTOR_LECTURAS_VPS` (29-dic-2026). Si falta o es de otro Paquete, el módulo se detiene: no hay cociente de respaldo |
| `master/iva-cociente.do` (producto de `SIM.do` §4.5b, que corre `IVA_Mod.do calibrar`: año del Paquete, fecha, la cifra de la Ley de Ingresos, el resultado del módulo con los parámetros por omisión y su cociente, en `%21x`) | `IVA_Mod.do`, cuando alguien cambia el IVA en el sitio (`moduloCambioIva = 1`) | **web** (batch lo escribe) | **embarcar**: regla 5c de la Fase 3b, revisión local en el Gate 5 y `MOTOR_LECTURAS_VPS` (1-ene-2027). Si falta o es de otro Paquete, el módulo se detiene: no hay cociente de respaldo |
| `01_modulos/{ISR_Mod,ISR_Tarifa,CSS_IMSS_Ley,IVA_Mod,output}.do`, `01_modulos/visualizations/SankeySF.do` | `Web.Stata.do` (`ISR_Tarifa.do`, la tarifa del ISR y la tabla del subsidio por omisión, en todo «Calcular» desde el 29-dic-2026) e `ISR_Mod.do` (`CSS_IMSS_Ley.do`, la rutina de las cuotas del IMSS, desde el 1-ene-2027; en el sitio no lee `05_scripts/cuotas-retiro-lss.csv`) | **web** | ya embarcado (Fase 3a `01_modulos/***`) |
| `00_comandos/*.ado`, `00_comandos/*.scheme` (hasta 8.19, en el root) | `Web.Stata.do` vía `adopath ++ "${SIMROOT}/00_comandos"` | **web** | ya embarcado (Fase 3a) |
| `01_modulos/PerfilesSim.do` | `GastoPC.ado`, `TasasEfectivas.ado` | solo si falta `master/perfiles<año>.dta` (en el VPS existe: Fase 3b) | ya embarcado; no debe correr en el VPS |
| `01_modulos/{Expenditure,Households,PerfilesSim,…}.do`, `visualizations/{Graphs_*,CicloEntidad}.do`, `nodos/*.do` | `SIM.do`, batch | batch | embarcado por `01_modulos/***`; no se leen en web |
| `set_token.do`, `simulador.stpr` | `SIM.do`, `profile.do` | batch / GUI local | **no se lee** en web; `set_token.do` es secreto y no viaja (correcto) |
| `01_raw/CONEVAL/2022/Base` | `Expenditure.do` | batch | no se lee en web (FLAG: ruta `01_raw/`, ¿alias viejo de `raw/`?) |
| `05_scripts/pruebas/fixtures/scalarlatex-baseline.txt` | `scalarlatex.ado` | solo con `$textbook` (documentación) | **no se lee** en web |
| `05_scripts/pruebas/compuertas-entidad.do` | sesión `compuertas-entidad.sh` | sesión | no se lee en web |
| `users/ciepmx/SankeyNTA/sankey-{v4-economia,v3-grupoedad}.json`, `users/ciepmx/NTA/{nta-grupoedad.json, nta-panel-grupoedad-sexo.json, nta-identidad.txt}` (los escribe `01_modulos/NTA.do`, `SIM.do` §3.2b, en `users/ricardo/`), `users/ciepmx/<ABREV>/{sankey-<5 cortes>, ciclo-vida, tasas-efectivas, neto-pibe, meta}.json` ×32 y `users/ciepmx/entidades.json` (`contrato-32.sh`) | `jsonSankeyNTA.php` (`/NTA`: `?corte=v4-economia` default desde v8.17.0, `?corte=v3-grupoedad`, `?cuenta=…`) y `jsonEntidad.php` (`/entidades`, `/entidades/<ABREV>`) | **web** (lectura PHP, sin Stata) | **embarcar**: Fase 3b-ter y `MOTOR_LECTURAS_VPS` lo DERIVAN con `05_scripts/datos/manifiesto-default.py` de lo que `NTA/index.php`, `entidades/index.php`, `_entidad.php` y `js/stataCalcula.js` piden (v8.17.1; antes `DEFAULT_MANIFEST` a mano, que no supo del v4). Lo que ninguna página pide no viaja aunque el endpoint lo admita (v2, v1 `?corte=grupoedad`, `nta-quinquenio-sexo.json`: 404 con pista) |

FLAG (hallazgo del humo): `checkStataStatus.php` solo reporta `completed` cuando existe
`<id>.done`, y nada en el motor ni en `Web.Stata.do` lo escribe; el JS no lo consulta (el POST a
`calculaStata.php` es síncrono). `humo-calcular.sh` hace lo que el JS: espera el POST y usa
`checkStataStatus.php` solo como señal de vida (`process_alive`).

---

## 13. El contrato de entidad para las 32 (v8.13a): cómo correrlo y cuánto tarda

**Qué es.** Con `global entidad "<nombre>"` el motor emite, además del flujo nacional (que no
cambia un byte), los productos de ESA entidad en `users/$id/<ABREV>/`: `sankey-{quintil,grupoedad,
sexo,rural,escol}.json` (§8.2), `ciclo-vida.json` (§8.2), `tasas-efectivas.json` (§4.7, v8.13a:
`TasasEfectivasEntidad.do` → `TasasEfectivasMicro`), más Población y PIB/Deflactor por entidad
(§1–2; el PIB solo si existe `master/PIBDeflactor<ABREV>.dta`). `05_scripts/pruebas/contrato-32.sh` hace lo
mismo para las 32 en una sola sesión y corre los gates por script.

**Cómo (una noche; en el worktree de publicación o en uno con `master/`, `raw/` y `users/ricardo/`):**
```bash
nohup bash 05_scripts/pruebas/contrato-32.sh --evidencia ~/CIEP_Simuladores/diag-v8.13a-<fecha> \
     --refs <carpeta con output.txt y sankey-*.json de la última release> > corrida.out 2>&1 &
```
Tiempos medidos (2026-10-19, StataNow 19.5, Mac, 1 procesador): SIM.do ≈ 32 min; `compuertas-entidad.do`
≈ 4 min; `contrato-32.do` ≈ 12 s por entidad (5 Sankeys con banda + ciclo + TE + Población) ≈ 6.5 min;
Python < 1 min. **Total ≈ 42–45 min.** Salida de las 32: ≈ 100 KB por entidad (7 JSON), 3.3 MB en total. Salida: `<evidencia>/contrato-32.md`
(paridad, aditividad del ciclo, consistencia de las TE, tabla de las 32), `compuertas-entidad.md`
(Sankeys: Σ32 = nacional, testigo NL, sellos), `contrato-32.tsv`, `entidades/<ABREV>.log`.
Tolerante a fallos: si una entidad truena en un paso, queda su rc en la tabla y sigue la siguiente.

**Bases precedentes (FLAG de #26, sigue abierto): se validan y se imprime la receta, no se fabrican.**

| Base | La exige | Si falta | Receta |
|---|---|---|---|
| `users/$id-v{2016,2018,2020,2022,2024}/aportaciones.dta` | la **banda ENIGH** de los Sankeys de entidad (`_SFsellos`, P4) | los 32 Sankeys salen **sin banda** (declarado en `contrato-32.tsv`: `banda = no`) y `compuertas-entidad.py` marca ✗ en "banda solo en la entidad de la corrida" | **Receta ejecutable (v8.14, DoD 1):** `bash 05_scripts/pruebas/prueba-maquina-virgen.sh --download --vintages "2016 2018 2020 2022 2024" --into "$PWD"` corre `05_scripts/datos/vintage-aportaciones.do` por vintage (SIM.do §0–§5 y §7 con `anioPE = aniovp = anioenigh = t`, calibración contemporánea sin los parámetros del Paquete, `bootstrap 1`), construye las cachés `master/<t>/` y baja de la Release los assets que falten; imprime el tiempo por vintage (**medido 2026-10-30:** 28–32 min por vintage sin cachés `master/<t>/`, 16 min con ellas, StataNow 19.5 SE a 1 procesador; con `nohup`, máximo tres a la vez, una invocación por vintage). `Salud` y `Pensiones` salen del PEF del año: hasta el 27-dic-2026 quedaban en cero, porque `GastoPC` pedía los ramos con minúsculas, y la banda del gasto solo cubría Educación, Transferencias e Inversión. Desde el 26-dic-2026 las bases traen `ingconpension`, el ingreso con el que se ordena la banda por quintil: una base sin esa variable sale de la banda por quintil con FLAG. **Desde v8.14b las cinco bases vigentes son las de la receta** (2026-10-30, motor v8.14) y viven en `-datos/users/ricardo-v<t>/` (los worktrees de corrida las clonan con `cp -c` junto con `raw/` y `master/`); las del 8-oct (`SimuladorCIEP-NL`, motor v8.8.1) quedan como histórico: mismos totales nacionales, participaciones de NL distintas en el segundo decimal (CHANGELOG v8.14.0, punto 17) |
| `05_scripts/pruebas/fixtures/statajson_entidad-nl.json` (testigo NL, **v8.14**: regenerado con el motor actual, post-v8.12.4) | el gate 3 de `compuertas-entidad.py` (15 celdas quintil×familia a 1e-12 y 90 celdas `dis<fam>nle<dec>` a 1e-13) | el gate queda "no verificable" (declarado) | lo escribe `compuertas-entidad.do` §2 en `<evidencia>/statajson_entidad-nl.json` (esquema `ciep.testigo.entidad-nl/v1`, con el commit y el año en `procedencia`); `contrato-32.sh` y `compuertas-entidad.sh` leen el fixture por default (`--statajson` lo sustituye). Se regenera solo con una corrección de datos declarada en el CHANGELOG, copiando el de la corrida de evidencia al fixture en el mismo PR. El testigo del sprint NL (2026-10-08, sha `ca453062…`) quedó obsoleto con v8.12.4 (reldif 6.6e-2) |
| `master/PIBDeflactor<ABREV>.dta` (las 32 desde v8.13a-2) | PIB/Deflactor por entidad (§2) y el «% del PIBE» de v8.13b | la entidad va `PIB sin base` en la tabla (y `contrato-32.py` §4b falla) | `05_scripts/datos/pibe-32.sh` (§13.1): `PIBDeflactor if entidad == "<nombre>", update` por entidad; BISE con token |

**Gates que corren por script y su estado:** paridad (sha256 de `output.txt` y 5 sankeys
nacionales vs `--refs`), aditividad de Sankeys (Σ32 = nacional, 1e-9) y del ciclo de vida (Σ32
`pct_nac` = `APORT*`, 0.0005), testigo NL, sellos (n < 100, top-1 > 25 %: solo se cuentan). Las
tasas efectivas no son aditivas: el reporte PROPONE el gate de consistencia (Σ32 montos = nacional
⇒ la tasa nacional es el promedio ponderado por base) y lo mide; **Ricardo decide si se vuelve gate**.

### 13.1 Las 32 bases de PIB/Deflactor (v8.13a-2): receta, tiempo y qué se lleva al VPS

**Receta (un comando, en un worktree con `master/`, `raw/` y `set_token.do`; `master/*.dta` es gitignored):**
```bash
nohup bash 05_scripts/datos/pibe-32.sh --evidencia ~/CIEP_Simuladores/diag-<fecha> > pibe-32.out 2>&1 &
# subconjunto: --entidades "NL Jal"   pausa entre entidades: --pausa 5 (s, default)   sin reintento: --sin-reintento
```
Hace, en orden: (1) compuerta de arranque (catálogo `SIMentidad` con 32, `set_token.do` presente y una
consulta BISE de prueba que responde, `master/PIBDeflactorNL.dta` existe; el token no se imprime ni se
escribe); (2) respalda las bases existentes en `<evidencia>/bases-previas/` (nunca las borra); (3) una
sesión de Stata recorre el catálogo e invoca por entidad la receta de siempre, sin tocarla
(`PIBDeflactor if entidad == "<nombre>", update`: PIBE 750453 + deflactor 753357 del BIE por área, ocupados
y desocupados ENOE 6200093954/6200093973 del BISE vía API con token, ITAEE 741177/741180, INPC estatal,
población CONAPO), con pausa, tolerante a fallos (rc por entidad en `pibe-32.tsv`, `entidades/<ABREV>.log`) y
**un reintento** de las que no queden frescas; (4) sellos: `master/PIBDeflactor<ABREV>.meta` y
`char _dta[sello_*]` dentro del `.dta` (`char list _dta[]`); (5) `pibe-32.md`: tabla de procedencia de las
32, diff de las bases previas (serie, último periodo, valores) y SHA-256/tamaño de los 32 archivos.
Sale con 0 solo si hay 32/32 bases frescas con sello.

**Tiempo medido (2026-10-19, StataNow 19.5, red doméstica):** ≈ 3 min 47 s en total. La primera entidad
tarda ≈ 7 s (baja las tablas BIE por área, una vez por sesión); las demás 1–3 s (BISE ×2 + INPC);
la pausa de 5 s entre entidades es el 70 % del tiempo.

**Fuentes vivas (D3a), solo para las bases de PIBE/deflactor de las 32** (el SCN nacional está congelado desde
v8.15b, §9): cada corrida de `pibe-32.sh` consulta a INEGI y no se congela. Lo que se declara es la fecha de
consulta de cada fuente (en el sello y en la tabla): es lo que distingue un vintage de otro. Las 32 se
regeneran juntas para que el vintage sea uniforme; si INEGI revisó algo, aparece en el diff de las bases previas.

**Al VPS:** los `.dta` van por la Fase 3b del deploy (son datos, no código). Para rescatarlos del worktree
de sesión al de publicación: `rsync -a master/PIBDeflactor*.{dta,meta} <worktree de publicación>/master/`.
**Los `.meta` viven junto a los `.dta` en `master/` (v8.14):** `generar-entidades.py meta` lee de
`master/PIBDeflactor<ABREV>.meta` (`base_generada`) el vintage del PIBE que publica `/entidades/<ABREV>`
(`--pibe-vintage` se retiró). En `-datos/master/` están los 32 del sello 2026-10-19; un worktree que clona
`master/` de `-datos` los trae; si faltan, `meta.json` lo declara («not declared in this run») y el PR debe decirlo.

---

## 14. El ritual de publicación: `05_scripts/publicar/ritual.sh` (desde 8.18a-1)

El ritual que v8.14.0–v8.15.2 corrieron a mano, un comando por mensaje, es un script con paradas: cada paso es gate del siguiente y, si falla, el script se detiene con la razón, la salida completa y el comando para reanudar. Corre en el **worktree de publicación** (`~/CIEP_Simuladores/SimuladorCIEP-datos`) y escribe la evidencia en `~/CIEP_Simuladores/diag-<v>-<fecha>/`. **No publica**: nunca llama a `publicar.sh <v>` sin `--check` o `--empaquetar-datos`, ni a `publicar-vps.sh`. Eso lo corre Ricardo cuando el script imprime «listo para publicar».

```bash
# tras el merge del PR (el hash COMPLETO, copiado literal: lección 2)
bash 05_scripts/publicar/ritual.sh v8.15.3 --hash <40 hex>
# reanudar donde paró (la evidencia es la diag-v8.15.3-* más reciente, aunque haya cambiado el día)
bash 05_scripts/publicar/ritual.sh v8.15.3 --desde web
# solo los gates finales sobre lo que ya está hecho (no recalcula nada; 10 s)
bash 05_scripts/publicar/ritual.sh v8.15.3 --desde check
```

| # | Paso | Qué hace | Gate | Evidencia |
|---|---|---|---|---|
| 1 | `merge` | **no fusiona**: `git fetch` y compara | `origin/master` = `--hash`; árbol limpio | `ritual.hash` |
| 2 | `baile` | `-datos` `fetch` + `checkout master` + `pull --ff-only` (**solo `-datos`**: el clon de Dropbox es intocable, firma CUAD-1-2 §C, 8.16b) | HEAD = hash; árbol limpio | — |
| 3 | `sim` | `05_scripts/pruebas/correr-sim.sh` (~33 min) | «end of do-file»; 0 `r(#);`; `commit.txt` = hash sin cambios locales; `gate-numeros` VERDE (ROJO solo con `--baseline-nuevo`, que exige `manifest.baseline` = `<v>` y que `[<v>]` del CHANGELOG lo declare) | `01-ritual/` |
| 4 | `web` | `prueba-web-batch.sh --root <clon>` y después, siempre, `prueba-web-batch.sh --root <clon> --regla-de-tres` (29-dic-2026) | N/N llaves, con N = las llaves de `output.txt` (no se fija en 47); y los diecinueve casos de la regla de tres y la tasa tope, del ISR y del IVA, corrieron y pasaron. Si la regla de tres falla, no hay versión | `02-test-web-batch/`, `02b-regla-de-tres/` |
| 5 | `c32` | `contrato-32.sh --evidencia c32 --refs 01-ritual` (~42 min) | PASÓ y 32 `meta.json` | `c32/` |
| 6 | `precache` | `Precache` suelto, solo si `users/<id>/cache/sello.txt` ≠ manifest (`data_updated`, `baseline`) | sello = manifest | `04-precache/` |
| 7 | `sidecar` | `publicar.sh <v> --empaquetar-datos` | `manifest-datos.json` con el commit del hash | `users/_sidecar/<v>/` |
| 8 | `release-commit` | verifica, no edita | `## [<v>]` sin `[Unreleased]` huérfano; manifest `version`/`release_tag`/`release_url_prefix`; `CITATION.cff` con `<v>` y `data_updated`. Si falta algo, aborta con la receta del PR corto | — |
| 9 | `tag` | `git tag -a <v> <hash> -m "<v> — <título del CHANGELOG>"` y push; pregunta en `/dev/tty` salvo `--si` | el tag local y el de `origin` apuntan al hash; si ya existía en otro commit, **no lo mueve** | — |
| 10 | `check` | `publicar.sh <v> --check` | exit 0 y «los N gates pasaron» (hoy 11/11; el Gate 8 avisa que la Release aún no existe) | — |
| 11 | `listo` | imprime «listo para publicar: `publicar.sh <v>` y `publicar-vps.sh <vN.M>`» (`vN.M` sale de la versión) | — | — |

- **Registro.** Cada paso anota inicio, fin, duración y resultado en `<evidencia>/ritual.log` y guarda su salida completa (sin filtrar, también en la terminal) en `ritual-<n>-<paso>.out`. Los resúmenes y la única pregunta, antes de empujar el tag, van a `/dev/tty` (a stderr si no hay terminal).
- **Opciones.** `--desde`/`--hasta` aceptan nombre o número de paso. `--root` apunta a otro clon de publicación (`--dropbox` desapareció en 8.16b: el ritual no toca Dropbox). `--evidencia` fija la carpeta. `--mensaje` sustituye el mensaje del tag. `--si` no pregunta antes del tag: lo usan las sesiones nocturnas sin terminal; sin `--si` y sin tty, el paso falla sin crear nada. `--baseline-nuevo` acepta `gate-numeros` ROJO solo si `manifest.baseline` = `<v>` y la entrada `[<v>]` del CHANGELOG lo declara.
- **Hash.** `merge`, `baile` y `tag` exigen `--hash` de 40 hex o el `ritual.hash` que dejó `merge`. Los demás pasos, sin ninguno de los dos, usan el HEAD del clon y lo dicen en la primera línea.
- **Candado.** `sim`, `web`, `c32` y `precache` no arrancan con otra corrida viva (mismo `pgrep` que el candado de `publicar.sh`). `sim` conserva una `01-ritual` previa como `01-ritual.previa-<hora>`.
- **Lo que no hace.** Fusionar, editar `master`, publicar, desplegar, decidir un baseline nuevo.
- **Probado (8.18a-1, sin Stata).** `--desde check` sobre la evidencia de v8.15.2 da 11/11 sin escribir nada en `-datos`. `merge`, `precache` (sello = manifest), `release-commit` y `tag` (idempotente: el tag ya existía) pasaron contra el estado real. `release-commit` y `tag` fallan como se espera para una versión sin release commit y sin tty. Los pasos `baile`, `sim`, `web`, `c32`, `sidecar` y la rama de `Precache` suelto no se ejercieron: la primera corrida real es la del siguiente release.

### 14.1 Lecciones del ritual (v8.14.0–v8.18.0)

Lo que mordió, en el orden en que importa. El script cubre 1–4, 8 y 15; las demás siguen siendo criterio:

1. **`-datos` al hash del merge antes de todo.** La corrida, el `--check` y el deploy salen del mismo commit; un `-datos` atrasado da un baseline viejo. (`baile`, `sim`)
2. **Tag al hash literal, nunca a una variable.** `git tag -a vX $H` con `$H` vacío tagea `HEAD` sin avisar: copia el hash a mano. (`ritual.sh` exige 40 hex y verifica el tag en `origin`)
3. **Un paso a la vez hasta `--check` verde.** Cada salida se lee antes del siguiente paso; el script se detiene en el primer rojo y no encadena nada después.
4. **`--refs` plano o `SankeySF/`.** `contrato-32.sh --refs` acepta los dos layouts (v8.15a); una referencia que falta dice «referencia ausente: <ruta>», no «difiere». `compuerta-numeros.sh` igual: sin archivos da NO EVALUABLE (exit 2), no «los números cambiaron».
5. **Minor = deployment nuevo (Gate 6) y tarda ~1 h** por la copia de `master/`. Se reserva el tiempo y no se interrumpe (§4b).
6. **No filtrar la salida de scripts interactivos.** Desde v8.15a la pregunta del cutover y la línea de rollback van a `/dev/tty`, pero la regla sigue: un `| grep` puede esconder cualquier otro aviso.
7. **Todo cambio en `output.do` exige `prueba-web-batch.sh` verde antes de cerrar la rama** (v8.15.1). v8.15.0 añadió la llave `CUADRATURA` con diez escalares que solo calcula `Households.do`; `compuerta-numeros.sh` (batch) quedó verde y nadie corrió el web: `publicar-vps.sh` v8.15 revirtió en la Fase 6 por `CuadYLPIB not found` r(111). Lo que `output.do` imprime lo tienen que producir los dos flujos; lo que es invariante al usuario se escribe como producto de `master/` (hoy `master/<anioenigh>/cuadratura.do`) y se entra a `MOTOR_LECTURAS_VPS` (§12).
8. **Release commit antes del tag, en el mismo PR del fix** (v8.15.1). El PR del hotfix lleva ya `CHANGELOG [vX.Y.Z]`, `manifest.json` (`version`, `release_tag`, `release_url_prefix`) y `CITATION.cff` (`publicar.sh --citation`); así el hash que se mergea es el que se tagea y `--check` no encuentra un manifest a medias. `baseline` no se toca en un patch que no mueve números. (`release-commit`)
9. **`gh pr merge --delete-branch` borra también el worktree local de la rama** (v8.15.2), carpeta incluida, con sus `raw/` y `master/` gitignored. Lo que haya que conservar de un worktree (un asset congelado, un `.dta` reconstruido) se copia a la carpeta diag **antes** del merge.
10. **Dos PR seguidos: el segundo queda `BEHIND`** (rama protegida estricta). `gh pr update-branch <n>`, esperar los checks y fusionar; nunca `--admin`. El hash del ritual es el del último merge.
11. **`publicar.sh vX.Y.Z` y `publicar-vps.sh vN.M` van en mensajes distintos**, nunca encadenados en un mismo comando ni en un mismo encargo nocturno. El ritual termina en «listo para publicar»; la Release y el endpoint salen de `publicar.sh`, y el deploy al VPS se lanza aparte, cuando lo anterior quedó verde.
12. **Entre los dos, el gate humano es `gh release view vX.Y.Z`**: la Release existe, apunta al tag, trae los assets del manifest y el cuerpo es el del CHANGELOG. Sin eso no se lanza `publicar-vps.sh` (que además corre su propio humo y su gate de navegador, §5–§6).
13. **Una corrida de `correr-sim.sh` por sesión, anunciada.** El motor completo corre una sola vez, al final, y se avisa antes de lanzarlo (~30 min de máquina; máximo tres en paralelo). La de `contrato-32.sh` (45 min) es propia del ritual de las 32 y no cuenta. Si hace falta una segunda corrida, se pregunta; no se improvisa.
14. **«Nada en caliente» es sobre la fuente, no sobre el año.** La política SCN (`CUAD-0.md` §4 bis) prohíbe leer INEGI durante la corrida; no prohíbe que el asset traiga años posteriores a `anioenigh` (2025 p1, etiquetado preliminar). El motor usa la serie congelada completa y las anclas se leen en `anioenigh`: cortar la serie en `anioenigh` movía el PIB 2027 −1.48 % (v8.15.2, CHANGELOG).
15. **Errores de Stata: `grep -c 'r([0-9][0-9]*);' wrap.log` = 0**, además de «end of do-file» al final. Ese patrón es la firma exacta de un error (`r(111);`); buscar «error» o «r(» da falsos positivos (`r(N)`, `r(mean)`, etiquetas). (`sim`)
16. **El clon de Dropbox es intocable** (firma CUAD-1-2 §C, 8.16b). La sesión trabaja en su worktree y en `-datos`; el `baile` solo mueve `-datos`. Lo que el clon de Dropbox tenga sin commit o en conflicto no se arregla desde una sesión ni desde un script. (`baile`)
17. **Los cuadros del log siguen el estándar §D de la firma CUAD-1-2** (8.16b): rótulo INEGI sin paréntesis, código y sector en columnas, notas al pie `^n` / `Nota n:` para todo comentario o parámetro, columnas de ancho fijo, separador de miles, gates debajo una línea cada uno (`_tabla_anclas.ado` v2). Un cuadro nuevo que no lo siga es un defecto de la sesión.
18. **Una versión que mueve el baseline trae sus fixtures en dos tiempos** (8.16b, decisión de Ricardo 2026-11-08). Los que no dependen de las bases de vintages (`output-default.txt`, `sankeys-default/`, los de NTA y el testigo NL `statajson_entidad-nl.json`) salen de la corrida de la sesión y entran en el mismo PR: así `gate-numeros` sale VERDE en el `sim` del ritual contra el baseline nuevo (`--baseline-nuevo` cubre el ROJO) y `c32` no tropieza con el testigo. Los de `/entidades` llevan la banda `bmin`/`bmax`, que solo existe donde están las 5 bases `users/<id>-v{2016…2024}/aportaciones.dta` (`-datos`, no el worktree): salen del paso `c32` del ritual, entran en un PR corto `fixtures/entidades-vX.Y.Z` y el ritual se reanuda con el hash nuevo. Por eso el ritual se lanza **`--hasta c32`** (completo etiquetaría vX.Y.Z sobre el hash del PR de código y el tag ya no se mueve); tras el merge del PR corto: `ritual.sh vX.Y.Z --hash <merge nuevo> --desde baile --hasta baile` (deja `-datos` en el hash nuevo) y `ritual.sh vX.Y.Z --hash <merge nuevo> --desde precache --si` (`precache` se salta solo si el sello del cache ya es el del manifest; `sidecar` y `check` exigen HEAD de `-datos` = hash). `correr-sim.sh` y `contrato-32.sh` abortan sin las 5 bases (antes seguían sin banda, en silencio; receta: `cp -Rc` desde `-datos`). (`sim`, `c32`)
19. **Un gate que compara contra texto redondeado se queda sin tolerancia** (8.16b): `contrato-32.py` §2 comparaba Σ32 `pct_nac` contra los `APORT*` de `output.txt` a `%8.3f` con tolerancia 0.0005, que es exactamente el error máximo de ese redondeo; cinco corridas en 0.000499 y la de 8.16b en 0.000501 sin que la aditividad cambiara. Desde v8.16.0 `PerfilDeVida.ado` (entonces `Simulador.ado`) escribe `users/<id>/aportaciones-nacional.json` (los mismos vectores sin redondear) y el gate lee ese archivo; `output.txt` no cambia. Regla: el comparando de un gate es el escalar, no el texto formateado. (`c32`)
20. **Una lista a mano de lo que viaja al VPS envejece en silencio; el manifiesto se deriva de lo que las páginas piden** (v8.17.1, 2026-11-08). La Fase 3b-ter de `publicar-vps.sh` embarcaba `users/ricardo/` → `users/ciepmx/` con `DEFAULT_MANIFEST` escrito a mano; v8.17.0 cambió el default de `/NTA` al v4 (`SankeyNTA/sankey-v4-economia.json`) y la lista no se tocó: el ritual (11/11), `prueba-sitio-nta.sh` y `prueba-sitio-seguridad.sh` estaban verdes porque prueban el sitio con sus propios archivos, no el layout del deployment, y el deploy habría dejado `/NTA` en 404 (tercera vez: v8.10 sitio sin css/js, v8.12 motor sin `manifest.json`, v8.17 el v4). Desde v8.17.1 la lista vive en un solo lugar, `05_scripts/datos/manifiesto-default.py`, que la deriva del código del sitio (qué endpoint pide cada página y a qué `users/ciepmx/<archivo>` cae cada endpoint) y la leen la Fase 3b-ter, el Gate 5-remoto y `humo-calcular.sh` (un GET por endpoint tras el swap, entidades solo NL; rojo → rollback). `prueba-manifiesto-default.sh` (CI) prueba que es derivación: una página que pide un corte más lo mete sola, una URL en un comentario no cuenta, un corte que el endpoint rechaza aborta. Regla: todo producto nuevo que una página pida se prueba contra el layout del deployment (`manifiesto-default.py --tsv` lo lista; `humo-calcular.sh http://localhost:8000` contra `php -S` del docroot con `users/ciepmx/` armado como la Fase 3b-ter), no solo contra el harness. Consecuencia declarada: lo que ninguna página pide deja de viajar (v2 y v1 del Sankey NTA, `nta-quinquenio-sexo.json`). (`publicar-vps.sh`) **Corolario (v8.18.1, 2026-11-09): todo cambio de las páginas de método (`plantilla-metodo.php`, `NTA/`, `entidades/`, y su reparto en cuerpos `_cuerpo-*.php`) corre también `05_scripts/pruebas/prueba-manifiesto-default.sh`, que NO es parte de los `test-sitio-*.sh`.** El PR #76 movió el cuerpo de `/NTA` a `NTA/_cuerpo-{en,es}.php` y `_entidad.php` dejó de declarar `$cortes = array(…)` en forma literal: los cinco `test-sitio-*` y `verify_sitio_autocontenido` pasaron en local y el CI de seguridad falló porque `manifiesto-default.py` dejó de ver `nta-identidad.txt` (el ritual y el sidecar lo habrían empaquetado sin el archivo que `/NTA` pide). Ahora la derivación lee también los cuerpos; si una página reparte lo que pide en otros archivos, hay que enseñárselo a `manifiesto-default.py` y a la copia mínima de su test. Antes de abrir el PR de una página de método: `for t in prueba-manifiesto-default prueba-humo-calcular prueba-sitio-seguridad prueba-sitio-nta prueba-sitio-entidades prueba-sitio-metodo verificar-sitio-autocontenido; do bash 05_scripts/pruebas/$t.sh; done` (el workflow `gates-sin-stata.yml` es la lista autoritativa).

21. **El log se lee en 110 columnas y toda impresión pasa por `_log.ado`** (sesión log-legible, 2026-11-09; §15). El `wrap.log` de v8.17.1 tenía 2,743 líneas de más de 110 columnas y 463 continuaciones «>»: la mitad eran el eco de `SIM.do` (comentarios de 150 columnas, matrices con `///`) y la otra mitad cuadros de 130-180 columnas, regresiones volcadas y los JSON de los Sankeys. Desde esta sesión `correr-sim.sh` corre `SIM_run.do` con `run` (sin eco), `SIM.do` imprime el cuadro de parámetros firmados (§0.9) y `prueba-log-ancho.sh` es gate de `correr-sim.sh`: ninguna línea > 110, ningún «> » (exentas solo las 47 llaves del contrato `output.txt`).

22. **`--desde <paso> --hash <nuevo>` no hace `baile`: `-datos` tiene que estar en el hash antes** (ritual v8.17.2, 2026-11-09). Tras el merge del PR corto de fixtures, el ritual relanzado `--desde c32 --hash <nuevo>` corrió `c32` sobre el `-datos` viejo (testigo NL anterior) porque solo `sidecar` y `check` exigían HEAD = hash. Desde 8.18 `ritual.sh` verifica HEAD = `--hash` al entrar a **cada** paso salvo `merge` y `baile` (`exige_head`): si `-datos` está atrasado, para con la receta (`git pull --ff-only` o el paso `baile`). (`sim`, `web`, `c32`, `precache`, `sidecar`, `release-commit`, `tag`, `check`, `listo`)

23. **El «rollback manual» que imprime `publicar-vps.sh` en un redeploy dentro del mismo minor apunta al mismo deployment** (v8.17 → v8.17, 2026-11-08). El symlink `current` ya apuntaba a `v8.17` y el deploy rehizo ese mismo directorio: `ln -sfn … v8.17 current` no deshace nada. En ese caso el rollback real es el respaldo de la fase previa (Fase 0 `respaldar-vps.sh`: config Apache; y lo que la Fase 2 sobrescribió solo se recupera volviendo a publicar la Release anterior con `publicar-vps.sh`). Desde 8.18 el mensaje final lo dice cuando `PREVIOUS_DEPLOYMENT` = deployment desplegado, en vez de imprimir un `ln -sfn` inútil. (`publicar-vps.sh`)

**Regla de gobernanza explícita (8.18): todo cambio al repo entra por PR, también los documentos.** La rama protegida ya lo impone (`versionado-y-git.md` §2.1); los prompts de sesión no vuelven a pedir «commit sobre master» y el release commit viaja en el PR de la versión (lección 8).

### Anexo 14.A — el ritual a mano (lo que `ritual.sh` automatiza)

Para depurar un paso o si el script no está disponible en el clon (versiones anteriores a 8.18a-1): merge del PR → `-datos` al hash del merge (`git checkout master && git pull --ff-only`; el clon de Dropbox no se toca: firma §C) → `bash 05_scripts/pruebas/correr-sim.sh <-datos> diag-vX.Y.Z-<fecha>/01-ritual` (`compuerta-numeros.sh` VERDE si no cambian números; `grep -c 'r([0-9][0-9]*);' wrap.log` = 0; `commit.txt` = hash) → **`prueba-web-batch.sh --root -datos`** (N/N llaves, web = batch byte a byte) → `contrato-32.sh --evidencia <diag>/c32 --refs <diag>/01-ritual` → PASÓ → `Precache` suelto solo si el sello difiere del manifest → `publicar.sh vX.Y.Z --empaquetar-datos` → release commit verificado (CHANGELOG, manifest, CITATION) → `git tag -a vX.Y.Z <hash literal>` + `git push origin vX.Y.Z` → `publicar.sh vX.Y.Z --check` → 11/11 → «listo para publicar» (lo que sigue, `publicar.sh` y `publicar-vps.sh`, lo corre Ricardo).

---

## 15. Cómo leer el log (sesión log-legible, 2026-11-09)

El `wrap.log` de `correr-sim.sh` se lee en una terminal de 110 columnas con fuente normal: nada se corta ni se parte. Lo que el motor
imprime pasa por `_log.ado`; lo que no cabe en una línea no es log, es documentación (memos CUAD-*, `/metodo`, headers de los módulos).

**Jerarquía.** `══ Módulo · qué es ══` por programa (Población, PIB y deflactor, SCN, Expenditure, Households, NTA, PerfilesSim, LIF,
TasasEfectivas, PEF, Precache, GastoPC, SHRFSP, PerfilDeVida por variable, FiscalGap, SankeySF); `── §n  Sección · documento ──` dentro del
módulo (numerada como `SIM.do`: `3.2.4` = sección 3.2 de `SIM.do`, paso 4 de Households); nada para subsección (solo el número).

**Cuadros.** Una unidad por cuadro, declarada a la derecha del título: «MXN 2024, miles de millones» (`%13.3fc`), «% del PIB 2024»
(`%7.3f`), factores `%7.4f`, conteos `%13.0fc`. Nunca MXN completos. Rótulo = nombre INEGI sin paréntesis; código y sector en columnas
propias; todo comentario o parámetro es nota `^n` / `Nota n:` debajo (las notas se envuelven con sangría). Los gates van al pie, una
línea cada uno: `GATE  texto ………  a  vs  b   reldif d   OK|ROJO` (valores en miles de millones; `reldif` es la prueba al peso).

**Avisos.** Una línea, prefijo fijo de 10 caracteres y referencia al documento: `FLAG 27   … → CUAD-1 §8`, `SELLO ROJO …`, `IMPORTANTE …`,
`UPDATE …`, `Nota …`, `SUPUESTO …`, `GATE …`, `Salida …` (archivo escrito), `MODELO …` (una línea por regresión: N, pseudo-R², dónde está la
tabla completa: `master/<año>/formal_*.ster`), `Tiempo …`.

**Mapa § del log ↔ documento.**

| Dónde en el log | Qué cuadro | Documento |
|---|---|---|
| `SIM.do` §0.9 | Parámetro · Valor · Firmado · Documento · Lo lee (FLAG si valor ≠ firmado) | CUAD-0 §4.0, CUAD-1 §4.0, CUAD-2 §4; header §4 «Decisiones» de Households, Expenditure y NTA |
| SCN | Cuentas A–G; celdas CSI del sector hogares; celdas CSI por sector del Sankey v4 | CUAD-0 §4 bis; CUAD-2 §6.4 |
| Expenditure | Anclas del consumo BIE por finalidad y P.3 S.14; IVA y IEPS micro vs macro | CUAD-1 §4.0, §8 bis, fichas 5-6 |
| Households 3.2.0–3.2.2 | ENIGH crudos vs SCN; contribuciones; ingreso bruto salarial | CUAD-0 §3-§4 |
| Households 3.2.3 | Probits de formalidad (una línea por modelo), ITAN por rango, ISR vs LIF | CUAD-1 §4, §8, §8 ter |
| Households 3.2.4 | Anclas S.14, Tabla 1 firmada, y filas de sector de la identidad del PIB | CUAD-0 §5 (CUADRATURA de `output.txt`) |
| Households 3.2.9 | Gates de Yl y Yk contra las celdas S.14 | CUAD-0 §5 |
| NTA | Anclas al SCN; gates de Cuadratura II; Sankeys v2/v3/v4 y panel (una línea por gate) | CUAD-1 §7, CUAD-2 §6-§7; `nta-identidad.txt` (cuadros 1-5 a 110 columnas) |
| PerfilDeVida | por variable: resumen (monto, contribuyentes, per cápita) y un cuadro por decil con EE | `PerfilDeVida.ado` header |
| LIF, PEF, GastoPC, SHRFSP, FiscalGap, TasasEfectivas | sus cuadros, misma forma | runbook §9; `/metodo` |

**Regla de gobernanza.** Toda impresión nueva del motor pasa por `_log` (`modulo`, `seccion`, `linea`, `aviso`, `gate`, `modelo`, `tiempo`,
`cuadro`, `anclas`); un `noisily di` nuevo es un defecto de revisión. `05_scripts/pruebas/prueba-log-ancho.sh <wrap.log>` lo mide (gate de
`correr-sim.sh`); `05_scripts/pruebas/verificar-solo-display.py` verifica que un cambio al log no toque una línea de cálculo. Las 47 llaves del
contrato web (`INCD`, `APORT*`, `PROY*`, `GASTOS`…) son la única excepción al ancho: su forma la fija `cargaDefault.php` y la vigila
`compuerta-numeros.sh`. Los JSON de los Sankeys (`SankeySumSim`, `SankeySumLoop`) se escriben con `file write` (hasta v8.17.1 nacían de un log propio
con `noisily di`, que en batch volcaba el JSON al log con «>»: `log off` no pausa el log batch); los bytes del JSON son los mismos.
Stata lee los do-files por tramos: no se edita un `.do`/`.ado` mientras una corrida del mismo árbol lo está ejecutando (una
edición a medias produjo un `_log cug` y un «' invalid name» irreproducibles en los humos de esta sesión).

---

## 16. Cómo se genera y verifica `/metodo` (sesión 8.18, v8.18.0)

`/metodo` es la sección del método del sitio: el índice, el capítulo 0 (requerimientos para replicar) y un capítulo por módulo del motor, en el orden en que `SIM.do` los invoca, con las diez secciones de `02_documentacion/_para-el-generador/metodo/plantilla-capitulo.md`. **Nada de la sección se redacta en el sitio: se genera del repo.** `05_scripts/publicar/metodo.py` lee el header de cada módulo (secciones «§N Título»), `SIM.do` §0.8–§0.8c, los memos `CUAD-*.md`, `scn-celdas.md`, `scn-cuentas.csv`, `manifest.json`, `itan-catalogo.json`, los fixtures `nta-identidad.txt` y `gate-numeros.txt` (resultado de la última corrida completa, con su commit), `manifiesto-default.py --tsv` y el código de cada módulo (secciones numeradas, `ensure_asset`/`use master/`, `save`/`file open`/`SankeySumSim`), y emite `04_1_simuladorfiscal.ciep.mx/metodo/metodo.json` más un cascarón PHP por página; `js/metodo-capitulo.js` pinta todo desde el JSON (cero literales de 4+ dígitos en PHP/JS, la regla de `/NTA`). La sección 10 de cada capítulo dice de qué archivo y qué líneas salió cada sección.

```bash
python3 -I 05_scripts/publicar/metodo.py            # regenera metodo.json y las páginas (escribe en el repo)
python3 -I 05_scripts/publicar/metodo.py --check    # regenera a un temporal y exige bytes idénticos (exit 1 si difiere)
python3 -I 05_scripts/publicar/metodo.py --reporte  # capítulos, sello, secciones vacías y FLAGs, sin escribir
bash 05_scripts/pruebas/prueba-sitio-metodo.sh       # el gate completo: --check, php -l, HTTP, cero literales, Chrome headless
```

- **Sello de un capítulo:** rojo si le falta una sección obligatoria del header (§1 Propósito, §3 Procedimiento, §6 Salidas, §9 Específico de México; FLAG «header incompleto: §n»); si no, el peor sello declarado en sus entradas (§2) y anclas (§5); «sin sello» si ninguna fila lo declara. Una sección que no está en ningún documento se publica vacía con su FLAG: no se inventa texto.
- **Regla de gobernanza: todo header nuevo pasa por el generador.** Quien toque el header de un módulo, un memo CUAD, `cap0-requerimientos.md`, `plantilla-capitulo.md`, `fuentes/README.md`, `scn-celdas.md`, `manifest.json` o los fixtures regenera (`metodo.py`) y commitea `metodo/` en el mismo PR; el check de CI `/metodo: capítulos generados del repo = publicados` falla si lo commiteado no es lo que el repo genera. Las secciones del header se marcan «§N Título» (o «N. Título») al inicio de la línea de comentario; las tablas van como filas `| … |` (continuación con la primera celda vacía); `(procedencia: …)` en la línea del título alimenta §10.
- **Deploy:** `/metodo`, `/metodo/cap0` y `/metodo/Households` están en `SITE_SMOKE_ASSETS` de `publicar-vps.sh` (esqueleto, Gate 7 y Fase 6) y `humo-calcular.sh` hace un GET por página de `metodo.json` tras el swap (índice, cap0, los capítulos y el propio JSON): rojo → rollback. `/metodo` no lee `users/ciepmx/`, así que no entra al manifiesto derivado de `manifiesto-default.py`; sus páginas son archivos del docroot y viajan en la Fase 2.
- **Explicación para personas:** un capítulo listado en `PERSONAS` de `metodo.py` abre con su texto de `02_documentacion/1_como-calcula/` y deja lo técnico plegado debajo. Quien edite ese texto regenera y completa `traduccion-en.json`, como con cualquier header.
- **Capítulos `NTA` y `Entidades`:** enlazan a `/NTA` y `/entidades` como sus salidas; no las sustituyen.

## 17. El preview del sitio: ver un PR antes de publicarlo

`https://simuladorfiscal.ciep.mx:8443/` enseña un cambio del sitio con contraseña, sin tocar la versión publicada.

- **Cómo se usa:** se le pone la etiqueta `preview` al PR. GitHub sube el sitio de ese PR (`.github/workflows/preview.yml`) y
  lo vuelve a subir con cada commit. Hay una sola liga: enseña el último PR etiquetado que se actualizó, y la franja morada
  de abajo dice cuál es.
- **Qué no hace:** publicar. Aprobar sigue siendo fusionar el PR y desplegar con `publicar-vps.sh`.
- **Qué datos enseña:** los de producción (`/SIM/OUT/current/users`). Sirve para textos, diseño y páginas; un cambio del motor
  no se ve aquí. «Calcular» está apagado desde Apache.
- **Preparación, una vez:** `bash 05_scripts/publicar/vps/preparar-preview.sh`, desde la terminal de la Mac. Lo corre Ricardo.
  Repetirlo cambia la contraseña y la llave.
- **Límites de la llave:** solo recibe archivos en `/var/www/preview`; no ejecuta comandos ni lee.
- **Riesgo que queda:** el PHP del preview corre en el mismo servidor y con el mismo usuario de Apache que producción. Quien
  pueda etiquetar un PR en el repositorio puede ejecutar PHP ahí. La etiqueta solo se le pone a un PR ya leído.
- **Para apagarlo:** `sudo a2dissite preview-simulador && sudo systemctl reload apache2`.

## 18. El publicador: «publica vX.Y.Z» sin teclear comandos

Cuando Ricardo escribe «publica vX.Y.Z», la versión se publica y se despliega sin que él copie comandos.
Lo ejecuta `05_scripts/publicar/publicador.sh`, un guion fijo que corre en la MacBook Pro. No es un agente y no decide nada.

- **Cuándo se usa:** con el ritual terminado en «listo para publicar» (§14) y la etiqueta ya en GitHub.
- **Cómo corre:**
  1. Claude deja en `fila devin/publicar/SOLICITUD.md` la orden, la versión y el commit de `master`.
  2. El publicador revisa sin tocar producción: repositorio limpio y en ese commit, etiqueta, `manifest.json`,
     revisiones de GitHub en verde, `publicar.sh --check` y `publicar-vps.sh --dry-run`.
  3. Con todo en verde le manda a Ricardo un código por correo. Vence en 30 minutos, sirve una vez y admite tres intentos.
  4. Ricardo da el código en el chat y Claude lo deja en `fila devin/publicar/CODIGO.txt`.
  5. El publicador corre `publicar.sh` y `publicar-vps.sh --force`, comprueba que el sitio reporte la versión y el commit, y
     deja `REPORTE_…md` en esa carpeta. `ESTADO.md` dice en qué va.
- **Un rojo detiene todo.** No reintenta ni se salta pasos. Si el despliegue falla, `publicar-vps.sh` regresa solo a la
  versión anterior, como siempre.
- **Orden `ensayo`:** hace todo, código incluido, menos publicar y desplegar. Sirve para probar la instalación.
- **Orden `prepara`:** deja la versión en «listo para publicar». Corre `ritual.sh` (§14) sobre el commit de `master` que ya
  trae la versión en `manifest.json`: primero `merge` y `baile`, y después el resto, con `--si`. Exige revisiones de GitHub en
  verde y que la etiqueta todavía no exista. No pide código, porque no publica: solo ejecuta lo que `master` ya declara. Campos
  opcionales: `Desde:` y `Hasta:` (un paso de `ritual.sh`), `Base nueva: sí` y `Mensaje:`. Una versión que cambia las cifras se
  prepara en dos solicitudes, con el PR de fixtures en medio (§14.1, lección 18).
- **Qué protege el código:** quien pueda escribir en la carpeta de la fila no puede publicar sin el correo de Ricardo.
  El código no se escribe en Dropbox ni en las bitácoras. Claude no lo busca en el correo: lo da Ricardo.
- **Instalación, una vez:** `bash 05_scripts/publicar/instalar-publicador.sh`, desde `SimuladorCIEP-datos`. Lo corre Ricardo.
  Pide una contraseña de aplicación para enviar el correo y la guarda en el Llavero de la Mac. Lo instalado es una copia:
  un cambio del guion en el repositorio no surte efecto hasta volver a instalar.
- **Qué no hace:** fusionar un PR, escribir el cambio de versión ni regresar a una versión anterior por orden.
- **Para detenerlo:** el archivo `ALTO` en la fila, salvo durante un despliegue ya iniciado. Para apagarlo:
  `launchctl bootout gui/$(id -u)/mx.ciep.publicador`.
- **Prueba:** `bash 05_scripts/pruebas/prueba-publicador.sh`, con dobles; corre en cada PR.

## Gotchas de deploy (los que ya mordieron)

| Gotcha | Regla |
|---|---|
| Interrumpir `publicar-vps.sh` a media fase | NUNCA — deja permisos sin normalizar (403). Si pasó: re-correr completo (idempotente). |
| `rsync --delete` no borra excluidos | La limpieza de material retirado del árbol es manual en el VPS. |
| Material fuente en el árbol deployable | El árbol del sitio contiene SOLO el sitio; fuentes/archivo viven fuera (lección legacy/, v1.41). |
| Logs de sesión del VPS | Los borra un cron nocturno — diagnóstico comparativo el mismo día, o reconstruir desde git. |
| Todo lo creado post-normalización | Nace ilegible para Apache: chmod explícito siempre. |
| SSH Cloudways | Whitelist por IPv4 — ver §3. |
| Mtime del default | Si el gate de frescura aborta: correr SIM.do completo primero (no tocar el mtime a mano). |
| `global update` en Stata 17 | No descarga de la SHCP (r(603)); la regeneración exige StataNow 19.5. |
| Release creada a mano desde el tag (sin assets) | NUNCA: el manifest ya apunta a ella y `ensure_asset` da 404 en toda máquina sin `raw/`. Siempre `publicar.sh vX.Y.Z`; si ya pasó, `publicar.sh vX.Y.Z --solo-assets` (incidente v8.6.1/v8.7.0/v8.7.1, 2026-10-05). |
| Deploy desde un worktree o clon con el docroot incompleto | El sitio vive en git (v8.11a): un checkout fresco trae el `04_1` completo. Si el Gate 7 aborta, se restaura con `git checkout -- 04_1_simuladorfiscal.ciep.mx`, **nunca** copiando de Dropbox a mano (deploy v8.10, 2026-10-16: sitio sin css/js/plugins con health check verde). |
| Deployment vN.M con código de otra versión | El Gate 6 aborta si `manifest.version` no es vN.M.x (deploy v8.8 que shipeó v8.7.2). Si el código es el correcto, el deployment pedido está mal, no al revés. |
| `.git/info/exclude` o gitignore global con reglas sobre `04_1/` | Ocultan fantasmas a `git status` solo en esa máquina. Bórralas: el `.gitignore` versionado es la única fuente de reglas (el Gate 7 las ignora a propósito con `--exclude-per-directory=.gitignore`). |
