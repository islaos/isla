// The code component, built from one tag in a template:
//   <pre data-code="nix|sh" id="c-x" [data-name="flake.nix"] [data-mark="2,4-6"] [data-wrap]>source</pre>
// becomes a header (file name, language, copy button) over highlighted lines. The source is written
// HTML-escaped. `data-mark` highlights lines; `data-wrap` wraps long lines instead of scrolling.
'use strict';
const { tokens } = require('./highlight');

const ENTITIES = { '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'", '&amp;': '&' };
const decode = (s) => s.replace(/&(?:lt|gt|quot|#39|amp);/g, (e) => ENTITIES[e]);
const encode = (s) => s.replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' })[c]);
const attr = (attrs, name) => (attrs.match(new RegExp(` ${name}="([^"]*)"`)) || [])[1];

function marked(spec) {
  const set = new Set();
  for (const part of (spec || '').split(',').filter(Boolean)) {
    const [from, to = from] = part.split('-').map(Number);
    for (let n = from; n <= to; n++) set.add(n);
  }
  return set;
}

// The tokens cut at newlines, one HTML string per line; each line keeps its own newline.
function lines(source, lang) {
  const out = [''];
  for (const [cls, text] of tokens(source, lang)) {
    text.split(/(\n)/).forEach((piece) => {
      if (piece === '\n') {
        out[out.length - 1] += '\n';
        out.push('');
      } else if (piece) out[out.length - 1] += cls ? `<span class="${cls}">${encode(piece)}</span>` : encode(piece);
    });
  }
  return out;
}

function block(lang, attrs, body, t) {
  const id = attr(attrs, 'id');
  if (!id) throw new Error(`code: a ${lang} block has no id`);
  const source = decode(body);
  const hl = marked(attr(attrs, 'data-mark'));
  const rows = lines(source, lang).map((html, i) => `<span class="ln${hl.has(i + 1) ? ' hl' : ''}">${html}</span>`);
  if (decode(rows.join('').replace(/<[^>]*>/g, '')) !== source)
    throw new Error(`code: ${id} lost text while highlighting`);
  const name = attr(attrs, 'data-name') || (lang === 'sh' ? 'shell' : 'nix');
  const tag = lang === 'nix' ? '<span class="code-lang">Nix</span>' : '';
  const wrap = / data-wrap\b/.test(attrs) ? ' code-wrap' : '';
  return `<div class="code${wrap}" dir="ltr" translate="no"><div class="code-top"><span class="code-name">${name}</span>${tag}<button class="copy" type="button" data-copy="#${id}">${t['ui.copy']}</button></div>
<pre id="${id}" tabindex="0"><code>${rows.join('')}</code></pre></div>`;
}

const codeBlocks = (html, t) =>
  html.replace(/<pre data-code="(\w+)"([^>]*)>([\s\S]*?)<\/pre>/g, (_, lang, attrs, body) =>
    block(lang, attrs, body, t),
  );

module.exports = { codeBlocks };
