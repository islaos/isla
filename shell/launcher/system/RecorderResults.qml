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
            none: qsTr("%1 without sound"),
            mic: qsTr("%1 with the microphone"),
            system: qsTr("%1 with system audio"),
            both: qsTr("%1 with system audio and the microphone")
        })
    // What the remembered audio adds to a line.
    readonly property var kept: ({
            none: "",
            mic: qsTr(", with mic"),
            system: qsTr(", with system audio"),
            both: qsTr(", with system audio and mic")
        })
    // The words each audio answers to.
    readonly property var words: ({
            none: qsTr("silent mute"),
            mic: qsTr("microphone mic voice sound"),
            system: qsTr("system audio sound desktop speakers"),
            both: qsTr("system audio sound desktop speakers microphone mic voice")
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
            title: qsTr("Stop recording"),
            english: Names.STOP,
            sub: qsTr("Saves it to Videos/Isla"),
            glyph: Theme.glyph.stop,
            //: Search words of Stop recording.
            // i18n: not text
            words: "record recording screen video capture stop save " + qsTr("record recording screen video capture stop save"),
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
                sub: qsTr("%1; the record keys keep this audio").arg(Registry.text(e.line))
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
