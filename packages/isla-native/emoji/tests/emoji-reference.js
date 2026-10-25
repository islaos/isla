// The launcher's emoji search as it was in JavaScript (emoji-worker.mjs), kept verbatim as the parity test's reference for Isla.Emoji.

let list = [];

function parse(text) {
    const out = [];
    let sub = "";
    for (const line of text.split("\n")) {
        if (line.startsWith("# subgroup: ")) {
            sub = line.slice(12).trim().replace(/-/g, " ");
            continue;
        }
        if (line.startsWith("#") || line.indexOf("; fully-qualified") < 0)
            continue;
        const m = /#\s(\S+)\sE\d+\.\d+\s(.+)$/.exec(line);
        if (m && m[2].indexOf("skin tone") < 0)
            out.push({ e: m[1], n: m[2], k: sub });
    }
    return out;
}

function stem(q) {
    const s = q.replace(/(ing|es|e|s)$/, "");
    return s.length >= 3 ? s : q;
}

function wordScore(item, words, q) {
    const s = stem(q);
    const hit = w => w === q ? 4 : w.startsWith(q) ? 3 : s !== q && w.startsWith(s) ? 2 : 0;
    const first = hit(words[0]) > 0 ? 5 : 0;
    if (first > 0)
        return first;
    const best = Math.max(...words.map(hit));
    if (best > 0)
        return best;
    if (q.length >= 4 && item.n.indexOf(q) >= 0)
        return 1;
    return item.k.split(" ").some(w => w.startsWith(q)) ? 0.5 : 0;
}

function search(query, limit) {
    const qs = query.toLowerCase().split(/\s+/).filter(w => w !== "");
    if (qs.length === 0)
        return list.slice(0, limit);
    const scored = [];
    list.forEach((item, i) => {
        const words = item.n.toLowerCase().split(/[\s:,.\-]+/);
        let score = 0;
        for (const q of qs) {
            const s = wordScore(item, words, q);
            if (s === 0)
                return;
            score += s;
        }
        scored.push({ item: item, score: score, i: i });
    });
    scored.sort((a, b) => b.score - a.score || a.item.n.length - b.item.n.length || a.i - b.i);
    return scored.slice(0, limit).map(s => s.item);
}

// The test's entry points: the parsed list, and a search's emoji one per line.
function load(text) {
    list = parse(text);
    return list.map(item => item.e + "\t" + item.n + "\t" + item.k).join("\n");
}

function run(query, limit) {
    return search(query, limit).map(item => item.e).join("\n");
}
