// The launcher's screen recorder results: one Stop recording while one runs; else per kind, one with the remembered audio (the keys'), then one per other audio, which the keys then keep.
import QtQuick
import qs.services.recorder
import qs.services.state
import "../../services/guide/features.js" as Registry
import "../../services/i18n/fill.js" as Fill
import "recorder.js" as Names

// Their names and lines are the registry's. A def is SystemResults'.
QtObject {
    id: recording

    // An audio choice in a result's title.
    readonly property var titles: ({
            //: A recording's name and the audio it takes.
            none: qsTrId("launcher.recorderResults.withoutSound"),
            mic: qsTrId("launcher.recorderResults.withTheMicrophone"),
            system: qsTrId("launcher.recorderResults.withSystemAudio"),
            both: qsTrId("launcher.recorderResults.withSystemAudioAndThe")
        })
    // What the remembered audio adds to a line.
    readonly property var kept: ({
            none: "",
            mic: qsTrId("launcher.recorderResults.withMic"),
            system: qsTrId("launcher.recorderResults.withSystemAudio2"),
            both: qsTrId("launcher.recorderResults.withSystemAudioAndMic")
        })
    // The words each audio answers to.
    readonly property var words: ({
            none: qsTrId("launcher.recorderResults.silentMute"),
            mic: qsTrId("launcher.recorderResults.microphoneMicVoiceSound"),
            system: qsTrId("launcher.recorderResults.systemAudioSoundDesktopSpeakers"),
            both: qsTrId("launcher.recorderResults.systemAudioSoundDesktopSpeakersMicrophone")
        })
    readonly property var english: ({
            // i18n: not text
            none: "silent mute",
            // i18n: not text
            mic: "microphone mic voice sound",
            // i18n: not text
            system: "system audio sound desktop speakers",
            // i18n: not text
            both: "system audio sound desktop speakers microphone mic voice"
        })
    readonly property var defs: Recorder.recording ? [
        {
            title: qsTrId("launcher.recorderResults.stopRecording"),
            english: Names.STOP,
            sub: qsTrId("launcher.recorderResults.savesItToVideosIsla"),
            glyph: Theme.glyph.stop,
            //: Search words of Stop recording.
            // i18n: not text
            words: "record recording screen video capture stop save " + qsTrId("launcher.recorderResults.recordRecordingScreenVideoCapture"),
            act: () => {
                IslaState.closeLauncher();
                Recorder.stop();
            }
        }
    ] : records("record-monitor", "monitor").concat(records("record-region", "region"))

    function records(id, kind) {
        const e = Registry.byId(id, IslaState.featureView);
        const last = Recorder.audio;
        const others = Recorder.audios.filter(a => a !== last).map(a => record(e, {
                title: Fill.fill(titles[a], [Registry.text(e.name)]),
                english: Names.english(e.name, a),
                sub: qsTrId("launcher.recorderResults.theRecordKeysKeepThis").arg(Registry.text(e.line))
            }, a, () => Recorder.choose(kind, a)));
        return [record(e, {
                title: Registry.text(e.name),
                english: e.name,
                sub: Registry.text(e.line) + kept[last] + (Registry.keyText(e) ? " (" + Registry.keyText(e) + ")" : "")
            }, last, () => Recorder.start(kind, "last"))].concat(others);
    }

    function record(e, names, audio, act) {
        return Object.assign(names, {
            glyph: Theme.glyph[e.glyph],
            words: [e.words, Registry.text(e.words), english[audio], words[audio]].join(" "),
            act: act
        });
    }
}
