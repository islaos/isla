pragma Singleton
pragma ComponentBehavior: Bound

// Apps recording a microphone (PipeWire capture streams that read a source), when each began, the sources they read, and muting them; for the Control center's "In use" group.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "audio.js" as Words

// Follows PipeWire's node and link lists, never polls: a change schedules
// one update after the event (Qt.callLater), never inside it. A binding
// over the list re-entered itself while PipeWire was still delivering a
// change (a config reload tearing trackers down), and Quickshell then
// crashed handling an unbound node's info.
//
// Every Stream/Input/Audio node is a `candidate`. Quickshell fills a
// node's properties only once something binds it, so the candidates are
// bound here (PwObjectTracker) and each one's properties arriving
// schedules another update. A candidate counts when it is no monitor: not
// marked as one (stream.monitor, stream.capture.sink, the Monitor
// category: peak meters, Isla's own level meter) and not linked from an
// output (a recorder pointed at a sink's monitor: cava, OBS desktop
// audio, EasyEffects). `since` keeps when each stream first showed, by
// node id; SystemStatus reads `streams` from startup, so that is when the
// capture began.
Singleton {
    id: root

    property var candidates: []
    property var streams: []
    property var since: ({})
    // Every source an in-use stream reads, bound (PwObjectTracker) so its
    // mute is live.
    property var sources: []
    // Each in-use stream's sources by node id, set in update() so views
    // never read the link list inside a binding.
    property var sourcesById: ({})

    // Every source in use muted; false with none.
    readonly property bool allMuted: sources.length > 0 && sources.every(s => s.audio && s.audio.muted)

    // Mutes every source in use, or unmutes them all when all are muted.
    // Returns "muted" when every source got the mute, "unmuted", or ""
    // when there was nothing to do (no stream has linked yet, or a source
    // without its audio bound).
    function toggleMute() {
        if (sources.length === 0 || sources.some(s => !s.audio))
            return "";
        const mute = !allMuted;
        for (const s of sources)
            s.audio.muted = mute;
        return mute ? "muted" : "unmuted"; // i18n: not text
    }

    // The links into `stream`, by the node feeding each.
    function feeds(stream) {
        return Pipewire.linkGroups.values.filter(g => g.target === stream && g.source).map(g => g.source);
    }

    // The sources (microphones, a USB interface's duplex node) `stream`
    // reads, deduplicated; empty before it links.
    function sourcesOf(stream) {
        const out = [];
        for (const n of feeds(stream))
            if ((n.type === PwNodeType.AudioSource || n.type === PwNodeType.AudioDuplex) && !out.includes(n))
                out.push(n);
        return out;
    }

    // Marked as a monitor, or fed by outputs only (a recorder on a sink's
    // monitor). A stream reading any source, a duplex interface included,
    // is a microphone use.
    function isMonitor(node) {
        if (Words.prop(node, "stream.monitor") === "true" || Words.prop(node, "stream.capture.sink") === "true" || Words.prop(node, "media.category") === "Monitor") // i18n: not text
            return true;
        const from = feeds(node);
        return from.some(n => n.type === PwNodeType.AudioSink) && !from.some(n => n.type === PwNodeType.AudioSource || n.type === PwNodeType.AudioDuplex);
    }

    function update() {
        const all = Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioInStream);
        if (all.length !== candidates.length || all.some((n, i) => n !== candidates[i]))
            candidates = all;
        const next = all.filter(n => !isMonitor(n));
        const seen = {};
        const now = Date.now();
        for (const s of next)
            seen[s.id] = since[s.id] ?? now;
        since = seen;
        if (next.length !== streams.length || next.some((s, i) => s !== streams[i]))
            streams = next;
        const used = [];
        const byId = {};
        for (const s of next) {
            byId[s.id] = sourcesOf(s);
            for (const src of byId[s.id])
                if (!used.includes(src))
                    used.push(src);
        }
        sourcesById = byId;
        if (used.length !== sources.length || used.some((s, i) => s !== sources[i]))
            sources = used;
    }

    function schedule() {
        Qt.callLater(update);
    }

    function sinceOf(stream) {
        const at = since[stream.id];
        return at ? Qt.formatTime(new Date(at), "HH:mm") : ""; // i18n: not text
    }

    Component.onCompleted: schedule()

    Connections {
        target: Pipewire.nodes

        function onValuesChanged() {
            root.schedule();
        }
    }

    Connections {
        target: Pipewire.linkGroups

        function onValuesChanged() {
            root.schedule();
        }
    }

    PwObjectTracker {
        objects: root.candidates.concat(root.sources)
    }

    Instantiator {
        model: root.candidates

        delegate: Connections {
            id: watch

            required property var modelData

            target: watch.modelData

            function onPropertiesChanged() {
                root.schedule();
            }
        }
    }
}
