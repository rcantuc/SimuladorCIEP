// prueba-sitio-metodo.js <urlBase> <metodo.json> — /metodo con Chrome headless (puppeteer-core), 8.18.
// Abre el índice, el capítulo 0 y cada capítulo; espera a que js/metodo-capitulo.js termine (data-metodo-estado="ok") y comprueba:
//   - índice (es y en): cada <span data-metodo> se llenó (ninguno «—»); rótulos de columna y leyenda; una fila de grupo por sección
//     y una fila por capítulo con su nombre llano, módulo con liga y conteos del JSON (cero = «—», FLAGs en el title); sello y su
//     nota solo con MOSTRAR_SELLO = true; a 360 px la página no desborda; enlace al cap0;
//   - capítulo: la cabecera (dl.metodo-meta) y las diez secciones de la plantilla en orden; cada sección no vacía en el JSON trae
//     al menos una tabla o un párrafo y cada vacía su aviso con el FLAG; el sello de la cabecera es el del JSON;
//   - capítulo con explicación para personas (c.personas): abre con ella, el título es el suyo y la cabecera y las diez secciones
//     quedan dentro de un <details> cerrado; en inglés se pinta traducida. Sin ella, las diez secciones siguen a la vista;
//   - capítulo 0: tantas secciones como el JSON más la bibliografía; en la tabla de requerimientos la columna «Otro país» está vacía;
//   - cero errores de JS (pageerror / console.error) en todas las páginas;
//   - todo enlace interno (href que empieza con «/») de esas páginas responde 200 (una petición por URL distinta);
//   - inglés (8.19): /metodo/?lang=en, cap0 y el primer capítulo pintan desde metodo-en.json con html lang=en y enlaces ?lang=en.
// Salida: 0 todo verde; 1 algún aserto falló. Imprime una línea por aserto.
const fs = require('fs');
const http = require('http');
const puppeteer = require('puppeteer-core');
const [urlBase, rutaJson] = process.argv.slice(2);
const CHROME = process.env.CHROME_PATH || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
let fallos = 0;
const ok = (cond, msg) => { console.log((cond ? 'OK     ' : 'FALLO  ') + msg); if (!cond) fallos++; };
const d = JSON.parse(fs.readFileSync(rutaJson, 'utf8'));

const mostrarSello = /var MOSTRAR_SELLO = true;/.test(fs.readFileSync(require('path').join(__dirname, '../../04_1_simuladorfiscal.ciep.mx/js/metodo-capitulo.js'), 'utf8'));
const MODULOS = ['Poblacion', 'PIBDeflactor', 'SCN', 'Expenditure', 'Households', 'NTA', 'PerfilesSim', 'LIF', 'ISR_Mod', 'IVA_Mod', 'TasasEfectivas', 'PEF', 'Precache', 'GastoPC', 'SHRFSP', 'Simulador', 'FiscalGap', 'SankeySF', 'Entidades', 'output'];
const INDICE = {
  es: {
    cols: ['Capítulo', 'Fuentes de datos', 'Totales oficiales', 'Decisiones de método', 'Archivos que produce', 'Comprobaciones', 'Pendientes'], sello: 'Sello',
    nombres: ['Población', 'PIB y precios', 'Cuentas nacionales', 'Consumo de los hogares', 'Ingreso de los hogares', 'Cuentas por edad', 'Perfiles por edad', 'Ley de Ingresos', 'Impuesto sobre la renta', 'IVA', 'Tasas efectivas', 'Presupuesto de Egresos', 'Cálculo previo', 'Gasto por persona', 'Deuda pública', 'Aportaciones por edad', 'Brecha fiscal', 'Diagrama del sistema fiscal', 'Entidades federativas', 'Salida al sitio'],
    grupos: ['Demografía', 'Economía', 'Hogares', 'Ingresos públicos', 'Gasto público', 'Deuda', 'Ciclo de vida fiscal'],
  },
  en: {
    cols: ['Chapter', 'Data sources', 'Official totals', 'Method decisions', 'Files produced', 'Checks', 'Open items'], sello: 'Seal',
    nombres: ['Population', 'GDP and prices', 'National accounts', 'Household consumption', 'Household income', 'Accounts by age', 'Age profiles', 'Revenue Law', 'Income tax', 'VAT', 'Effective rates', 'Expenditure Budget', 'Precomputation', 'Spending per person', 'Public debt', 'Contributions by age', 'Fiscal gap', 'Fiscal system diagram', 'States', 'Site output'],
    grupos: ['Demographics', 'Economy', 'Households', 'Public revenue', 'Public spending', 'Debt', 'Fiscal life cycle'],
  },
};

