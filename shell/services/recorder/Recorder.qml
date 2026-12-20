pragma Singleton

// The screen recorder: a region or the focused monitor recorded by gpu-screen-recorder through record.sh, outside the island, and its state for the live glance, found again when the island starts.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.island
import qs.services.state
import qs.services.tools
import "../capture/folders.js" as Folders
import "record-state.js" as State

// record.sh runs the recorder in a unit of its own (or its own session),
// so a restarted island finds it again: attach() asks once at start. While
// one records, `waiter` blocks on record.sh's lock (no CPU, no polling)
// and reports how it ended; nothing else runs here. Stop is SIGINT, so the
// file is finalized. A start goes through ToolRun ("record"), held until
// the region is chosen (or the monitor named): a selection never overlaps
// the color picker's or text from a region's, and the launcher has left
// the screen before it starts. A recording that runs holds nothing.
// The monitor's name and the recorder's last line pass through State (record-state.js,
// whose Names is the shared cleaner) before any view shows them.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("record.sh").toString().replace(/^file:\/\//, "")
    // "idle", "picking" (the region selection), "starting", "recording" or
    // "stopping" (saving).
    property string phase: "idle"
    readonly property bool recording: phase === "recording" || phase === "stopping"
    // While recording: { file, monitor, region, target (the monitor's name
    // or WxH+X+Y), audio, started (ms) }.
    property var info: null
    // The last recording saved, for Capture's Options.
    property string lastFile: ""
    // The audio a recording takes: "none", "mic" (the default input),
    // "system" (the default output) or "both" mixed. `audio` is the
    // remembered one (state.json's recordAudio, "system" by default),
    // which the keys record with; a choice in the launcher keeps it.
    readonly property var audios: ["none", "mic", "system", "both"]
    readonly property string audio: audios.includes(IslaState.saved.recordAudio) ? IslaState.saved.recordAudio : "system"
    readonly property var audioWords: ({
            none: "",
            mic: ", with mic",
            system: ", with system audio",
            both: ", with system audio and mic"
        })
    // "DP-2, with system audio", "Region on DP-2, with mic".
    readonly property string line: info ? State.line(info, audioWords) : ""

    function attach() {
        cmd.run("bash \"$1\" status", [script], (code, out) => {
            const s = State.parse(out);
            if (s && s.state === "recording" && phase === "idle")
                follow(s);
        });
    }

    // `kind` "region" (the selection first) or "monitor" (the focused
    // one), `audio` one of audios or "last" (the remembered one; anything
    // else is none); false while a recording runs or starts, or another
    // screen tool runs.
    function start(kind, audio) {
        return enter(audio, sound => launcher.begin(kind, sound));
    }

    // A region or monitor Capture already chose: `target` a monitor's name
    // or WxH+X+Y in layout coordinates, on `monitor`.
    function startAt(target, monitor, audio) {
        return enter(audio, sound => {
            ToolRun.finish();
            launcher.launch(target, monitor, sound);
        });
    }

    // Takes the one start allowed at a time and runs `go(audio)` once
    // ToolRun grants the screen.
    function enter(audio, go) {
        if (phase !== "idle")
            return false;
        const sound = soundOf(audio);
        phase = "starting";
        if (ToolRun.start("record", () => go(sound)))
            return true;
        phase = "idle";
        return false;
    }

    function soundOf(audio) {
        return audio === "last" ? root.audio : audios.includes(audio) ? audio : "none";
    }

    // A start the user chose the audio for: that audio is remembered for
    // the keys once it starts.
    function choose(kind, audio) {
        if (start(kind, audio))
            remember(audio);
    }

    function remember(audio) {
        if (audios.includes(audio) && audio !== root.audio)
            IslaState.file.batch(() => IslaState.setIslandPref("recordAudio", audio));
    }

    function stop() {
        if (phase !== "recording")
            return;
        phase = "stopping";
        cmd.run("bash \"$1\" stop >/dev/null", [script], () => {});
    }

    // A key's toggle: stops the recording, else starts `kind`.
    function toggle(kind, audio) {
        if (recording)
            stop();
        else
            start(kind, audio);
    }

    // A recording never runs unseen: fresh or found again after the island
    // restarted, every island with nothing open rests on it (a live glance
    // otherwise waits for the idle return, which never fires from Home at
    // rest). The resting pill's danger dot (InUseDots) covers the rest: a
    // swipe back to Home, an island busy now, a monitor plugged in later.
    function follow(s) {
        info = State.infoOf(s, audios);
        phase = "recording";
        waiter.running = true;
        Qt.callLater(() => {
            for (const d of Decks.all)
                if (d.temps.passive)
                    d.home.rest();
        });
    }

    function finish(text) {
        const s = State.parse(text);
        info = null;
        phase = "idle";
        if (s && (s.state === "saved" || s.state === "ended"))
            lastFile = s.file;
        RecordNotes.show(State.note(s));
    }

    // A start that never recorded; "" for a cancelled selection.
    function fail(error) {
        phase = "idle";
        if (error !== "")
            RecordNotes.show({
                saved: false,
                error: error
            });
    }

    CommandQueue {
        id: cmd
    }

    RecordLaunch {
        id: launcher

        rec: root
        queue: cmd
    }

    // Blocks until the recording ends (record.sh holds a lock while it
    // runs), then prints how it ended.
    Process {
        id: waiter

        command: ["bash", root.script, "wait"]
        stdout: StdioCollector {
            onStreamFinished: root.finish(text)
        }
    }
}
