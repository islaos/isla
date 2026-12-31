// What record.sh prints, read for Recorder: the state JSON, the recording's `info`, the line the views show, and the note a recording leaves.
.pragma library
.import "../text/names.js" as Names

// The shell's own reasons: kept in English in the note, translated when shown.
const NO_REGION = QT_TRID_NOOP("recorder.recordState.couldNotSelectARegion");
const NO_MONITOR = QT_TRID_NOOP("recorder.recordState.noMonitorToRecord");
const NOT_STARTED = QT_TRID_NOOP("recorder.recordState.couldNotStartRecording");
const ENDED = QT_TRID_NOOP("recorder.recordState.theRecordingEnded");

// The recorder's own last line stays as it came.
function said(error) {
    return [NO_REGION, NO_MONITOR, NOT_STARTED, ENDED].includes(error) ? qsTrId(error) : error;
}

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
        started: s.started,
    };
}

// "DP-2, with system audio", "Region on DP-2, with mic".
function line(info) {
    const where = info.region
        ? qsTrId("recorder.recordState.regionOn").replace("%1", () =>
              Names.isolate(info.monitor, qsTrId("recorder.recordState.aMonitor"))
          )
        : Names.safe(info.monitor, qsTrId("recorder.recordState.monitor"));
    const sentences = {
        mic: qsTrId("recorder.recordState.withMic"),
        system: qsTrId("recorder.recordState.withSystemAudio"),
        both: qsTrId("recorder.recordState.withSystemAudioAndMic"),
    };
    return (sentences[info.audio] ?? "%1").replace("%1", () => where);
}

// The RecordNotes payload for the final state `s` (null when unreadable).
function note(s) {
    if (s && (s.state === "saved" || s.state === "ended"))
        return {
            saved: true,
            early: s.state === "ended",
            file: s.file,
        };
    return {
        saved: false,
        error: s && s.error ? Names.safe(s.error, ENDED) : ENDED,
    };
}
