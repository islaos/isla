// Capture's pick lists over the screen, under the bar button that opened them: the recording's audio, and Options (Delay, Show the pointer, Save to, the last capture).
import QtQuick
import qs.services.annotate
import qs.services.capture
import qs.services.recorder
import qs.services.state
import qs.ui
import "../services/capture/folders.js" as Folders

// A ContextMenu (keys, the Save to submenu, a press outside closes it) on
// Annotate's layer, which takes the whole monitor anyway; it opens as
// Capture.menu names one and gives the keyboard back to the layer when
// it closes.
Item {
    id: host

    signal done

    function audioItems() {
        const pick = (a, text, glyph, size) => ({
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
        ];
    }

    function delayItem(seconds, text) {
        return {
            text: text,
            glyph: Theme.glyph.timer,
            checked: Capture.delay === seconds,
            action: () => Capture.setPref("captureDelay", seconds)
        };
    }

    function optionItems() {
        const recording = Capture.mode === "record";
        const kind = Capture.folderKind;
        const last = recording ? Recorder.lastFile : Annotate.lastSaved;
        const items = [
            {
                header: "Delay"
            },
            delayItem(0, "Off"), delayItem(3, "3 seconds"), delayItem(10, "10 seconds"),
            {
                separator: true
            },
            {
                text: "Show the pointer",
                glyph: Theme.glyph.pointer,
                checked: Capture.pointer,
                action: () => Capture.setPref(recording ? "recordPointer" : "capturePointer", !Capture.pointer)
            },
            {
                text: "Save to " + Capture.folderLabel,
                glyph: Theme.glyph.folder,
                sub: () => Folders.keys(kind).map(k => ({
                            text: Folders.label(kind, k),
                            checked: k === Capture.folderKey,
                            action: () => Capture.setPref(recording ? "recordFolder" : "captureFolder", k)
                        }))
            }
        ];
        if (last !== "")
            items.push({
                separator: true
            }, {
                text: "Last: " + last.split("/").pop().replace(/\.[^.]+$/, ""),
                glyph: recording ? Theme.glyph.recordCircle : Theme.glyph.image,
                action: Capture.openLast
            });
        return items;
    }

    ContextMenu {
        id: menu

        panelWidth: 280
        onClosed: {
            Capture.menu = "";
            host.done();
        }
    }

    Connections {
        target: Capture

        function onMenuChanged() {
            if (Capture.menu === "") {
                menu.close();
                return;
            }
            const items = Capture.menu === "audio" ? host.audioItems() : host.optionItems();
            menu.popup(Capture.menuX - menu.panelWidth / 2, 60, items);
        }
    }
}
