// Which literals are user-facing text written outside the translation layer.
import { literals } from "./literals.mjs";

// A line ending in this comment, or right below a line that is only it, names something that is
// not text: a brand, a unit, a protocol word.
const marker = "// i18n: not text";
const textProperty =
  /(^|[\s{,.])(text|title|sub|body|label|buttonLabel|sliderLabel|detailLabel|toggleLabel|actionText|trailText|valueText|placeholder|link|state|name|description):/;
// A lowercase word is text too when it is stored in one of these, shown by a toast, or returned.
const assigned = /(^|[\s{,.(;])(text|title|sub|label|error|message|hint|caption|placeholder)\s*=(?!=)/;
const sink = /\btoast\s*\(\s*$/;
const returned = /^\s*(case\b[^:]*:\s*|default\s*:\s*)?(if\s*\(.*\)\s*)?return\b/;
// A line that carries on the statement of the one above, or is carried on by the one below.
const continues = /^\s*([?:+]|&&|\|\|)/;
const carried = /([?:+(=]|&&|\|\|)\s*$/;
const call = /\b(qsTr|QT_TR_NOOP)\s*\(\s*$|\b(qsTranslate|QT_TRANSLATE_NOOP)\s*\(\s*("[^"]*"\s*,\s*)?$/;
const compared = /(===|!==|==|!=)\s*$|\bcase\s+$|\b(includes|indexOf|startsWith|endsWith)\(\s*$/;

// Words: two letters in a row, once placeholders, entities and escapes are gone.
function words(value) {
  return /\p{L}{2}/u.test(value.replace(/\$\{[^}]*\}|&\w+;|\\./g, ""));
}

function marked(lines, index) {
  return lines[index].trimEnd().endsWith(marker) || lines[index - 1]?.trim() === marker;
}

// The start of the statement the literal belongs to, up to the literal.
function statement(lines, literal) {
  let start = literal.line - 1;
  while (start > 0 && (continues.test(lines[start]) || carried.test(lines[start - 1]))) start--;
  return [...lines.slice(start, literal.line - 1), literal.lead].join(" ");
}

// A lowercase word with no space: text only where it is plainly shown.
function shownWord(literal, whole) {
  if (compared.test(literal.lead)) return false;
  if (textProperty.test(whole) || assigned.test(whole) || sink.test(literal.lead)) return true;
  return returned.test(whole) && /^\p{Ll}+$/u.test(literal.value);
}

function looksLikeText(literal, lines) {
  // A file name is loaded, never shown.
  if (/^\S+\.(qml|js|svg|png|sh)$/.test(literal.value)) return false;
  const whole = statement(lines, literal);
  // A unit glued to a number (n + " h").
  const glued = /^\s+\p{L}|\p{L}\s+$/u.test(literal.value) && (textProperty.test(whole) || assigned.test(whole));
  if (!words(literal.value)) return glued;
  return /^\p{Lu}|\s/u.test(literal.value) || shownWord(literal, whole);
}

export function untranslated(source) {
  const lines = source.split("\n");
  let wrapped = null;
  return literals(source).filter((literal) => {
    // qsTr's own second argument, the disambiguation, is wrapped too.
    const comment = wrapped && /^\s*,\s*$/.test(source.slice(wrapped.end, literal.index));
    if (comment || call.test(source.slice(Math.max(0, literal.index - 120), literal.index))) {
      wrapped = literal;
      return false;
    }
    if (/^\s*(import|pragma|\.pragma|\.import)\b/.test(literal.lead) || marked(lines, literal.line - 1)) return false;
    return looksLikeText(literal, lines);
  });
}
