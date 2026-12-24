// Wraps the Latin words and numbers of a right-to-left string in directional isolates, so "2.84 GiB" or a
// sentence that ends "Nix." and starts "flake" keeps its order. Tags, code, entities and {placeholders} stay as they are.
'use strict';

const LRI = '\u2066';
const PDI = '\u2069';
const KEEP = /(<code>.*?<\/code>|<kbd>.*?<\/kbd>|<[^>]+>|&#?\w+;|\{\w+\})/;
// A word ends on a letter, digit, % or +, so a sentence's full stop is never part of the run.
const WORD = String.raw`[~$+./]?[A-Za-z0-9](?:[A-Za-z0-9._,\-/:@%~'+]*[A-Za-z0-9%+])?`;
const RUN = new RegExp(String.raw`${WORD}(?: (?:[+&/|=] )?${WORD})*`, 'g');

const isolate = (text) =>
  text
    .split(KEEP)
    .map((part, i) => (i % 2 ? part : part.replace(RUN, `${LRI}$&${PDI}`)))
    .join('');

module.exports = { isolate };
