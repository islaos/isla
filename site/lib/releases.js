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
  if (!STATUSES.includes(r.status))
    throw new Error(`releases: ${r.version} has status ${r.status}, not soon or published`);
  if (!/^\d+\.\d+\.\d+$/.test(r.version) || !/^\d{4}-\d{2}$/.test(r.date))
    throw new Error(`releases: bad version or date in ${r.version}`);
}

const version = (s, r) => s.replaceAll('{version}', r.version);
const list = (t, keys) => keys.map((k) => `<li>${text(t, k)}</li>`).join('\n');

// The code component (lib/code.js) builds the block.
const code = (id, command) => `<pre data-code="sh" data-wrap id="${id}">${command}</pre>`;

const isoName = (r) => `islaos-${r.version}-${r.arch}.iso`;
const fileUrl = (r, name) => `https://download.islaos.org/${r.version}/${name}`;

function steps(t, r) {
  const iso = isoName(r);
  const sums = `<a href="${fileUrl(r, 'SHA256SUMS')}" data-track="download_sums">SHA256SUMS</a>`;
  const id = (n) => `c-${r.version.replaceAll('.', '-')}-${n}`;
  const rows = [
    ['step.get', ''],
    ['step.check', code(id('sum'), 'sha256sum -c SHA256SUMS')],
    ['step.write', code(id('dd'), `sudo dd if=${iso} of=/dev/sdX bs=4M conv=fsync status=progress`)],
    ['step.boot', ''],
  ];
  return rows.map(([key, block]) => `<li>${text(t, key).replace('SHA256SUMS', sums)}${block}</li>`).join('\n');
}

function download(t, r) {
  if (r.status === 'soon') return `<p class="rel-soon">${text(t, 'rel.soon')}</p>`;
  return `<a class="btn" href="${fileUrl(r, isoName(r))}" data-track="download_release">${text(t, 'rel.download')}</a>`;
}

function facts(t, r, lang) {
  const month = new Intl.DateTimeFormat(lang.html, { month: 'long', year: 'numeric', timeZone: 'UTC' }).format(
    new Date(`${r.date}-15T00:00:00Z`),
  );
  const ltr = (s) => (lang.dir === 'rtl' ? isolate(s) : s);
  const rows = [
    ['rel.date', month],
    ['rel.arch', `<bdi dir="ltr">${r.arch}</bdi>`],
    ['rel.size', ltr(`${new Intl.NumberFormat(lang.html).format(r.sizeGiB)} GiB`)],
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

// Highlights, known limits and install steps as tabs (core/tabs.js); without script, three titled blocks.
function notes(t, r, id) {
  const parts = [
    ['highlights', 'rel.highlights', `<ul class="rel-list">\n${list(t, r.highlights)}\n</ul>`],
    ['limits', 'rel.limits', `<ul class="rel-list">\n${list(t, r.limits)}\n</ul>`],
    ['install', 'rel.install', `<ol class="rel-steps">\n${steps(t, r)}\n</ol>`],
  ];
  const tab = ([key, label], i) =>
    `<button role="tab" type="button" data-quiet data-tab="${key}" id="t-${id}-${key}" aria-controls="p-${id}-${key}" ${i ? 'aria-selected="false" tabindex="-1"' : 'aria-selected="true"'}>${text(t, label)}</button>`;
  const panel = ([key, label, body]) =>
    `<div role="tabpanel" tabindex="0" id="p-${id}-${key}" aria-labelledby="t-${id}-${key}">\n<h3 class="tab-h">${text(t, label)}</h3>\n${body}\n</div>`;
  return `<div class="tabs" data-tabs="release-${r.version}">
<div class="seg" data-seg role="tablist" aria-label="${text(t, 'rel.tabs')}" hidden>${parts.map(tab).join('')}</div>
<div class="tab-panels">
${parts.map(panel).join('\n')}
</div>
</div>`;
}

function article(t, r, lang) {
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
${download(t, r)}
</div>
<div class="rel-main">
${notes(t, r, id)}
</div>
</div>
</article>`;
}

// `t` is one language's flat strings.
function releases(t, lang) {
  const newest = [...data.releases].sort((a, b) => b.version.localeCompare(a.version, 'en', { numeric: true }));
  return newest.map((r) => article(t, r, lang)).join('\n');
}

const coming = (t) =>
  data.coming
    .map(
      (c) =>
        `<div class="term" data-reveal><h3>${text(t, c.title)}</h3><p>${text(t, c.text)}</p><span class="tag soon">${text(t, 'coming.tag')}</span></div>`,
    )
    .join('\n');

module.exports = { releases, coming };
