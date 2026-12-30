// The launcher calculator's rules: which plain queries look like a calculation, which are refused, and how one becomes a sandboxed qalc run and the "42 km = 26.10 mi" line.
.pragma library

// A number first, then an operator or a conversion: "2+2*3", "42 km in
// mi", "3 hours to min". "2048" or "7zip" stay app searches.
function looksLikeMath(q) {
    return /^[-+(.\d√π]/.test(q) && /\d/.test(q) && /[-+*/^×÷%]|\s(to|in|as)\s/.test(q.slice(1));
}

// The filter is defence in depth: the boundary is the sandbox around qalc
// (args), which leaves a call that escapes the filter no program to run
// and nothing to write. A query is refused before qalc starts when, in any
// case and with its whitespace removed, it names one of these, under every
// name qalc 5.12's functions.xml gives them in any language:
// - functions that reach outside the calculator: command (runs a
//   program), export and load (write and read a CSV file), plot (runs
//   gnuplot, writes files), save (stores a variable in the user's
//   definitions);
// - functions that parse a text as a whole expression, so a call built
//   from text runs: function, calculate (not in 5.12; refused in case),
//   the base parsers bin, oct, dec, hex, base, bcd, float, latex, and the
//   wire gauges awg, awgd (found by running every function in the list on
//   a text that names command);
// - functions that build text without quotes: char, concatenate, strcat.
// A quoted text at all ("..." or '...' twice) is refused too: no sum or
// conversion needs one, while a lone ' or " after a number is feet or
// inches (5'11", 6' to cm).
const REFUSED = [
    "command",
    "kommando",
    "запустить",
    "команда",
    "export",
    "exportera",
    "exporteren",
    "экспорт",
    "load",
    "ladda",
    "lees",
    "загрузить",
    "plot",
    "график",
    "диаграмма",
    "save",
    "opslaan",
    "spara",
    "сохранить",
    "function",
    "función",
    "functie",
    "funktion",
    "функция",
    "calculate",
    "bin",
    "дв",
    "oct",
    "okt",
    "восм",
    "dec",
    "дес",
    "hex",
    "base",
    "bas",
    "grondtal",
    "основание",
    "bcd",
    "dcb",
    "ддк",
    "float",
    "flyttal",
    "latex",
    "awg",
    "акп",
    "дакп",
    "char",
    "tecken",
    "символ",
    "concatenate",
    "sammanfoga",
    "strcat",
    "конкатенация",
    "объединить",
];

// A name counts when it stands as a word (qalc also calls "hex ff" with no
// parentheses), so units that share its letters stay usable ("decade",
// "cabin"); the external functions count anywhere in the text, glued to
// anything.
function refused(q) {
    const t = q.toLowerCase();
    if (/(["'‘’“”]).*\1/.test(t.replace(/(\d)\s*['"′″]/g, "$1"))) return true;
    if (/command|export|load|plot|save/.test(t.replace(/\s+/g, ""))) return true;
    const words = t.split(/[^\p{L}\p{N}_]+/u);
    return REFUSED.some((name) => words.includes(name));
}

// The conversion target at the end: "42 km in mi" gives { from: "42 km",
// to: "mi" }, or null for a plain sum. qalc reads "in" as inches, so the
// target is always asked with "to".
function conversion(q) {
    const m = /^(.*\S)\s+(?:to|in|as|->)\s+(\S.*)$/.exec(q);
    return m ? { from: m[1], to: m[2] } : null;
}

// The br layout's numpad types "," for the decimal point: a lone
// "digits,digits" (the query's only comma, outside a vector [..] or a
// call's arguments) means a decimal, so "2,5+1" is 2.5 + 1, while
// "1,234,567*2", "[1,2]+1" and "max(2,5)" stay as typed.
function decimals(q) {
    if ((q.match(/,/g) || []).length !== 1 || /[[(]/.test(q)) return q;
    return q.replace(/(\d),(?=\d)/, "$1.");
}

// The expression qalc computes: the target asked with "to", decimal
// commas read as points.
function expression(q) {
    const c = conversion(q);
    return decimals(c ? c.from + " to " + c.to : q); // i18n: not text
}

// qalc one shot inside bubblewrap: no network, its own PID namespace (its
// children die with it), dies with the island, a new session (no terminal
// to type into); the Nix store read only, and a private tmpfs HOME holding
// read-only binds of the user's qalc settings, definitions and exchange
// rates (`dirs`: { config, data, cache }, absolute). Nothing else is
// writable or visible. qalc's default settings (not the user's qalc.cfg,
// so the answer's form is the one the block expects), no mixed units
// ("26.10 mi", not "26 mi + 171 yd"), two decimals for a conversion, at
// most 2 s of work. The leading space keeps a query starting with "-"
// from reading as one of qalc's options.
function args(q, dirs, path) {
    const home = "/home/qalc";
    const sandbox = [
        "bwrap",
        "--unshare-all",
        "--die-with-parent",
        "--new-session",
        "--ro-bind",
        "/nix/store",
        "/nix/store",
        "--proc",
        "/proc",
        "--dev",
        "/dev",
        "--tmpfs",
        home,
        "--ro-bind-try",
        dirs.config + "/qalculate",
        home + "/.config/qalculate",
        "--ro-bind-try",
        dirs.data + "/qalculate",
        home + "/.local/share/qalculate",
        "--ro-bind-try",
        dirs.cache + "/qalculate",
        home + "/.cache/qalculate",
        "--clearenv",
        "--setenv",
        "HOME", // i18n: not text
        home,
        "--setenv",
        "PATH", // i18n: not text
        path,
        "--setenv",
        "LANG", // i18n: not text
        "C.UTF-8", // i18n: not text
        "--chdir",
        home,
        "--",
    ];
    const set = ["-s", "conv none"].concat(conversion(q) ? ["-s", "maxdeci 2"] : []); // i18n: not text
    return sandbox.concat(["qalc", "-defaults", "-m", "2000"], set, ["-t", " " + expression(q)]); // i18n: not text
}

// What the block shows left of "=": the expression without its target.
function left(q) {
    const c = conversion(q);
    return c ? c.from : q;
}
