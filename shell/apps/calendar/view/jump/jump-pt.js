// The "Go to" parser's Portuguese words, rewritten as the English ones it reads (input already folded: no accents).
.pragma library

const PHRASES = [
    [/^hoje$/, "today"],
    [/^amanha$/, "tomorrow"],
    [/^ontem$/, "yesterday"],
    [/^depois de amanha$/, "day after tomorrow"], // i18n: not text
    [/^(?:proxima semana|semana que vem)$/, "next week"], // i18n: not text
    [/^(?:proximo mes|mes que vem)$/, "next month"], // i18n: not text
    [/^(?:no )?dia /, ""],
    [/^(?:em|daqui a) /, "in "], // i18n: not text
    [/^ha /, "-"],
    [/^proxim[ao] /, "next "], // i18n: not text
    [/-feira$/, ""],
    [/\bdias?\b/, "days"],
    [/\bsemanas?\b/, "weeks"],
    [/\b(?:mes|meses)$/, "months"],
    [/\banos?$/, "years"],
    [/^(\d+ [a-z]+) atras$/, "-$1"],
    [/ de /g, " "],
];

function english(typed) {
    return PHRASES.reduce((text, rule) => text.replace(rule[0], rule[1]), typed);
}
