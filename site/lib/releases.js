// The releases page's HTML, rendered per language from pages/releases.json: one article per release, newest first, then what is coming.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { isolate } = require('./bidi');

const file = path.join(__dirname, '..', 'pages', 'releases.json');
const data = JSON.parse(fs.readFileSync(file, 'utf8'));
const STATUSES = ['soon', 'published'];

function text(t, key) {
  if (!(key in t)) throw new Error(`releases: no string ${key}`);
  return t[key];
}

function check(r) {
  if (!STATUSES.includes(r.status)) throw new Error(`releases: ${r.version} has status ${r.status}, not soon or published`);
  if (!/^\d+\.\d+\.\d+$/.test(r.version) || !/^\d{4}-\d{2}$/.test(r.date)) throw new Error(`releases: bad version or date in ${r.version}`);
}

const version = (s, r) => s.replaceAll('{version}', r.version);
const list = (t, keys) => keys.map((k) => `<li>${text(t, k)}</li>`).join('\n');

function code(t, id, command) {
  return `<div class="code"><div class="code-top"><span>shell</span><button class="copy" type="button" data-copy="#${id}">${t['ui.copy']}</button></div>
<pre id="${id}" dir="ltr"><code>${command}</code></pre></div>`;
}

function steps(t, r) {
  const iso = `islaos-${r.version}-${r.arch}.iso`;
  const id = (n) => `c-${r.version.replaceAll('.', '-')}-${n}`;
  const rows = [
    ['step.get', ''],
    ['step.join', code(t, id('join'), `cat ${iso}.part-* &gt; ${iso}`)],
    ['step.check', code(t, id('sum'), 'sha256sum -c SHA256SUMS')],
    ['step.write', code(t, id('dd'), `sudo dd if=${iso} of=/dev/sdX bs=4M conv=fsync status=progress`)],
    ['step.boot', ''],
  ];
  return rows.map(([key, block]) => `<li>${text(t, key)}${block}</li>`).join('\n');
}

function download(t, r, repo) {
  if (r.status === 'soon') return `<p class="rel-soon">${text(t, 'rel.soon')}</p>`;
  return `<a class="btn" href="${repo}/releases/tag/v${r.version}" data-track="download_release">${version(text(t, 'rel.download'), r)}</a>`;
}

function facts(t, r, lang) {
  const month = new Intl.DateTimeFormat(lang.html, { month: 'long', year: 'numeric', timeZone: 'UTC' }).format(new Date(`${r.date}-15T00:00:00Z`));
  const size = `${new Intl.NumberFormat(lang.html).format(r.sizeGiB)} GiB`;
  const ltr = (s) => (lang.dir === 'rtl' ? isolate(s) : s);
  const rows = [
    ['rel.date', month],
    ['rel.arch', `<bdi dir="ltr">${r.arch}</bdi>`],
    ['rel.size', ltr(size)],
    ['rel.files', text(t, 'rel.parts').replace('{n}', r.parts)],
  ];
  return rows.map(([k, v]) => `<div><dt>${text(t, k)}</dt><dd>${v}</dd></div>`).join('');
}

function art(t, r) {
  if (!r.art) return '';
  return `<img class="rel-art" src="/art/release/${r.art}" width="1600" height="900" decoding="async" fetchpriority="high" alt="${version(text(t, 'rel.artAlt'), r)}" />`;
}

function tag(t, r) {
  const [look, key] = r.status === 'soon' ? ['soon', 'rel.tagSoon'] : ['live', 'rel.tagOut'];
  return `<span class="tag ${look}">${text(t, key)}</span>`;
}

function article(t, r, lang, repo) {
  check(r);
  const id = `v${r.version.replaceAll('.', '-')}`;
  return `<article class="rel" id="${id}" aria-labelledby="h-${id}">
${art(t, r)}
<div class="rel-body">
<div class="rel-side">
<h2 class="disp rel-ver" id="h-${id}"><bdi dir="ltr">${r.version}</bdi></h2>
<p class="rel-name">${text(t, r.title)}</p>
${tag(t, r)}
<dl class="rel-facts">${facts(t, r, lang)}</dl>
${download(t, r, repo)}
</div>
<div class="rel-main">
<h3>${text(t, 'rel.highlights')}</h3>
<ul class="rel-list">
${list(t, r.highlights)}
</ul>
<h3>${text(t, 'rel.limits')}</h3>
<ul class="rel-list">
${list(t, r.limits)}
</ul>
<h3>${text(t, 'rel.install')}</h3>
<ol class="rel-steps">
${steps(t, r)}
</ol>
</div>
</div>
</article>`;
}

// `t` is one language's flat strings.
function releases(t, lang, repo) {
  const newest = [...data.releases].sort((a, b) => b.version.localeCompare(a.version, 'en', { numeric: true }));
  return newest.map((r) => article(t, r, lang, repo)).join('\n');
}

const coming = (t) =>
  data.coming.map((c) => `<div class="term"><h3>${text(t, c.title)}</h3><p>${text(t, c.text)}</p><span class="tag soon">${text(t, 'coming.tag')}</span></div>`).join('\n');

module.exports = { releases, coming };
