// The apps page's list of every feature, built from the shell's registry (llms/registry.js) by area, with the site's strings.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const names = require('./feature-strings');

const BETA = new Set(['telegram', 'ytmusic']);

function registry() {
  const sandbox = { window: {} };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, '..', 'llms', 'registry.js'), 'utf8'), sandbox);
  return sandbox.window.IslaFeatures;
}

const escape = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
const english = (s) => `<span lang="en" dir="ltr">${escape(s)}</span>`;

// A feature the site has no string for yet shows the shell's English name, so a new one never breaks the build.
function label(t, f) {
  const key = names[f.id];
  if (!key) {
    console.warn(`features.js: no site string for "${f.id}", showing English`);
    return english(f.name);
  }
  if (key.startsWith('=')) return `<span dir="ltr">${key.slice(1)}</span>`;
  if (!(key in t)) throw new Error(`features.js: no string ${key} for ${f.id}`);
  return t[key];
}

function row(t, F, f) {
  const caps = F.keycaps(f);
  const keys = caps.length ? `<span class="kset" dir="ltr">${caps.map((c) => `<kbd>${escape(c)}</kbd>`).join('')}</span>` : '';
  const beta = BETA.has(f.id) ? ` <span class="tag soon">${t['ui.beta']}</span>` : '';
  return `<li><span>${label(t, f)}${beta}</span>${keys}</li>`;
}

// `t` is one language's flat strings.
function featureIndex(t) {
  const F = registry();
  const all = F.all();
  return F.areas()
    .map((area) => {
      const rows = all.filter((f) => f.area === area.id).map((f) => row(t, F, f));
      const title = t[`idx.g.${area.id}`] || english(area.title);
      return `<div class="idx-g"><h3>${title}</h3><ul>${rows.join('')}</ul></div>`;
    })
    .join('\n');
}

module.exports = { featureIndex };
