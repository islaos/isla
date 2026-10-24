// The lock card's countdown for Restart and Shut down: the 10 s ring, "{Action} in {n} s", what happens, Cancel and "{Action} now"; at 0 the action runs.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.glances.parts as Card
import qs.services.lock
import qs.services.state
import qs.session
import qs.ui
import "../../services/power/power.js" as Power

// HANDOFF "Slice 4", Countdown, on the lock card (HANDOFF "Slice 14":
// Restart and Shut down ask first): the 72 px ring around the action's
// glyph, the title 18 bold with its number in a 2 ch tabular box, the line
// `fs(13)` `inkDim` 8 under it, logind's refusal as an error line, then
// Cancel (quiet) and "{Action} now" (danger), equal width. Esc cancels.
// No list of apps with unsaved work: their titles name files, and the
// lock screen shows nothing of the session behind it. The seconds tick
// only while the countdown shows.
Column {
    id: view

    property bool shown: false
    readonly property var words: Power.action(LockPower.action || shownAction)
    property string shownAction: "poweroff"
    property int secondsLeft: LockPower.seconds

    function count() {
        secondsLeft = Math.max(0, Math.ceil((LockPower.deadline - Date.now()) / 1000));
    }

    spacing: 16
    onShownChanged: {
        if (shown) {
            shownAction = LockPower.action;
            count();
            ring.run(Math.max(0, LockPower.deadline - Date.now()), LockPower.seconds * 1000);
            Qt.callLater(() => ring.forceActiveFocus());
        } else {
            ring.stop();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: view.shown && LockPower.error === "" && view.secondsLeft > 0
        onTriggered: view.count()
    }

    Connections {
        target: LockPower

        function onErrorChanged() {
            if (LockPower.error !== "")
                ring.stop();
        }
    }

    Card.Section {
        shown: view.shown
        delay: 80
        fromScale: 0.96

        // Esc cancels; the password field takes the keyboard back as the
        // form returns.
        CountdownRing {
            id: ring

            x: (parent.width - width) / 2
            glyph: view.shownAction === "reboot" ? Theme.glyph.restart : Theme.glyph.power
            Keys.onEscapePressed: LockPower.cancel()
        }
    }

    Card.Section {
        shown: view.shown
        delay: 120
        fromScale: 0.96

        Row {
            id: title

            anchors.horizontalCenter: parent.horizontalCenter

            Text {
                text: view.words.title + " in "
                font: digits.font
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: Math.ceil(digits.advanceWidth * 2)
                horizontalAlignment: Text.AlignRight
                text: view.secondsLeft
                font: digits.font
                color: Theme.ink
                renderType: Theme.textRendering

                TextMetrics {
                    id: digits

                    text: "0"
                    font.family: Theme.font
                    font.pixelSize: 18
                    font.weight: Font.Bold
                    font.features: {
                        "tnum": 1
                    }
                }
            }
            Text {
                text: " s"
                font: digits.font
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }

        Text {
            id: line

            y: title.height + 8
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: view.words.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    ErrorLine {
        text: LockPower.error !== "" ? "Could not " + view.words.title.toLowerCase() + ": " + LockPower.error : ""
    }

    Card.Section {
        shown: view.shown
        delay: 160
        fromScale: 0.96

        Row {
            width: parent.width
            spacing: 8

            PillButton {
                width: (parent.width - 8) / 2
                text: "Cancel"
                available: !LockPower.running
                onClicked: LockPower.cancel()
            }
            PillButton {
                width: (parent.width - 8) / 2
                text: view.words.title + " now"
                danger: true
                available: !LockPower.running
                onClicked: LockPower.now()
            }
        }
    }
}
