// Isla's own "Queued by you" list: persisted, reorderable, undoable, fed to Spotify one song at a time near the end of a track or on Next.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify.service

// The Web API queue is add-only (POST /me/player/queue: no remove, no
// reorder), so Isla keeps the songs you queue itself and hands Spotify only
// the head, when the current track has under 15 s left or on Next. A song
// handed over leaves this list: Spotify can't give it back.
Scope {
    id: store

    required property SpotifyApi api
    required property PlaybackState playback
    required property PlayerCommands commands
    required property bool mock
    property bool ready: false

    readonly property string path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + (mock ? "/isla/spotify-queue-mock.json" : "/isla/spotify-queue.json")

    // Rows as the browser draws them: { kind, key, uri, title, subtitle, image, meta }.
    property var rows: []
    // The list before the last change, for one step of undo; null when none.
    property var _before: null
    readonly property bool canUndo: _before !== null
    // The track during which the head was handed to Spotify.
    property string _fedDuring: ""
    property int _serial: 0

    readonly property string trackUri: playback.track ? playback.track.uri : ""

    function entry(row) {
        _serial++;
        return {
            kind: row.kind || "track",
            key: "q:" + Date.now() + ":" + _serial,
            uri: row.uri,
            title: row.title || "",
            subtitle: row.subtitle || "",
            image: row.image || "",
            meta: row.meta || ""
        };
    }

    function commit(next, undoable) {
        _before = undoable ? rows : null;
        rows = next;
        file.setText(JSON.stringify({ rows: next }));
        schedule();
    }

    function replace(list) {
        _fedDuring = "";
        commit((list || []).filter(r => r && r.uri).map(entry), false);
    }

    function append(row) {
        if (!ready || !row || !row.uri)
            return;
        commit(rows.concat([entry(row)]), true);
        commands.say("Added to the queue", "ok", "playlistPlus", 2000);
    }

    // Moves row `index` by `delta` places; false when it can't move.
    function move(index, delta) {
        const to = index + delta;
        if (index < 0 || index >= rows.length || to < 0 || to >= rows.length || delta === 0)
            return false;
        const next = rows.slice();
        next.splice(to, 0, next.splice(index, 1)[0]);
        commit(next, true);
        return true;
    }

    function remove(index) {
        if (index < 0 || index >= rows.length)
            return;
        commit(rows.filter((r, i) => i !== index), true);
        commands.say("Removed from the queue", "info", "playlistRemove", 4000);
    }

    function undo() {
        if (_before === null)
            return;
        commit(_before, false);
        commands.clearNotice("Removed from the queue");
    }

    // Hands the head to Spotify; then() runs once Spotify answered.
    function feed(then) {
        const head = rows[0];
        _fedDuring = trackUri;
        commands.command("POST", "/me/player/queue", { uri: head.uri }, null, ok => {
            if (ok)
                store.commit(store.rows.filter(r => r.key !== head.key), false);
            if (then)
                then();
            return false;
        });
    }

    // Next: hand the head over first (unless it already went during this
    // track), then skip onto it.
    function next(skip) {
        if (rows.length > 0 && _fedDuring !== trackUri)
            feed(skip);
        else
            skip();
    }

    // Arms the feed for 15 s before the current track ends. Runs after the
    // snapshot is applied (a new track arrives before its position).
    function schedule() {
        Qt.callLater(arm);
    }

    function arm() {
        feedTimer.stop();
        if (rows.length === 0 || !playback.track || !playback.isPlaying || _fedDuring === trackUri || playback.progressStamp === 0)
            return;
        const elapsed = playback.progressBase + (Date.now() - playback.progressStamp);
        feedTimer.interval = Math.max(1, playback.track.durationMs - elapsed - 15000);
        feedTimer.start();
    }

    function load() {
        try {
            const saved = JSON.parse(file.text());
            rows = Array.isArray(saved.rows) ? saved.rows.filter(r => r && r.uri) : [];
        } catch (e) {
            rows = [];
        }
        schedule();
    }

    Connections {
        target: store.playback

        function onTrackChanged() {
            store.schedule();
        }
        function onIsPlayingChanged() {
            store.schedule();
        }
        function onProgressBaseChanged() {
            store.schedule();
        }
    }

    Timer {
        id: feedTimer

        onTriggered: {
            if (store.rows.length > 0 && store._fedDuring !== store.trackUri)
                store.feed(null);
        }
    }

    FileView {
        id: file

        path: store.path
        printErrors: false
        atomicWrites: true
        onLoaded: store.load()
    }
}
