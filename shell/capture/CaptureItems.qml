// The rows of Capture's two pick lists; a choice Nix sets (modules.isla.settings) is disabled and the list says so.
import QtQuick
import qs.services.annotate
import qs.services.capture
import qs.services.recorder
import qs.services.state
import qs.ui
import "../services/capture/folders.js" as Folders

QtObject {
    id: lists

    // `item` for the state.json key `key`.
    function keyed(key, item) {
        return Object.assign(item, {
            enabled: !IslaState.nixSets(key)
        });
    }

    function note(keys) {
        return keys.some(k => IslaState.nixSets(k)) ? [
            {
                header: qsTrId("capture.captureItems.setInTheNixConfiguration")
            }
        ] : [];
    }

    function audio() {
        const pick = (a, text, glyph, size) => keyed("recordAudio", {
                text: text,
                glyph: glyph,
                glyphSize: size || 16,
                checked: Recorder.audio === a,
                action: () => Recorder.remember(a)
            });
        return [
            {
                header: qsTrId("capture.captureItems.audio")
            },
            pick("none", qsTrId("capture.captureItems.noSound"), Theme.glyph.volumeOff), pick("mic", qsTrId("capture.captureItems.microphone"), Theme.glyph.microphone), pick("system", qsTrId("capture.captureItems.systemAudio"), Theme.glyph.volumeHigh), pick("both", qsTrId("capture.captureItems.systemAudioAndMicrophone"), Theme.glyph.speakerMic, 10),
            {
                header: qsTrId("capture.captureItems.systemAudioIsWhatThe")
            },
            {
                header: qsTrId("capture.captureItems.theRecordKeysUseThis")
            }
        ].concat(note(["recordAudio"]));
    }

    function delayItem(seconds, text) {
        return keyed("captureDelay", {
            text: text,
            glyph: Theme.glyph.timer,
            checked: Capture.delay === seconds,
            action: () => Capture.setPref("captureDelay", seconds)
        });
    }

    function pointerItem(key) {
        return keyed(key, {
            text: qsTrId("capture.captureItems.showThePointer"),
            glyph: Theme.glyph.pointer,
            checked: Capture.pointer,
            action: () => Capture.setPref(key, !Capture.pointer)
        });
    }

    function folderItem(key) {
        return keyed(key, {
            text: qsTrId("capture.captureItems.saveTo").arg(Capture.folderLabel),
            glyph: Theme.glyph.folder,
            sub: () => Folders.keys(Capture.folderKind).map(k => ({
                            text: Folders.label(Capture.folderKind, k),
                            checked: k === Capture.folderKey,
                            action: () => Capture.setPref(key, k)
                        }))
        });
    }

    function lastItems(recording) {
        const last = recording ? Recorder.lastFile : Annotate.lastSaved;
        return last === "" ? [] : [
            {
                separator: true
            },
            {
                text: qsTrId("capture.captureItems.last").arg(last.split("/").pop().replace(/\.[^.]+$/, "")),
                glyph: recording ? Theme.glyph.recordCircle : Theme.glyph.image,
                action: Capture.openLast
            }
        ];
    }

    function options() {
        const recording = Capture.mode === "record";
        const pointer = recording ? "recordPointer" : "capturePointer";
        const folder = recording ? "recordFolder" : "captureFolder";
        return [
            {
                header: qsTrId("capture.captureItems.delay")
            },
            delayItem(0, qsTrId("capture.captureItems.off")), delayItem(3, qsTrId("capture.captureItems.3Seconds")), delayItem(10, qsTrId("capture.captureItems.10Seconds")),
            {
                separator: true
            },
            pointerItem(pointer), folderItem(folder)].concat(note(["captureDelay", pointer, folder]), lastItems(recording));
    }
}
