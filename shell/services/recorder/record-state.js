// What record.sh prints, read for Recorder: the state JSON, the recording's `info`, the line the views show, and the note a recording leaves.
.pragma library
.import "../text/names.js" as Names

function parse(text) {
    try {
        return text.trim() === "" ? null : JSON.parse(text);
    } catch (e) {
        return null;
    }
}

// A recording an older record.sh started says `mic` instead of `audio`.
function infoOf(s, audios) {
    return {
        file: s.file,
        monitor: s.monitor,
        region: s.region,
        target: s.target ?? "",
        audio: audios.includes(s.audio) ? s.audio : s.mic ? "mic" : "none",
        started: s.started
    };
}

// "DP-2, with system audio", "Region on DP-2, with mic".
function line(info, audioWords) {
    const where = info.region ? "Region on " + Names.isolate(info.monitor, "a monitor") : Names.safe(info.monitor, "Monitor");
    return where + (audioWords[info.audio] ?? "");
}

// The RecordNotes payload for the final state `s` (null when unreadable).
function note(s) {
    if (s && (s.state === "saved" || s.state === "ended"))
        return {
            saved: true,
            early: s.state === "ended",
            file: s.file
        };
    return {
        saved: false,
        error: s && s.error ? Names.safe(s.error, "The recording ended") : "The recording ended"
    };
}
