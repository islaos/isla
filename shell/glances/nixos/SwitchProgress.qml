// The NixOS card's group: the phase with its counts over a progress bar while the switch runs, a line once it ended well, nix's error after a failure.
import QtQuick
import qs.control.states
import qs.services.nixos
import qs.services.state
import qs.ui
import "words.js" as Words

// Raised, radius 22, padding 16, 12 between. The bar is the build (or
// download) share while nix counts, easing 200 ms to each new count (one
// animation per change, nothing at rest); the indeterminate loading bar
// while it evaluates or activates. The error is nix's own words, cleaned
// by the helper (no colours, no "error:") and cut before its store paths.
Item {
    id: group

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
                visible: NixSwitch.running
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !NixSwitch.running
                text: NixSwitch.status === 4 ? "The new generation is active. systemctl --failed lists what did not start." : "The new generation is active."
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
            visible: NixSwitch.running && Words.fraction(NixSwitch) >= 0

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
            visible: NixSwitch.running && Words.fraction(NixSwitch) < 0
            label: "Switching"
        }

        ErrorLine {
            visible: NixSwitch.state === "failed"
            text: NixSwitch.error !== "" ? Words.brief(NixSwitch.error) : "The switch failed. Its log is in the terminal that ran it."
        }
    }
}