async function revisaIndice(page, lang) {
  const x = INDICE[lang];
  const cols = mostrarSello ? [x.cols[0], x.sello, ...x.cols.slice(1)] : x.cols;
  const r = await page.evaluate(() => {
    const t = document.querySelector('table.metodo-indice');
    return {
      cols: [...t.querySelectorAll('thead th')].map(th => th.textContent),
      filas: [...t.querySelectorAll('tbody tr')].map(tr => ({
        cap: tr.getAttribute('data-capitulo'), grupo: tr.getAttribute('data-grupo'), texto: tr.textContent,
        nombre: (tr.querySelector('.metodo-cap-nombre') || {}).textContent || '',
        liga: (tr.querySelector('a') || { textContent: '' }).textContent,
        sello: tr.querySelector('.metodo-sello') ? tr.querySelector('.metodo-sello').getAttribute('data-sello') : '',
        cifras: [...tr.querySelectorAll('td.metodo-cifra')].map(td => td.textContent),
        title: tr.lastElementChild.getAttribute('title') || '',
      })),
      leyenda: [...document.querySelectorAll('.metodo-leyenda b')].map(b => b.textContent),
      sellos: document.querySelectorAll('#metodo-contenido .metodo-sello').length,
      nota: document.querySelectorAll('.metodo-nota-indice').length,
      capitulos: window.metodoData.capitulos,
    };
  });
  const tag = 'índice ' + lang + ': ';
  ok(JSON.stringify(r.cols) === JSON.stringify(cols), tag + 'columnas ' + r.cols.join(' | '));
  ok(JSON.stringify(r.leyenda) === JSON.stringify(x.cols.slice(1).map(c => c + '.')), tag + 'leyenda de las ' + r.leyenda.length + ' columnas numéricas');
  const filas = r.filas.filter(f => f.cap);
  ok(filas.length === d.capitulos.length && filas.every((f, i) => f.cap === d.capitulos[i].modulo), tag + filas.length + ' filas = ' + d.capitulos.length + ' capítulos, en el orden de SIM.do');
  const mal = filas.filter((f, i) => {
    const c = r.capitulos[i], k = MODULOS.indexOf(c.modulo);
    const cifras = [...['entradas', 'anclas', 'decisiones', 'salidas', 'identidades'].map(n => c.conteos[n]), c.flags.length].map(n => n ? String(n) : '—');
    return f.nombre !== (k < 0 ? '' : x.nombres[k]) || f.liga !== c.modulo || JSON.stringify(f.cifras) !== JSON.stringify(cifras) || f.title !== c.flags.join('; ') || f.sello !== (mostrarSello ? c.sello : '');
  });
  ok(mal.length === 0, tag + 'nombre llano, liga, conteos, title y sello de cada fila = JSON' + (mal.length ? ' (mal: ' + mal.map(f => f.cap).join(', ') + ')' : ''));
  const esperado = [], vistos = [];
  r.capitulos.forEach(c => {
    const n = parseInt(c.sim_seccion, 10);
    if (!vistos.includes(n)) { vistos.push(n); esperado.push('G:' + x.grupos[n - 1]); }
    esperado.push(c.modulo);
  });
  const real = r.filas.slice(1).map(f => f.grupo ? 'G:' + f.texto : f.cap);
  ok(JSON.stringify(real) === JSON.stringify(esperado), tag + vistos.length + ' filas de grupo, cada una antes de sus capítulos');
  ok(mostrarSello ? r.nota === 1 && r.sellos > 0 : r.nota === 0 && r.sellos === 0, tag + 'columna y nota de sellos ' + (mostrarSello ? 'visibles' : 'ocultas') + ' (MOSTRAR_SELLO)');
  const original = page.viewport();
  await page.setViewport({ width: 360, height: 800 });
  const ancho = await page.evaluate(() => ({
    pagina: document.documentElement.scrollWidth,
    caja: document.querySelector('.metodo-indice-caja').getBoundingClientRect().right,
    tecnico: getComputedStyle(document.querySelector('.metodo-cap-tecnico')).display,
  }));
  await page.setViewport(original);
  ok(ancho.pagina <= 360 && ancho.caja <= 360 && ancho.tecnico === 'block', tag + 'a 360 px no desborda (página ' + ancho.pagina + ' px) y el nombre técnico baja de renglón');
}

