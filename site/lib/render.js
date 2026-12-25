// Renders every page in every language: node render.js <templates-dir> <out-dir>. Templates hold {{key}}
// placeholders and {{>partial}} includes; each language's strings fill them. English lives at /, the
// others under /<code>/. Also writes sitemap.xml and robots.txt.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { load } = require('./strings');
const { isolate } = require('./bidi');
const { codeBlocks } = require('./code');
const { releases, coming } = require('./releases');
const { featureIndex, areaFilter } = require('./features');

const site = path.join(__dirname, '..');
const [tplDir, out] = process.argv.slice(2);
const ORIGIN = 'https://islaos.org';
const URLS = {
  'url.repo': 'https://github.com/islaos/isla',
  'url.releases': 'https://github.com/islaos/isla/releases',
  'url.sponsor': 'https://github.com/sponsors/alysnnix',
};
const PAGES = [
  { name: 'index', route: '', file: 'landing', headerClass: '', theme: true },
  { name: 'docs', route: 'docs/', file: 'docs', headerClass: ' plain' },
  { name: 'privacy', route: 'privacy/', file: 'privacy', headerClass: ' plain' },
  { name: 'pages/apps', route: 'apps/', file: 'apps', extra: 'landing', headerClass: ' plain' },
  { name: 'pages/releases', route: 'releases/', file: 'releases', headerClass: ' plain' },
];
const SHARED = ['ui.copy', 'try.fs'];
const PRELOAD = (t) =>
  `/assets/img/respiro/horizon-${t}-2400.webp 2400w, /assets/img/respiro/horizon-${t}-1200.webp 1200w`;

const langs = JSON.parse(fs.readFileSync(path.join(site, 'i18n', 'langs.json'), 'utf8'));
const english = load('en');
const strings = Object.fromEntries(langs.map((l) => [l.code, l.code === 'en' ? english : load(l.code, english)]));
for (const l of langs.filter((o) => o.dir === 'rtl')) {
  for (const file of Object.values(strings[l.code])) {
    for (const k of Object.keys(file)) file[k] = isolate(file[k]);
  }
}
const partial = (n) => fs.readFileSync(path.join(site, 'partials', `${n}.html`), 'utf8').replace(/\n$/, '');
const href = (l, page) => `/${l.code === 'en' ? '' : `${l.code}/`}${page.route}`;

function fill(text, ctx) {
  let prev;
  do {
    prev = text;
    text = text.replace(/\{\{>([\w/-]+)\}\}/g, (_, n) => partial(n));
    text = text.replace(/\{\{([\w.]+)\}\}/g, (m, k) => {
      if (!(k in ctx)) throw new Error(`render: no value for ${m}`);
      return ctx[k];
    });
  } while (text !== prev);
  return text;
}

function context(l, page) {
  const s = strings[l.code];
  const flat = { ...s.common, ...s[page.extra], ...s[page.file], ...s.app };
  const data = Object.fromEntries(
    Object.keys(s.app)
      .concat(SHARED)
      .map((k) => [k, flat[k]]),
  );
  const items = langs.map((o) => {
    const cur = o.code === l.code ? ' aria-current="true"' : '';
    return `            <li><a href="${href(o, page)}" hreflang="${o.html}" lang="${o.html}"${cur}>${o.name}</a></li>`;
  });
  const alt = langs.map((o) => `<link rel="alternate" hreflang="${o.html}" href="${ORIGIN}${href(o, page)}" />`);
  alt.push(`<link rel="alternate" hreflang="x-default" href="${ORIGIN}${href(langs[0], page)}" />`);
  const current = Object.fromEntries(
    ['docs', 'apps', 'releases'].map((n) => [`cur.${n}`, n === page.file ? ' aria-current="page"' : '']),
  );
  const body = {};
  if (page.file === 'apps') Object.assign(body, { 'apps.index': featureIndex(flat), 'apps.areas': areaFilter(flat) });
  if (page.file === 'releases')
    Object.assign(body, { 'releases.list': releases(flat, l, URLS['url.repo']), 'releases.coming': coming(flat) });
  return {
    ...flat,
    ...URLS,
    ...current,
    ...body,
    base: l.code === 'en' ? '' : `/${l.code}`,
    htmlLang: l.html,
    dir: l.dir,
    ogLocale: l.locale,
    langShort: l.code.split('-')[0].toUpperCase(),
    canonical: ORIGIN + href(l, page),
    alternates: alt.join('\n    '),
    langItems: items.join('\n'),
    headerClass: page.headerClass,
    themeAttrs: page.theme
      ? ` data-preload-light="${PRELOAD('light')}" data-preload-dark="${PRELOAD('dark')}" data-preload-sizes="(max-width:719px) 260vw, 116vw"`
      : '',
    i18nData: `<script type="application/json" id="i18n">${JSON.stringify(data).replace(/</g, '\\u003c')}</script>`,
  };
}

const write = (file, text) => {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text);
};
for (const l of langs) {
  for (const page of PAGES) {
    const ctx = context(l, page);
    const tpl = fs.readFileSync(path.join(tplDir, `${page.name}.html`), 'utf8');
    write(path.join(out, href(l, page), 'index.html'), codeBlocks(fill(tpl, ctx), ctx));
  }
}

const entry = (page, l) => {
  const alts = langs.map((o) => `<xhtml:link rel="alternate" hreflang="${o.html}" href="${ORIGIN}${href(o, page)}"/>`);
  return `<url><loc>${ORIGIN}${href(l, page)}</loc>${alts.join('')}</url>`;
};
const urls = PAGES.flatMap((p) => langs.map((l) => entry(p, l)));
write(
  path.join(out, 'sitemap.xml'),
  `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n${urls.join('\n')}\n</urlset>\n`,
);
write(path.join(out, 'robots.txt'), `User-agent: *\nAllow: /\n\nSitemap: ${ORIGIN}/sitemap.xml\n`);
