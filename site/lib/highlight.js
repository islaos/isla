// Syntax colours at build time for nix and shell: no highlighter ships to the page. Each language is an
// ordered list of [class, pattern]; the first that matches at a position wins. Classes (ui/code.css):
// c comment, s string, k keyword or command, a attribute, n number or constant, f flag, p punctuation.
'use strict';

const NIX = [
  ['c', /#.*|\/\*[\s\S]*?\*\//y],
  ['s', /"(?:\\.|[^"\\])*"|''[\s\S]*?''/y],
  ['k', /\b(?:let|in|with|rec|inherit|if|then|else|import)\b/y],
  ['n', /\b(?:true|false|null)\b|\b\d+(?:\.\d+)?\b/y],
  ['a', /[A-Za-z_][\w'-]*(?:\.[A-Za-z_<][\w'>-]*)*(?=\s*=(?!=))/y],
  [null, /[A-Za-z_][\w'-]*/y],
  ['p', /[[\]{}();=:.,]+/y],
];
const SHELL = [
  ['c', /(?<=^|\s)#.*/y],
  ['s', /"(?:\\.|[^"\\])*"|'[^']*'/y],
  ['f', /(?<=\s)--?[A-Za-z][\w-]*/y],
  // A command: the first word of a line (not after a trailing backslash), of a pipe or after sudo.
  ['k', /(?<=^|(?<!\\)\n|\| |&& |; |sudo )[A-Za-z][\w.-]*(?=\s|$)/y],
  [null, /[\w./~-]+/y],
  ['p', /[|&;<>\\]+/y],
];
const LANGS = { nix: NIX, sh: SHELL };

// [[class or null, text], ...] covering the whole source.
function tokens(source, lang) {
  const rules = LANGS[lang];
  if (!rules) throw new Error(`highlight: no language ${lang}`);
  const out = [];
  let at = 0;
  while (at < source.length) {
    let hit = null;
    for (const [cls, pattern] of rules) {
      pattern.lastIndex = at;
      const m = pattern.exec(source);
      if (m) {
        hit = [cls, m[0]];
        break;
      }
    }
    hit = hit || [null, source[at]];
    at += hit[1].length;
    out.push(hit);
  }
  return out;
}

module.exports = { tokens };
