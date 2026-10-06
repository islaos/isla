// LRCLIB records to Isla lyrics: LRC and Lyricsfile parsing, and the timeline lookups the views run each frame.
.pragma library

// A resolved record is { state, lines: [{ t, text, words }], plain, source }
// with state word | synced | plain | instrumental | missing. `words` is
// [{ t, e, text, gap }] (gap: a space follows the word) or null. An empty
// line text is an instrumental break.

function empty(state) {
    return { state: state, lines: [], plain: "", source: "" };
}

// "[mm:ss.xx] text" lines; several stamps on one line repeat it; tags such
// as [ar:...] are skipped. Sorted by time.
function parseLrc(lrc) {
    const lines = [];
    const stamp = /\[(\d+):(\d+(?:[.:]\d+)?)\]/g;
    for (const raw of String(lrc || "").split(/\r?\n/)) {
        const times = [];
        let rest = raw;
        let m;
        stamp.lastIndex = 0;
        while ((m = stamp.exec(raw)) !== null && m.index === raw.length - rest.length) {
            times.push(Math.round((parseInt(m[1]) * 60 + parseFloat(m[2].replace(":", "."))) * 1000));
            rest = raw.substring(stamp.lastIndex);
        }
        const text = rest.trim();
        for (const t of times)
            lines.push({ t: t, text: text, words: null });
    }
    lines.sort((a, b) => a.t - b.t);
    return lines;
}

const SQ = "'";
const DQ = "\"";
const YAML_ITEM = new RegExp("^(\\s*)- (\\w+):(.*)$");
const YAML_PAIR = new RegExp("^(\\s*)(\\w+):(.*)$");
const YAML_TOP = new RegExp("^[^\\s-]");
const YAML_LINES = new RegExp("^lines:\\s*$");

// One YAML scalar as Lyricsfile writers emit it: 'single', "double" or plain.
function scalar(raw) {
    const v = raw.trim();
    const quoted = v.length >= 2 && v[0] === v[v.length - 1];
    if (quoted && v[0] === SQ)
        return v.substring(1, v.length - 1).split(SQ + SQ).join(SQ);
    if (quoted && v[0] === DQ) {
        try {
            return JSON.parse(v);
        } catch (e) {
            return v.substring(1, v.length - 1);
        }
    }
    return v === "~" || v === "null" ? "" : v;
}

function setKey(target, key, value) {
    if (key === "text")
        target.text = scalar(value);
    else if (key === "start_ms")
        target.t = parseInt(value);
    else if (key === "end_ms")
        target.e = parseInt(value);
}

// A "- key: value" row: a new line at the first indent seen, else a new
// word of the current line.
function readItem(s, m) {
    const indent = m[1].length;
    if (s.lineIndent < 0)
        s.lineIndent = indent;
    if (indent === s.lineIndent) {
        s.line = { t: 0, text: "", words: null };
        s.word = null;
        s.lines.push(s.line);
        setKey(s.line, m[2], m[3]);
    } else if (s.line) {
        s.word = { t: 0, text: "" };
        s.line.words = s.line.words || [];
        s.line.words.push(s.word);
        setKey(s.word, m[2], m[3]);
    }
}

// A "key: value" row: belongs to the current word when indented past the line's keys.
function readPair(s, m) {
    if (!s.line)
        return;
    const onWord = s.word !== null && m[1].length > s.lineIndent + 2;
    setKey(onWord ? s.word : s.line, m[2], m[3]);
}

// The `lines` sequence of a Lyricsfile (YAML), the subset LRCLIB writes:
// items with text, start_ms, end_ms and an optional `words` sequence.
function parseLyricsfile(yaml) {
    const s = { lines: [], inLines: false, lineIndent: -1, line: null, word: null };
    for (const raw of String(yaml || "").split("\n")) {
        const row = raw.replace("\r", "");
        if (YAML_TOP.test(row)) {
            s.inLines = YAML_LINES.test(row);
            continue;
        }
        if (!s.inLines)
            continue;
        const item = row.match(YAML_ITEM);
        if (item)
            readItem(s, item);
        else {
            const pair = row.match(YAML_PAIR);
            if (pair)
                readPair(s, pair);
        }
    }
    return s.lines.map(tidyLine);
}

