// Spotify's lyrics: resolves the playing track through the cache and LRCLIB, prefetches the next one, keeps the timing offset and the strip setting.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify.service
import qs.services.state
import "lyrics.js" as Lyrics
import "../format.js" as Format

// `lyrics` is { state, lines, plain, source } (see lyrics.js), state none
// (episode, nothing playing) | loading | word | synced | plain |
// instrumental | missing | offline. The current line is derived from
// `progressMs` + `offsetMs` per frame by binary search: matched when
// position + offset >= line.t.
Scope {
    id: service

    required property var track
    required property real progressMs
    required property SpotifyApi api
    required property bool mock
    // A view is shown: prefetch the queue's next track, retry when offline.
    property bool active: false

    property var lyrics: Lyrics.empty("none")
    property int offsetMs: 0
    readonly property bool lyricStrip: settings.lyric_strip

    readonly property real positionMs: progressMs + offsetMs
    readonly property bool synced: Lyrics.isSynced(lyrics)
    readonly property int currentLine: synced ? Lyrics.lineAt(lyrics.lines, positionMs) : -1
    readonly property var currentWords: currentLine >= 0 && lyrics.state === "word" ? Lyrics.wordsAt(lyrics.lines, currentLine, positionMs) : null
    readonly property real currentLineProgress: currentLine >= 0 ? Lyrics.lineProgress(lyrics.lines, currentLine, positionMs) : 0

    property string _trackId: ""
    property var _entry: null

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
        if (id === "") {
            lyrics = Lyrics.empty("none");
            offsetMs = 0;
            return;
        }
        const entry = cache.read(id);
        offsetMs = entry ? entry.offsetMs : 0;
        if (entry && entry.fresh && !force) {
            apply(id, entry);
            return;
        }
        lyrics = Lyrics.empty("loading");
        client.lookup(t, true, result => service.received(id, result, entry));
    }

    function received(id, result, stale) {
        if (result.kind === "offline") {
            if (id === _trackId)
                lyrics = stale ? fromEntry(stale) : Lyrics.empty("offline");
            return;
        }
        const entry = { kind: result.kind, record: result.record, fetchedAt: Date.now(), offsetMs: id === _trackId ? offsetMs : stale ? stale.offsetMs : 0 };
        cache.write(id, entry);
        if (id === _trackId)
            apply(id, entry);
    }

    function fromEntry(entry) {
        return entry.kind === "hit" ? Lyrics.fromRecord(entry.record) : Lyrics.empty("missing");
    }

    function apply(id, entry) {
        _entry = entry;
        lyrics = fromEntry(entry);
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
