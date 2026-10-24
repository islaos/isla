// The emoji picker's worker thread: parses Unicode's emoji-test.txt once and answers name searches, off the GUI thread.

// Fully qualified emoji in Unicode's order, without the skin tone
// variants (each base emoji once): { e, n, k } with the name and the
// subgroup's words ("face smiling") for search.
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
        // "1F600 ; fully-qualified # 😀 E1.0 grinning face"
        const m = /#\s(\S+)\sE\d+\.\d+\s(.+)$/.exec(line);
        if (m && m[2].indexOf("skin tone") < 0)
            out.push({ e: m[1], n: m[2], k: sub });
    }
    return out;
}

// "smile" also finds "smiling", "hearts" finds "heart".
function stem(q) {
    const s = q.replace(/(ing|es|e|s)$/, "");
    return s.length >= 3 ? s : q;
}

// One query word against one emoji: 0 when it misses. The exact word
// counts most, then a word it starts, then its stem ("smile" finds
// "smiling"); on the name's first word any of them counts as the exact
// word does elsewhere, plus one ("smiling face" before "cat with wry
// smile").
function wordScore(item, words, q) {
    const s = stem(q);
    const hit = w => w === q ? 4 : w.startsWith(q) ? 3 : s !== q && w.startsWith(s) ? 2 : 0;
    const first = hit(words[0]) > 0 ? 5 : 0;
    if (first > 0)
        return first;
    const best = Math.max(...words.map(hit));
    if (best > 0)
        return best;
    // Inside a word only for longer words: "sea" is no "nauseated".
    if (q.length >= 4 && item.n.indexOf(q) >= 0)
        return 1;
    return item.k.split(" ").some(w => w.startsWith(q)) ? 0.5 : 0;
}

// Every query word must hit; best first, Unicode's order on ties.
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
    // Ties: the shorter name (the plain "fire" before "fire engine").
    scored.sort((a, b) => b.score - a.score || a.item.n.length - b.item.n.length || a.i - b.i);
    return scored.slice(0, limit).map(s => s.item);
}

WorkerScript.onMessage = function (msg) {
    if (msg.op === "parse") {
        list = parse(msg.text);
        WorkerScript.sendMessage({ op: "parsed", count: list.length });
    } else if (msg.op === "search") {
        WorkerScript.sendMessage({ op: "results", seq: msg.seq, results: search(msg.query, msg.limit) });
    }
};
