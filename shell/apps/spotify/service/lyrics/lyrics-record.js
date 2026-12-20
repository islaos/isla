// Pure lyrics helpers: empty states, Spotify track ids and LRCLIB records to Isla's lyrics.
.pragma library

function empty(state) {
    return { state: state, lines: [], plain: "", source: "" };
}

// Spotify ids of tracks (not episodes or local files), else "".
function idOf(t) {
    return t && t.id && String(t.uri).indexOf("spotify:track:") === 0 ? t.id : "";
}

// An LRCLIB record (/api/get or a /api/search item) to Isla's lyrics;
// timed ones leave their timeline loaded in the clock.
function fromRecord(rec, clock) {
    if (!rec)
        return empty("missing");
    const source = "lrclib:" + (rec.id || "");
    if (rec.instrumental)
        return { state: "instrumental", lines: [], plain: "", source: source };
    if (rec.hasWordSync && rec.lyricsfile && clock.load(rec.lyricsfile, true))
        return { state: "word", lines: clock.lines(), plain: rec.plainLyrics || "", source: source };
    if (rec.syncedLyrics && clock.load(rec.syncedLyrics, false))
        return { state: "synced", lines: clock.lines(), plain: rec.plainLyrics || "", source: source };
    if (rec.plainLyrics && rec.plainLyrics.trim() !== "")
        return { state: "plain", lines: [], plain: rec.plainLyrics.replace(/\s+$/, ""), source: source };
    return empty("missing");
}
