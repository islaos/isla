// The launcher's fuzzy score of a title against a query.
.pragma library
.import "../guide/features.js" as Registry

function folded(text) {
    const flat = typeof text === "string" ? text : Array.from(text).join(" "); // i18n: not text
    return Registry.fold(flat);
}

// Subsequence: every query letter in order. Consecutive letters and
// letters that start a word score higher, gaps cost.
function subsequence(t, q) {
    let score = 0;
    let ti = 0;
    let prev = -2;
    for (const ch of q) {
        const found = t.indexOf(ch, ti);
        if (found < 0)
            return 0;
        score += found === prev + 1 ? 12 : 4;
        if (found === 0 || /[\s\-_.]/.test(t[found - 1]))
            score += 10;
        score -= Math.min(found - ti, 10);
        prev = found;
        ti = found + 1;
    }
    return Math.max(1, 300 + score);
}

// One string (or list of strings) against the folded query; 0 is no match.
function rank(text, q) {
    if (!text || text.length === 0)
        return 0;
    const t = folded(text);
    if (t === q)
        return 1000;
    if (t.startsWith(q))
        return 900 - Math.min(t.length, 80);
    const words = t.split(/[\s\-_.]+/);
    if (words.some(w => w.startsWith(q)))
        return 800 - Math.min(t.length, 80);
    const at = t.indexOf(q);
    if (at >= 0)
        return 700 - Math.min(at, 80);
    return subsequence(t, q);
}
