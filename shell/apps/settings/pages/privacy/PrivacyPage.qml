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

    readonly property bool persist: Quickshell.env("ISLA_CLIP_PERSIST") === "1" // i18n: not text

    sections: [view.keys.group("clip", 3, 1, i => [history, secrets, clear][i].press()), view.keys.group("dots", 1, 1, () => dots.flip())]

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

    // Clear history waits out the toast's Undo (5 s), then wipes; leaving the
    // page or closing the app wipes at once, so a clear is never dropped.
    function clearLater() {
        wipe.restart();
        view.toast(qsTrId("settings.privacyPage.clipboardHistoryCleared"), qsTrId("settings.privacyPage.undo"), () => wipe.stop());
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
            nixKey: "clipHistory" // i18n: not text
            title: qsTrId("settings.privacyPage.clipboardHistory")
            sub: qsTrId("settings.privacyPage.cliphist200ItemsInCache")
            checked: IslaState.saved.clipHistory
            focused: page.view.keys.indexIn("clip") === 0
            onToggled: value => page.set("clipHistory", value)
        }

        SwitchRow {
            title: qsTrId("settings.privacyPage.keepCopiesAfterTheApp")
            sub: page.persist ? qsTrId("settings.privacyPage.wlClipPersistOnIn") : qsTrId("settings.privacyPage.setClipboardpersistInNixApplies")
            checked: page.persist
            available: false
        }

        SwitchRow {
            id: secrets

            function press() {
                flip();
            }

            nixKey: "clipSkipSecrets" // i18n: not text
            title: qsTrId("settings.privacyPage.skipPasswordManagers")
            sub: qsTrId("settings.privacyPage.copiesMarkedSecretAreNever")
            checked: IslaState.saved.clipSkipSecrets
            available: IslaState.saved.clipHistory
            focused: page.view.keys.indexIn("clip") === 1
            onToggled: value => page.set("clipSkipSecrets", value)
        }

        InfoRow {
            title: qsTrId("settings.privacyPage.clearHistory")
            sub: qsTrId("settings.privacyPage.pinnedItemsToo")

            PillButton {
                id: clear

                small: true
                danger: true
                text: qsTrId("settings.privacyPage.clear")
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

            nixKey: "inUseDots" // i18n: not text
            title: qsTrId("settings.privacyPage.showInUseDotsOn")
            sub: qsTrId("settings.privacyPage.microphoneCameraAndScreenSharing")
            checked: IslaState.saved.inUseDots
            focused: page.view.keys.indexIn("dots") === 0
            onToggled: value => page.set("inUseDots", value)
        }
    }
}
