// Writes llms.txt for AI agents: llms.md's prose with its features marker replaced by every feature of the shell's registry, by area, with keys.
//
//   node llms/llms.js <registry.js> <llms.md> <out llms.txt>
'use strict';

const fs = require('fs');
const vm = require('vm');

const [registryFile, sourceFile, outFile] = process.argv.slice(2);
const MARKER = '<!-- features -->';
// Features the site presents as beta; the registry does not say it.
const BETA = new Set(['telegram', 'ytmusic']);

const fail = (why) => {
  console.error(`llms.js: ${why}`);
  process.exit(1);
};

function loadRegistry(file) {
  const sandbox = { window: {} };
  vm.runInNewContext(fs.readFileSync(file, 'utf8'), sandbox, { filename: file });
  const F = sandbox.window.IslaFeatures;
  if (!F) fail(`${file} defines no window.IslaFeatures`);
  return F;
}

// "Super+Shift+D", the typed prefix ("type = first") or the hint's words.
function howToOpen(F, entry) {
  const keys = F.keyText(entry);
  if (keys) return keys;
  if (entry.hint && entry.hint.length === 1) return `type ${entry.hint} in the launcher`;
  return entry.hint || '';
}

function featureList(F) {
  const all = F.all();
  const blocks = F.areas().map((area) => {
    const rows = all
      .filter((entry) => entry.area === area.id)
      .map((entry) => {
        const how = howToOpen(F, entry);
        return `- ${entry.name}${BETA.has(entry.id) ? ' (beta)' : ''}${how ? ` (${how})` : ''}: ${entry.line}.`;
      });
    return [`### ${area.title}`, '', ...rows].join('\n');
  });
  return [`As of ${F.newest()}, ${all.length} features.`, ...blocks].join('\n\n');
}

if (!registryFile || !sourceFile || !outFile) fail('usage: node llms/llms.js <registry.js> <llms.md> <out llms.txt>');
const source = fs.readFileSync(sourceFile, 'utf8');
if (source.split(MARKER).length !== 2) fail(`${sourceFile} needs the ${MARKER} marker exactly once`);
const text = source.replace(MARKER, featureList(loadRegistry(registryFile)));
if (/[\u2013\u2014]/.test(text)) fail('llms.txt would hold an em or en dash');
fs.writeFileSync(outFile, text);
