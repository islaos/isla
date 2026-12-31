pragma ComponentBehavior: Bound

// The NixOS card: the switch's state in the head, Switch with the last result at rest, the phase with a progress bar, the log and Cancel while it runs, and how it ended with Dismiss after a failure.
import QtQuick
import qs.control
import qs.control.parts as Control
import qs.glances.kit
import qs.glances.nixos.card
import qs.glances.parts
import qs.services.nixos
import qs.services.state
import "words.js" as Words

// The System card's form (HANDOFF card 420: padding 16 top, 12 sides and
// bottom, sections 12 apart). The head icon is `nix`, or back when the
// panel opened it; a failure puts Dismiss at its end. Under it one group:
// at rest a line and Switch (IdleGroup); once a switch runs or ended, the
// phase over a 4 px bar or the result (SwitchProgress), with its foot
// (Show log, Copy log, Cancel or Try again) and the log panel when open.
// Switch is one deliberate click with no confirm: nothing changes on the
// system before polkit's dialog takes the password for the activation,
// and Cancel stops the build before that. Keys: Tab steps between back,
// Dismiss and the group's buttons, Enter or Space acts (CardKeys). The
// card closes with the glance (a terminal's switch that went well, on a
// host without a command), else it stays and shows the rest form.
GlanceCard {
    id: card

    readonly property string view: Words.view(NixSwitch)
    readonly property bool hasLog: view !== "idle" && NixSwitch.ownRun
    readonly property var bodyStops: view === "idle" ? ["switch"] : [].concat(hasLog ? ["log"] : [], hasLog && SwitchLog.shown ? ["copy"] : [], NixSwitch.cancellable ? ["cancel"] : [], NixSwitch.state === "failed" && NixSwitch.canSwitch ? ["retry"] : [])

    implicitHeight: column.implicitHeight + 16 + 12
    focus: true
    Keys.onPressed: event => event.accepted = keys.handle(event)
    // Each open starts with no stop focused (the ring is keyboard only).
    // While the dialog asks for this switch's password, its field keeps
    // the keys; the card takes them back once the island has them again.
    onShownChanged: {
        keys.current = "";
        if (shown && !NixSwitch.holdsIsland)
            forceActiveFocus();
    }

    CardKeys {
        id: keys

        stops: (card.fromPanel ? ["back"] : []).concat(NixSwitch.needsDismiss ? ["dismiss"] : [], card.bodyStops)
        onActivated: key => card.act(key)
    }

    function act(key) {
        switch (key) {
        case "back":
            card.closeRequested();
            break;
        case "dismiss":
            NixSwitch.dismiss();
            break;
        case "switch":
        case "retry":
            NixSwitch.start();
            break;
        case "log":
            SwitchLog.shown = !SwitchLog.shown;
            break;
        case "copy":
            SwitchLog.copy();
            break;
        case "cancel":
            NixSwitch.cancel();
            break;
        }
    }

    Connections {
        target: NixSwitch

        function onHoldsIslandChanged() {
            if (!NixSwitch.holdsIsland && card.shown)
                card.forceActiveFocus();
        }

        function onShownChanged() {
            if (!NixSwitch.shown && !SwitchRun.available && card.shown)
                card.closeRequested();
        }
    }

    Column {
        id: column

        x: 12
        y: 16
        width: card.width - 24
        spacing: 12

        Section {
            shown: card.shown
            delay: 60

            ControlHead {
                id: head

                width: parent.width
                glyph: Theme.glyph.nix
                title: "NixOS" // i18n: not text
                sub: Words.sub(NixSwitch)
                back: card.fromPanel
                backLabel: card.backLabel
                trailing: NixSwitch.needsDismiss ? dismissButton : null
                focusIndex: keys.index < head.stops ? keys.index : -1
                onBackRequested: card.closeRequested()
            }
        }
        Section {
            shown: card.shown
            delay: 100

            IdleGroup {
                visible: card.view === "idle"
                focusKey: keys.focusKey
                onActed: key => card.act(key)
            }
            SwitchProgress {
                visible: card.view !== "idle"
                hasLog: card.hasLog
                logOpen: card.hasLog && SwitchLog.shown && card.shown
                focusKey: keys.focusKey
                onActed: key => card.act(key)
            }
        }
    }

    Component {
        id: dismissButton

        Control.PillButton {
            id: button

            small: true
            text: qsTrId("glances.nixosCard.dismiss")
            onClicked: NixSwitch.dismiss()

            function activate() {
                button.press();
            }
        }
    }
}
