// The Settings app's Clipboard and privacy: the clipboard history, keeping copies after the app closes, skipping password managers, Clear history, and the in-use dots on the pill.
import QtQuick
import Quickshell
import qs.control
import qs.control.display
import qs.control.parts
import qs.services.clipboard
import qs.services.state

// HANDOFF "Slice 15", Clipboard and privacy. The history and secret
// switches are state.json keys that isla-clip-store reads on every copy
// (modules/clip-store.sh), so they apply at the next copy. Keep copies is
// wl-clip-persist behind the Nix option `modules.isla.clipboardPersist`
// (on by default): shown, not switched here.
// Clear history takes the pins too. The in-use dots switch writes the
// resting pill's `inUseDots` (IslaSettings), which hides its dots.
// Keyboard stops: the three switches, Clear, then the dots switch.
ControlPage {
    id: page

    readonly property bool persist: Quickshell.env("ISLA_CLIP_PERSIST") === "1"

    sections: [view.keys.group("clip", 3, 1, i => [history, secrets, clear][i].press()), view.keys.group("dots", 1, 1, () => dots.flip())]

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

    // Clear history waits out the toast's Undo (5 s), then wipes; leaving the
    // page or closing the app wipes at once, so a clear is never dropped.
    function clearLater() {
        wipe.restart();
        view.toast("Clipboard history cleared", "Undo", () => wipe.stop());
    }

    Timer {
        id: wipe

        interval: 5000
        onTriggered: Clipboard.clearAll()
    }

    Component.onDestruction: if (wipe.running)
        Clipboard.clearAll()

    Group {
        shown: page.shown
        delay: 80

        SwitchRow {
            id: history

            function press() {
                flip();
            }

            glyph: Theme.glyph.clipboard
            title: "Clipboard history"
            sub: "cliphist, 200 items, in ~/.cache"
            checked: IslaState.saved.clipHistory
            focused: page.view.keys.indexIn("clip") === 0
            onToggled: value => page.set("clipHistory", value)
        }

        SwitchRow {
            title: "Keep copies after the app closes"
            sub: page.persist ? "wl-clip-persist, on in Nix (clipboardPersist)" : "Set clipboardPersist in Nix; applies after the next switch"
            checked: page.persist
            available: false
        }

        SwitchRow {
            id: secrets

            function press() {
                flip();
            }

            title: "Skip password managers"
            sub: "Copies marked secret are never stored"
            checked: IslaState.saved.clipSkipSecrets
            available: IslaState.saved.clipHistory
            focused: page.view.keys.indexIn("clip") === 1
            onToggled: value => page.set("clipSkipSecrets", value)
        }

        InfoRow {
            title: "Clear history"
            sub: "Pinned items too"

            PillButton {
                id: clear

                small: true
                danger: true
                text: "Clear"
                focused: page.view.keys.indexIn("clip") === 2
                onClicked: page.clearLater()
            }
        }
    }

    Group {
        shown: page.shown
        delay: 120

        SwitchRow {
            id: dots

            title: "Show in-use dots on the pill"
            sub: "Microphone, camera and screen sharing"
            checked: IslaState.saved.inUseDots
            focused: page.view.keys.indexIn("dots") === 0
            onToggled: value => page.set("inUseDots", value)
        }
    }
}