// Words keep their own spacing in Lyricsfile ("A ", "line"): trim each and
// remember whether a space follows, so a view can lay them out as items.
function tidyLine(line) {
    const out = { t: line.t, text: line.text.trim(), words: null };
    const words = (line.words || []).filter(w => w.text !== "");
    if (words.length > 0) {
        out.words = words.map((w, k) => ({
            t: w.t,
            e: w.e === undefined ? -1 : w.e,
            text: w.text.trim(),
            gap: /\s$/.test(w.text) || (k + 1 < words.length && /^\s/.test(words[k + 1].text))
        }));
    }
    return out;
}

// An LRCLIB record (/api/get or a /api/search item) to Isla's lyrics.
function fromRecord(rec) {
    if (!rec)
        return empty("missing");
    const source = "lrclib:" + (rec.id || "");
    if (rec.instrumental)
        return { state: "instrumental", lines: [], plain: "", source: source };
    if (rec.hasWordSync && rec.lyricsfile) {
        const lines = parseLyricsfile(rec.lyricsfile);
        if (lines.some(l => l.words !== null))
            return { state: "word", lines: lines, plain: rec.plainLyrics || "", source: source };
    }
    if (rec.syncedLyrics) {
        const lines = parseLrc(rec.syncedLyrics);
        if (lines.length > 0)
            return { state: "synced", lines: lines, plain: rec.plainLyrics || "", source: source };
    }
    if (rec.plainLyrics && rec.plainLyrics.trim() !== "")
        return { state: "plain", lines: [], plain: rec.plainLyrics.replace(/\s+$/, ""), source: source };
    return empty("missing");
}

// The search result whose duration is within 2 s of the track's, or null.
function pickMatch(results, durationSec) {
    if (!Array.isArray(results))
        return null;
    let best = null;
    for (const r of results) {
        const off = Math.abs((r.duration || 0) - durationSec);
        if (off <= 2 && (best === null || off < Math.abs(best.duration - durationSec)))
            best = r;
    }
    return best;
}

function isSynced(lyrics) {
    return !!lyrics && (lyrics.state === "word" || lyrics.state === "synced") && lyrics.lines.length > 0;
}

// Index of the line playing at `ms` (offset applied), -1 before the first:
// the last line with t <= ms, by binary search.
function lineAt(lines, ms) {
    let lo = 0;
    let hi = lines.length - 1;
    let found = -1;
    while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        if (lines[mid].t <= ms) {
            found = mid;
            lo = mid + 1;
        } else {
            hi = mid - 1;
        }
    }
    return found;
}

// When line i ends: the next line's start, or 5 s after its own.
function lineEnd(lines, i) {
    if (i < 0 || i >= lines.length || lines[i].t === undefined)
        return 0;
    return i + 1 < lines.length ? lines[i + 1].t : lines[i].t + 5000;
}

// 0..1 through line i at `ms` (the break dots fill by thirds of it).
function lineProgress(lines, i, ms) {
    if (i < 0 || i >= lines.length)
        return 0;
    const start = lines[i].t;
    return Math.max(0, Math.min(1, (ms - start) / Math.max(1, lineEnd(lines, i) - start)));
}

// 0..1 of word k sung at `ms`: up to its end, else the next word's start,
// else at most 900 ms (and never past `lineEndMs`, the next line's start).
function fillOf(words, k, lineEndMs, ms) {
    const w = words[k];
    const end = w.e > w.t ? w.e : k + 1 < words.length ? words[k + 1].t : Math.min(lineEndMs, w.t + 900);
    return Math.max(0, Math.min(1, (ms - w.t) / Math.max(1, end - w.t)));
}

// [{ text, f }] for line i at `ms`, or null when the line has no words.
function wordsAt(lines, i, ms) {
    if (i < 0 || i >= lines.length || !lines[i].words)
        return null;
    const end = lineEnd(lines, i);
    return lines[i].words.map((w, k) => ({ text: w.text, f: fillOf(lines[i].words, k, end, ms) }));
}

// The dot of a break (0, 1, 2) as 0..1 lit, from the line's progress.
function dotFill(progress, dot) {
    return Math.max(0, Math.min(1, progress * 3 - dot));
}
