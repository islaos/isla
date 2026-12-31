// The NixOS card's group once a switch runs: the phase with its counts over a progress bar, the password wait, how it ended, its foot (Show log, Copy log, Cancel, Try again) and the log panel.
import QtQuick
import qs.control.states
import qs.glances.nixos.card
import qs.services.nixos
import qs.services.state
import qs.ui
import "words.js" as Words

// Raised, radius 22, padding 16, 12 between. The bar is the build (or
// download) share while nix counts, easing 200 ms to each new count (one
// animation per change, nothing at rest); the indeterminate loading bar
// while it evaluates, waits for the password or activates. The error is
// nix's own words, cleaned by the helper (no colours, no "error:") and cut
// before its store paths; without them the log's first error. Once the
// activation starts Cancel is gone and a line says why: stopping it
// halfway would leave the system between generations.
Item {
    id: group

    // The switch is the island's own, so it has a log to show.
    property bool hasLog: false
    property bool logOpen: false
    property string focusKey: ""

    signal acted(string key)

    width: parent ? parent.width : 0
    implicitHeight: content.implicitHeight + 32

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
    }

    Column {
        id: content

        x: 16
        y: 16
        width: group.width - 32
        spacing: 12

        Row {
            spacing: 8
            visible: NixSwitch.state !== "failed"

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: Theme[Words.tone(NixSwitch)]
                text: Words.glyph(NixSwitch, Theme.glyph)
            }
            PhaseLine {
                anchors.verticalCenter: parent.verticalCenter
                size: 13
                sentence: true
                visible: NixSwitch.running && Words.verb(NixSwitch) !== ""
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !NixSwitch.running
                text: Words.outcome(NixSwitch, SwitchLog.failedUnits, "")
                textFormat: Text.PlainText
                width: Math.min(implicitWidth, content.width - 24)
                wrapMode: Text.WordWrap
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }

        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: Theme.fill
            visible: NixSwitch.running && !NixSwitch.waiting && Words.fraction(NixSwitch) >= 0

            Rectangle {
                width: parent.width * Math.max(0, Words.fraction(NixSwitch))
                height: parent.height
                radius: 2
                color: Theme.accent

                Behavior on width {
                    enabled: !Theme.reducedMotion

                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        LoadingBar {
            width: parent.width
            visible: NixSwitch.running && (NixSwitch.waiting || Words.fraction(NixSwitch) < 0)
            label: NixSwitch.waiting ? qsTrId("glances.switchProgress.waitingForYourPassword") : qsTrId("glances.switchProgress.switching")
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: Words.locked(NixSwitch, group.hasLog)
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        ErrorLine {
            visible: NixSwitch.state === "failed"
            text: NixSwitch.error !== "" ? Words.brief(NixSwitch.error) : Words.outcome(NixSwitch, [], SwitchLog.firstError)
        }

        SwitchFoot {
            width: parent.width
            hasLog: group.hasLog
            logOpen: group.logOpen
            focusKey: group.focusKey
            onActed: key => group.acted(key)
        }

        Loader {
            width: parent.width
            active: group.logOpen
            visible: active
            sourceComponent: LogPanel {}
        }
    }
}
