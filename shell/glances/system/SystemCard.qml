pragma ComponentBehavior: Bound

// The System card: the head with uptime and load and Open btop, the CPU, GPU, Memory and Disks tiles, network, temperatures and top processes.
import QtQuick
import qs.control
import qs.control.parts as Control
import qs.glances.kit
import qs.glances.parts
import qs.glances.system.card
import qs.services.sampler
import qs.services.state
import "format.js" as Format

// HANDOFF slice 6, card 420: padding 16 top, 12 sides and bottom,
// sections 12 apart, revealed with the card stagger. The head has the back
// button when the panel opened it (the hub tile), else the `chip` head
// icon (Super+M). Everything samples every second while the card shows,
// the processes every 2 s; nothing once it closes.
GlanceCard {
    id: card

    implicitHeight: column.implicitHeight + 16 + 12

    SamplerWatch {
        active: card.shown
        kinds: ["cpu", "disks", "gpu", "load", "memory", "network", "processes", "sensors"]
        interval: 1000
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
                glyph: Theme.glyph.chip
                title: qsTrId("glances.systemCard.system")
                back: card.fromPanel
                backLabel: card.backLabel
                // A no-break space until the first sample: the line keeps
                // its height, so the title never moves when it arrives.
                sub: Format.headLine(Sampler.load) || "\u00a0"
                trailing: btop
                onBackRequested: card.closeRequested()
            }
        }
        Section {
            shown: card.shown
            delay: 100

            CardTiles {
                width: parent.width
            }
        }
        Section {
            shown: card.shown
            delay: 140

            NetworkGroup {
                width: parent.width
            }
        }
        Section {
            shown: card.shown
            delay: 180

            TempsGroup {
                width: parent.width
            }
        }
        Section {
            shown: card.shown
            delay: 220

            ProcessGroup {
                width: parent.width
            }
        }
    }

    Component {
        id: btop

        Control.PillButton {
            small: true
            text: qsTrId("glances.systemCard.openBtop")
            onClicked: {
                SystemActions.openBtop();
                if (card.inBubble)
                    card.closeRequested();
                else
                    card.deck?.close("action");
            }

            function activate() {
                press();
            }
        }
    }
}
