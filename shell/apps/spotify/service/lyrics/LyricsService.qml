// Spotify's lyrics: resolves the playing track through the cache and LRCLIB, prefetches the next one, keeps the timing offset and the strip setting.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify.service
import qs.services.state
import "../format.js" as Format

// `lyrics` is { state, lines: [{ t, text, words }], plain, source }, state
// none (episode, nothing playing) | loading | word | synced | plain |
// instrumental | missing | offline | unavailable (Isla.Playback did not
// load). `words` is [{ t, e, text, gap }] (gap: a space follows the word)
// or null; an empty line text is an instrumental break. The timed lines
// are parsed and followed by the playback clock (PlaybackState's
// PlaybackClock): the line playing is the last one whose t <= position +
// offsetMs, stepped in C++ each frame.
Scope {
    id: service

    required property var track
    required property PlaybackState playback
    required property SpotifyApi api
    required property bool mock
    // A view is shown: prefetch the queue's next track, retry when offline.
    property bool active: false

    property var lyrics: empty("none")
    property int offsetMs: 0
    readonly property bool lyricStrip: settings.lyric_strip

    // Isla.Playback's PlaybackClock, or null when the module did not load.
    readonly property var clock: playback.clock
    readonly property bool synced: (lyrics.state === "word" || lyrics.state === "synced") && lyrics.lines.length > 0
    readonly property int currentLine: clock ? clock.currentLine : -1
    readonly property real untilFirstMs: clock ? clock.untilFirstMs : 0

    property string _trackId: ""
    property var _entry: null

    function empty(state) {
        return { state: state, lines: [], plain: "", source: "" };
    }

    // Sets `lyrics`; the clock drops its timeline unless they are timed
    // (fromRecord loaded it).
    function show(next) {
        if (clock && next.state !== "word" && next.state !== "synced")
            clock.clear();
        lyrics = next;
    }

    // Spotify ids of tracks (not episodes or local files), else "".
    function idOf(t) {
        return t && t.id && String(t.uri).indexOf("spotify:track:") === 0 ? t.id : "";
    }

    function resolve(force) {
        const t = track;
        const id = idOf(t);
        if (!force && id === _trackId)
            return;
        _trackId = id;
        _entry = null;
        if (id === "" || !clock) {
            show(empty(id === "" ? "none" : "unavailable"));
            offsetMs = 0;
            return;
        }
        const entry = cache.read(id);
        offsetMs = entry ? entry.offsetMs : 0;
        if (entry && entry.fresh && !force) {
            apply(id, entry);
            return;
        }
        show(empty("loading"));
        client.lookup(t, true, result => service.received(id, result, entry));
    }

    function received(id, result, stale) {
        if (result.kind === "offline") {
            if (id === _trackId)
                show(stale ? fromEntry(stale) : empty("offline"));
            return;
        }
        const entry = { kind: result.kind, record: result.record, fetchedAt: Date.now(), offsetMs: id === _trackId ? offsetMs : stale ? stale.offsetMs : 0 };
        cache.write(id, entry);
        if (id === _trackId)
            apply(id, entry);
    }

    function fromEntry(entry) {
        return entry.kind === "hit" ? fromRecord(entry.record) : empty("missing");
    }

    // An LRCLIB record (/api/get or a /api/search item) to Isla's lyrics;
    // timed ones leave their timeline loaded in the clock.
    function fromRecord(rec) {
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

    function apply(id, entry) {
        _entry = entry;
        show(fromEntry(entry));
        prefetch(id);
    }

    // Looks up the first track of Spotify's queue ahead of time.
    function prefetch(playingId) {
        if (!active)
            return;
        api.request("GET", "/me/player/queue", {}, (status, body) => {
            const item = status === 200 && body && body.queue ? body.queue[0] : null;
            const next = item ? Format.normalizeItem(item) : null;
            const id = service.idOf(next);
            if (id === "" || id === playingId || service.cache.read(id))
                return;
            service.client.lookup(next, false, result => {
                if (result.kind !== "offline")
                    service.cache.write(id, { kind: result.kind, record: result.record, fetchedAt: Date.now(), offsetMs: 0 });
            });
        });
    }

    function retry() {
        resolve(true);
    }

    // Alt+[ / Alt+]: shifts this track's timing, saved with its cache entry.
    function nudge(deltaMs) {
        if (_trackId === "")
            return;
        offsetMs = Math.max(-60000, Math.min(60000, offsetMs + deltaMs));
        if (_entry) {
            _entry.offsetMs = offsetMs;
            cache.write(_trackId, _entry);
        }
    }

    function setLyricStrip(on) {
        settings.lyric_strip = on;
    }

    // Mock mode: ok | offline | hang, then looks the track up again.
    function setMockMode(mode) {
        client.setMockMode(mode);
        cache._memory = {};
        resolve(true);
    }

    onTrackChanged: resolve(false)
    onActiveChanged: if (active && lyrics.state === "offline") retry()
    Component.onCompleted: resolve(true)

    Binding {
        target: service.clock
        property: "offsetMs"
        value: service.offsetMs
        when: service.clock !== null
    }

    readonly property LyricsCache cache: LyricsCache {
        memoryOnly: service.mock
    }

    readonly property LrclibClient client: LrclibClient {
        mock: service.mock
    }

    // Offline: ask again every 30 s while a view shows Spotify.
    Timer {
        interval: 30000
        repeat: true
        running: service.active && service.lyrics.state === "offline"
        onTriggered: service.retry()
    }

    // { lyric_strip } in $XDG_STATE_HOME/isla/spotify-lyrics.json; in
    // memory only in mock mode, like the rest of Spotify's settings.
    JsonAdapter {
        id: settings

        property bool lyric_strip: true
    }

    SettingsFile {
        dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla"
        path: service.mock ? "" : dir + "/spotify-lyrics.json"
        adapter: service.mock ? null : settings
    }
}
