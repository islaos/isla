// Loads the site's translations (i18n/<lang>/*.json) and checks them: every language has the
// files and keys of English, no key is missing or extra, and no string holds a long dash.
'use strict';
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..', 'i18n');
const FILES = ['common', 'landing', 'docs', 'privacy', 'apps', 'releases', 'app'];

function read(code, file) {
  const p = path.join(root, code, `${file}.json`);
  if (!fs.existsSync(p)) throw new Error(`i18n: ${code}/${file}.json is missing`);
  const data = JSON.parse(fs.readFileSync(p, 'utf8'));
  for (const [k, v] of Object.entries(data)) {
    if (typeof v !== 'string') throw new Error(`i18n: ${code}/${file}.json ${k} is not a string`);
    if (/[\u2013\u2014]/.test(v)) throw new Error(`i18n: ${code}/${file}.json ${k} holds an en or em dash`);
  }
  return data;
}

// One language's strings by file name, checked against English.
function load(code, english) {
  const out = {};
  for (const file of FILES) {
    out[file] = read(code, file);
    if (!english) continue;
    const want = Object.keys(english[file]);
    const have = Object.keys(out[file]);
    const gone = want.filter((k) => !have.includes(k));
    const extra = have.filter((k) => !want.includes(k));
    if (gone.length || extra.length) throw new Error(`i18n: ${code}/${file}.json missing [${gone}] extra [${extra}]`);
    for (const k of want) {
      const ph = (s) => (s.match(/\{[a-z]+\}|<\/?[a-z]+[^>]*>/g) || []).sort().join('|');
      if (ph(out[file][k]) !== ph(english[file][k]))
        throw new Error(`i18n: ${code}/${file}.json ${k} changes a placeholder or tag`);
    }
  }
  return out;
}

module.exports = { load, FILES };