function get(url) {
  return new Promise(resolve => {
    const req = http.get(url, res => {
      if ((res.statusCode === 301 || res.statusCode === 302) && res.headers.location) {
        res.resume();
        const dest = res.headers.location.startsWith('http') ? res.headers.location : urlBase + res.headers.location;
        return get(dest).then(resolve);
      }
      res.resume();
      resolve(res.statusCode);
    });
    req.on('error', () => resolve(0));
    req.setTimeout(20 * 1e3, () => { req.destroy(); resolve(0); });
  });
}

(async () => {
  const browser = await puppeteer.launch({ executablePath: CHROME, headless: 'new', args: ['--no-sandbox', '--disable-gpu'] });
  const enlaces = new Set();
  let erroresJs = [];
  async function abre(ruta) {
    const page = await browser.newPage();
    page.on('pageerror', e => erroresJs.push(ruta + ': ' + e.message));
    page.on('console', m => { if (m.type() === 'error') erroresJs.push(ruta + ': console ' + m.text()); });
    await page.goto(urlBase + ruta, { waitUntil: 'networkidle0' });
    let estado = '';
    try {
      await page.waitForFunction(() => { const c = document.getElementById('metodo-contenido'); return c && c.getAttribute('data-metodo-estado') !== 'cargando'; }, { timeout: 30 * 1e3 });
      estado = await page.$eval('#metodo-contenido', c => c.getAttribute('data-metodo-estado'));
    } catch (e) { estado = 'timeout'; }
    ok(estado === 'ok', ruta + ' pinta desde metodo.json (estado ' + estado + ')');
    (await page.$$eval('a[href^="/"]', as => as.map(a => a.getAttribute('href')))).forEach(h => enlaces.add(h.split('#')[0]));
    return page;
  }

  // índice
  let page = await abre('/metodo/');
  const vacios = await page.$$eval('[data-metodo]', ss => ss.filter(s => s.textContent === '—' || s.textContent === '').map(s => s.getAttribute('data-metodo')));
  ok(vacios.length === 0, 'índice: todos los <span data-metodo> se llenaron' + (vacios.length ? ' (vacíos: ' + vacios.join(', ') + ')' : ''));
  await revisaIndice(page, 'es');
  ok(await page.$('a[href="/metodo/cap0/"]') !== null, 'índice: enlace al capítulo 0');
  await page.close();

  // capítulo 0
  page = await abre('/metodo/cap0/');
  const nSec0 = await page.$$eval('section.metodo-seccion', s => s.length);
  ok(nSec0 === d.cap0.secciones.length + 1, 'cap0: ' + nSec0 + ' secciones = ' + d.cap0.secciones.length + ' del documento + bibliografía');
  const otroPais = await page.$$eval('td[data-col="Otro país"]', tds => ({ n: tds.length, llenas: tds.filter(t => t.textContent.trim() !== '').length }));
  ok(otroPais.n > 0 && otroPais.llenas === 0, 'cap0: la columna «Otro país» existe (' + otroPais.n + ' celdas) y va vacía (' + otroPais.llenas + ' llenas)');
  await page.close();

  // capítulos
  for (const c of d.capitulos) {
    const ruta = '/metodo/' + c.modulo + '/';
    page = await abre(ruta);
    const meta = await page.$eval('dl.metodo-meta', dl => dl ? dl.querySelectorAll('dt').length : 0).catch(() => 0);
    const selloPag = await page.$eval('dl.metodo-meta .metodo-sello', s => s.getAttribute('data-sello')).catch(() => '');
    const secs = await page.$$eval('section[data-metodo-seccion]', ss => ss.map(s => ({ n: s.getAttribute('data-metodo-seccion'), vacia: s.getAttribute('data-metodo-vacia'), tablas: s.querySelectorAll('table').length, parrafos: s.querySelectorAll('p.metodo-parrafo').length, aviso: (s.querySelector('p.metodo-vacio') || { textContent: '' }).textContent })));
    const ordenOk = secs.length === 10 && secs.every((s, i) => s.n === String(i + 1));
    let contenidoOk = true;
    secs.forEach(s => {
      const j = c.secciones[s.n];
      if (!j) { contenidoOk = false; return; }
      if (j.vacia) { if (!(s.aviso && (!j.flag || s.aviso.indexOf(j.flag) >= 0))) contenidoOk = false; }
      else if (!(s.tablas > 0 || s.parrafos > 0)) contenidoOk = false;
    });
    ok(meta >= 6 && selloPag === c.sello, '  ' + c.modulo + ': cabecera con ' + meta + ' campos y sello «' + selloPag + '» = JSON');
    ok(ordenOk && contenidoOk, '  ' + c.modulo + ': 10 secciones en orden; las no vacías con tabla o párrafo, las vacías con su FLAG (' + secs.filter(s => s.vacia === '1').length + ' vacías)');
    // explicación para personas (c.personas): abre el capítulo; lo técnico queda plegado debajo
    const per = await page.evaluate(() => {
      const art = document.querySelector('#metodo-contenido article.metodo-personas'), tec = document.querySelector('#metodo-contenido details.metodo-tecnico');
      return {
        hay: !!art, plegado: !!tec && !tec.open, antes: !!art && !!tec && !!(art.compareDocumentPosition(tec) & Node.DOCUMENT_POSITION_FOLLOWING),
        dentro: !!tec && tec.querySelectorAll('section[data-metodo-seccion]').length === 10 && !!tec.querySelector('dl.metodo-meta'),
        h1: (document.querySelector('h1.metodo-titulo') || {}).textContent || '',
        tablas: art ? art.querySelectorAll('table').length : 0, titulos: art ? art.querySelectorAll('h2, h3').length : 0,
        visibles: [...document.querySelectorAll('section[data-metodo-seccion]')].filter(x => x.checkVisibility()).length,
        entrada: art ? ((art.querySelector('.metodo-personas-entrada') || {}).textContent || '') : '',
      };
    });
    if (c.personas) {
      const b = c.personas.bloques;
      ok(per.hay && per.plegado && per.antes && per.dentro && per.visibles === 0, '  ' + c.modulo + ': abre con la explicación para personas y lo técnico va plegado debajo (cabecera y 10 secciones dentro, ninguna a la vista)');
      ok(per.h1 === c.personas.titulo && per.entrada.length > 0 && per.tablas === b.filter(x => x.tipo === 'tabla').length && per.titulos === b.filter(x => x.tipo === 'titulo').length,
        '  ' + c.modulo + ': título «' + per.h1 + '», entrada, ' + per.tablas + ' tablas y ' + per.titulos + ' subtítulos = JSON');
      const en = await browser.newPage();
      await en.goto(urlBase + ruta + '?lang=en', { waitUntil: 'networkidle0' });
      await en.waitForFunction(() => { const x = document.getElementById('metodo-contenido'); return x && x.getAttribute('data-metodo-estado') !== 'cargando'; }, { timeout: 30 * 1e3 });
      const pe = await en.evaluate(() => ({ h1: document.querySelector('h1.metodo-titulo').textContent, json: ((window.metodoData.capitulos.find(x => x.personas && x.modulo === document.getElementById('metodo-contenido').getAttribute('data-metodo-capitulo')) || {}).personas || {}).titulo, art: !!document.querySelector('article.metodo-personas') }));
      ok(pe.art && pe.h1 === pe.json && pe.h1 !== c.personas.titulo, '  ' + c.modulo + ' en inglés: la explicación se pinta traducida («' + pe.h1 + '»)');
      await en.close();
    } else {
      ok(!per.hay && per.visibles === 10, '  ' + c.modulo + ': sin explicación para personas, las 10 secciones siguen a la vista');
    }
    await page.close();
  }

  // inglés (8.19): ?lang=en pinta desde metodo-en.json, <html lang="en">, bandera EN activa y enlaces que conservan ?lang=en
  for (const ruta of ['/metodo/?lang=en', '/metodo/cap0/?lang=en', '/metodo/' + d.capitulos[0].modulo + '/?lang=en']) {
    const page = await browser.newPage();
    page.on('pageerror', e => erroresJs.push(ruta + ': ' + e.message));
    page.on('console', m => { if (m.type() === 'error') erroresJs.push(ruta + ': console ' + m.text()); });
    await page.goto(urlBase + ruta, { waitUntil: 'networkidle0' });
    let r = {};
    try {
      await page.waitForFunction(() => { const c = document.getElementById('metodo-contenido'); return c && c.getAttribute('data-metodo-estado') !== 'cargando'; }, { timeout: 30 * 1e3 });
      r = await page.evaluate(() => ({
        estado: document.getElementById('metodo-contenido').getAttribute('data-metodo-estado'),
        lang: document.documentElement.getAttribute('lang'),
        idioma: (window.metodoData || {}).idioma,
        bandera: (document.querySelector('.metodo-lang .lang-item.active') || {}).getAttribute ? document.querySelector('.metodo-lang .lang-item.active').getAttribute('hreflang') : '',
        internos: [...document.querySelectorAll('#metodo-contenido a[href^="/metodo/"]')].map(a => a.getAttribute('href')),
      }));
    } catch (e) { r = { estado: 'timeout' }; }
    if (ruta === '/metodo/?lang=en' && r.estado === 'ok') await revisaIndice(page, 'en');
    const sinLang = (r.internos || []).filter(h => !/[?]lang=en/.test(h));
    ok(r.estado === 'ok' && r.lang === 'en' && r.idioma === 'en' && r.bandera === 'en' && sinLang.length === 0,
      ruta + ' en inglés: pinta desde metodo-en.json, html lang=en, bandera EN activa, ' + (r.internos || []).length + ' enlaces internos con ?lang=en' +
      (sinLang.length ? ' (sin ?lang: ' + sinLang.slice(0, 3).join(', ') + ')' : '') + ' [' + JSON.stringify({ estado: r.estado, lang: r.lang, idioma: r.idioma, bandera: r.bandera }) + ']');
    await page.close();
  }

  ok(erroresJs.length === 0, 'cero errores de JS en todas las páginas' + (erroresJs.length ? ': ' + erroresJs.slice(0, 5).join(' | ') : ''));

  // enlaces internos
  const lista = [...enlaces].filter(h => h && !h.startsWith('//') && !/^\/(jsonSankey|jsonEntidad|calculaStata|cargaDefault)/.test(h));
  let rotos = [];
  for (const h of lista) {
    const code = await get(urlBase + h);
    if (code !== 200) rotos.push(h + ' -> ' + code);
  }
  ok(rotos.length === 0, lista.length + ' enlaces internos distintos responden 200' + (rotos.length ? ' (rotos: ' + rotos.join(', ') + ')' : ''));

  await browser.close();
  process.exit(fallos ? 1 : 0);
})().catch(e => { console.log('FALLO  excepción: ' + e.message); process.exit(1); });
