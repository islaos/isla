// Loads the generated registry the way the page does and fails the build when it breaks: a syntax error, a missing export, an empty list, a feature whose glyph has no code point.
'use strict';

const fs = require('fs');
const vm = require('vm');

const file = process.argv[2];
const fail = (why) => {
  console.error(`registry-check: ${file}: ${why}`);
  process.exit(1);
};

const sandbox = { window: {} };
try {
  vm.runInNewContext(fs.readFileSync(file, 'utf8'), sandbox, { filename: file });
} catch (e) {
  fail(`does not load: ${e.message}`);
}
const F = sandbox.window.IslaFeatures;
if (!F) fail('defines no window.IslaFeatures');

// Every name the explorer reads (assets/js/explorer, site/hero).
for (const name of ['all', 'areas', 'columns', 'byId', 'newest', 'keycaps', 'keyText', 'matches']) {
  if (typeof F[name] !== 'function') fail(`${name} is not a function`);
}
let all;
try {
  all = F.all();
  F.areas().forEach((a) => a.id && a.title);
  F.columns().flat();
  all.forEach((f) => (F.keycaps(f), F.keyText(f), F.matches(f, 'a')));
  if (F.byId(all[0].id) !== all[0]) fail('byId does not find the first feature');
  if (!/^\d{4}-\d{2}-\d{2}$/.test(F.newest())) fail('newest() is not a date');
} catch (e) {
  fail(`throws when used: ${e.message}`);
}
if (!all.length) fail('all() is empty');
const areas = new Set(F.areas().map((a) => a.id));
for (const f of all) {
  if (!f.id || !f.name || !f.line) fail(`a feature lacks its id, name or line: ${JSON.stringify(f.id)}`);
  if (!areas.has(f.area)) fail(`${f.id} is in an unknown area ${f.area}`);
  if (!F.glyphs[f.glyph]) fail(`${f.id}'s glyph ${f.glyph} has no code point in Glyphs.qml`);
}
console.log(`registry-check: ${all.length} features load`);
