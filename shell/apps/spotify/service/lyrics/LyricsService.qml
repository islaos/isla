// Spotify's lyrics: resolves the playing track through the cache and LRCLIB, prefetches the next one, keeps the timing offset and the strip setting.
import QtQuick
import Quickshell
import qs.apps.spotify.service
import qs.services.state
import "lyrics-record.js" as Rec
import qs.apps.spotify.service.playback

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

    property var lyrics: Rec.empty("none")
    property int offsetMs: 0
    readonly property bool lyricStrip: settings.lyricStrip

    // Isla.Playback's PlaybackClock, or null when the module did not load.
    readonly property var clock: playback.clock
    readonly property bool synced: (lyrics.state === "word" || lyrics.state === "synced") && lyrics.lines.length > 0
    readonly property int currentLine: clock ? clock.currentLine : -1
    readonly property real untilFirstMs: clock ? clock.untilFirstMs : 0

    property string _trackId: ""
    property var _entry: null

    // Sets `lyrics`; the clock drops its timeline unless they are timed
    // (fromRecord loaded it).
    function show(next) {
        if (clock && next.state !== "word" && next.state !== "synced")
            clock.clear();
        lyrics = next;
    }

    function resolve(force) {
        const t = track;
        const id = Rec.idOf(t);
        if (!force && id === _trackId)
            return;
        _trackId = id;
        _entry = null;
        if (id === "" || !clock) {
            show(Rec.empty(id === "" ? "none" : "unavailable"));
            offsetMs = 0;
            return;
        }
        const entry = cache.read(id);
        offsetMs = entry ? entry.offsetMs : 0;
        if (entry && entry.fresh && !force) {
            apply(id, entry);
            return;
        }
        show(Rec.empty("loading"));
        client.lookup(t, true, result => service.received(id, result, entry));
    }

    function received(id, result, stale) {
        if (result.kind === "offline") {
            if (id === _trackId)
                show(stale ? fromEntry(stale) : Rec.empty("offline"));
            return;
        }
        const entry = {
            kind: result.kind,
            record: result.record,
            fetchedAt: Date.now(),
            offsetMs: id === _trackId ? offsetMs : stale ? stale.offsetMs : 0
        };
        cache.write(id, entry);
        if (id === _trackId)
            apply(id, entry);
    }

    function fromEntry(entry) {
        return entry.kind === "hit" ? Rec.fromRecord(entry.record, clock) : Rec.empty("missing"); // i18n: not text
    }

    function apply(id, entry) {
        _entry = entry;
        show(fromEntry(entry));
        prefetcher.run(id);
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
        settings.lyricStrip = on;
    }

    // Mock mode: ok | offline | hang, then looks the track up again.
    function setMockMode(mode) {
        client.setMockMode(mode);
        cache._memory = {};
        resolve(true);
    }

    onTrackChanged: resolve(false)
    onActiveChanged: if (active && lyrics.state === "offline")
        retry()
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

    LyricsPrefetch {
        id: prefetcher

        active: service.active
        api: service.api
        cache: service.cache
        client: service.client
    }

    LyricsSettings {
        id: settings

        mock: service.mock
    }
}
