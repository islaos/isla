// Which literals are user-facing text written outside the translation layer.
import { literals } from "./literals.mjs";

// A line ending in this comment names something that is not text: a brand, a unit, a protocol word.
const marker = "// i18n: not text";
const textProperty = /(^|[\s{,.])(text|title|sub|body|label|buttonLabel|sliderLabel|detailLabel|toggleLabel|actionText|trailText|valueText|placeholder|link|state|name|description):/;
const call = /\b(qsTr|QT_TR_NOOP)\s*\(\s*$|\b(qsTranslate|QT_TRANSLATE_NOOP)\s*\(\s*("[^"]*"\s*,\s*)?$/;
const compared = /(===|!==|==|!=)\s*$|\bcase\s+$|\b(includes|indexOf|startsWith|endsWith)\(\s*$/;

// Words: two letters in a row, once placeholders, entities and escapes are gone.
function words(value) {
    return /\p{L}{2}/u.test(value.replace(/\$\{[^}]*\}|&\w+;|\\./g, ""));
}

function looksLikeText(literal) {
    // A file name is loaded, never shown.
    if (!words(literal.value) || /^\S+\.(qml|js|svg|png|sh)$/.test(literal.value))
        return false;
    if (/^\p{Lu}|\s/u.test(literal.value))
        return true;
    return textProperty.test(literal.lead) && !compared.test(literal.lead);
}

export function untranslated(source) {
    const lines = source.split("\n");
    let wrapped = null;
    return literals(source).filter(literal => {
        // qsTr's own second argument, the disambiguation, is wrapped too.
        const comment = wrapped && /^\s*,\s*$/.test(source.slice(wrapped.end, literal.index));
        if (comment || call.test(source.slice(Math.max(0, literal.index - 120), literal.index))) {
            wrapped = literal;
            return false;
        }
        if (/^\s*(import|pragma|\.pragma|\.import)\b/.test(literal.lead) || lines[literal.line - 1].includes(marker))
            return false;
        return looksLikeText(literal);
    });
}
