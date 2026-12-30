// The Recent page: recently played songs under day headers, with how long ago each played.
.pragma library
.import "../rows/base.js" as Base
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "../rows/words.js" as Words
.import "join.js" as Join

const DAY_MS = 86400000;

function pad(n) {
    return String(n).padStart(2, "0");
}

function startOfDay(d) {
    return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
}

// "Today", "Yesterday", a weekday within the week, else "Sep 28".
function dayLabel(at, now) {
    const days = Math.round((startOfDay(now) - startOfDay(at)) / DAY_MS);
    if (days <= 0) return Words.phrase(Words.TODAY);
    if (days === 1) return Words.phrase(Words.YESTERDAY);
    return days < 7
        ? { weekday: at.getTime() }
        : Base.shortDate([at.getFullYear(), at.getMonth() + 1, at.getDate()].join("-"));
}

// "4 min ago" under an hour, "2 h ago" under a day, else the local "22:14".
function agoText(at, now) {
    const minutes = Math.floor((now.getTime() - at.getTime()) / 60000);
    if (minutes < 60) return Words.phrase(Words.MINUTES_AGO, Math.max(1, minutes));
    if (minutes < 1440) return Words.phrase(Words.HOURS_AGO, Math.floor(minutes / 60));
    return pad(at.getHours()) + ":" + pad(at.getMinutes());
}

// Album, playlist and liked contexts start at the song; others, or a
// rejected context, play the list from it.
function playOf(item, uris, i) {
    const list = Base.listPlay(uris, i);
    const uri = item.context ? item.context.uri || "" : "";
    if (/^spotify:(album|playlist):/.test(uri) || /:collection(:|$)/.test(uri))
        return { context_uri: uri, offset: { uri: item.track.uri }, fallback: list };
    return list;
}

function recentRow(item, uris, i, at, now) {
    const row = Items.itemRow(item.track, playOf(item, uris, i));
    row.key = item.track.uri + "@" + item.played_at;
    const ago = agoText(at, now);
    if (typeof ago === "string") row.meta = ago;
    else Words.set(row, "meta", ago);
    row.context = item.context ? { type: item.context.type, uri: item.context.uri } : null;
    return row;
}

// Songs only (an episode item feeds Home's podcast card instead); consecutive
// plays of one song collapse into its latest.
function recentRows(body, now) {
    const items = ((body && body.items) || []).filter(
        (it) => it && it.track && it.track.uri && it.track.type !== "episode"
    );
    const kept = items.filter((it, i) => i === 0 || items[i - 1].track.uri !== it.track.uri);
    const uris = kept.map((it) => it.track.uri);
    const rows = [];
    let day = "";
    kept.forEach((it, i) => {
        const at = new Date(it.played_at);
        const label = dayLabel(at, now);
        const name = Words.english(label);
        if (name !== day) rows.push(Layout.header(label));
        day = name;
        rows.push(recentRow(it, uris, i, at, now));
    });
    return rows;
}

function loadRecent(env, arg, cb) {
    Join.get(env.api, { path: "/me/player/recently-played", query: { limit: 30 } }, (answer) => {
        if (!answer.ok) return Join.fail(cb, answer.error);
        cb(Join.page(recentRows(answer.body, new Date()), ""));
    });
}
