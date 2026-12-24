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
                header: qsTr("Set in the Nix configuration")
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
                header: "Audio"
            },
            pick("none", "No sound", Theme.glyph.volumeOff),
            pick("mic", "Microphone", Theme.glyph.microphone),
            pick("system", "System audio", Theme.glyph.volumeHigh),
            pick("both", "System audio and microphone", Theme.glyph.speakerMic, 10),
            {
                header: "System audio is what the speakers play."
            },
            {
                header: "The record keys use this too."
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
            text: "Show the pointer",
            glyph: Theme.glyph.pointer,
            checked: Capture.pointer,
            action: () => Capture.setPref(key, !Capture.pointer)
        });
    }

    function folderItem(key) {
        return keyed(key, {
            text: "Save to " + Capture.folderLabel,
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
                text: "Last: " + last.split("/").pop().replace(/\.[^.]+$/, ""),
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
                header: "Delay"
            },
            delayItem(0, "Off"), delayItem(3, "3 seconds"), delayItem(10, "10 seconds"),
            { separator: true },
            pointerItem(pointer), folderItem(folder)
        ].concat(note(["captureDelay", pointer, folder]), lastItems(recording));
    }
}
