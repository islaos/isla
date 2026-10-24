pragma ComponentBehavior: Bound

// The NixOS card: the switch's state in the head, its phase with a progress bar while it runs, and nix's error with Dismiss after a failure.
import QtQuick
import qs.control
import qs.control.parts as Control
import qs.glances.kit
import qs.glances.parts
import qs.services.nixos
import qs.services.state
import "words.js" as Words

// The System card's form (HANDOFF card 420: padding 16 top, 12 sides and
// bottom, sections 12 apart). The head icon is `nix`, or back when the
// panel opened it; a failure puts Dismiss at its end (the glance goes, and
// the card with it). Keys: Tab steps between back and Dismiss, Enter or
// Space acts (CardKeys). The group under it shows the phase over a 4 px
// bar: the build or download share while nix counts, the loading bar
// before that and while activating. Once the glance goes (4 s after a
// switch that went well), an open card closes with it.
GlanceCard {
    id: card

    implicitHeight: column.implicitHeight + 16 + 12
    focus: true
    Keys.onPressed: event => event.accepted = keys.handle(event)
    // Each open starts with no stop focused (the ring is keyboard only).
    onShownChanged: {
        keys.current = "";
        if (shown)
            forceActiveFocus();
    }

    CardKeys {
        id: keys

        stops: (card.fromPanel ? ["back"] : []).concat(NixSwitch.needsDismiss ? ["dismiss"] : [])
        onActivated: key => key === "back" ? card.closeRequested() : card.dismiss()
    }

    // The glance goes, and the Connections below close the card with it.
    function dismiss() {
        NixSwitch.dismiss();
    }

    Connections {
        target: NixSwitch

        function onShownChanged() {
            if (!NixSwitch.shown && card.shown)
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
                width: parent.width
                glyph: Theme.glyph.nix
                title: "NixOS"
                sub: Words.title(NixSwitch)
                back: card.fromPanel
                backLabel: card.backLabel
                trailing: NixSwitch.needsDismiss ? dismissButton : null
                focusIndex: keys.index
                onBackRequested: card.closeRequested()
            }
        }
        Section {
            shown: card.shown
            delay: 100

            SwitchProgress {}
        }
    }

    Component {
        id: dismissButton

        Control.PillButton {
            id: button

            small: true
            text: "Dismiss"
            onClicked: card.dismiss()

            function activate() {
                button.press();
            }
        }
    }
}
