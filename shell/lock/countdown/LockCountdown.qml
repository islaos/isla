// The countdown for Restart and Shut down, in the slot of the lock's and the greeter's password form: the 10 s ring, "{Action} in {n} s", what happens, Cancel and "{Action} now"; at 0 the action runs.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.lock
import qs.services.state
import qs.session
import qs.ui
import "../../services/power/parts/countdown.js" as Power

// The mock's Countdown (storybook session/parts/PowerMenu.jsx): a row with
// the ring (56 px, the 72 px ring scaled), the title 15 bold with its number
// in a 2 ch tabular box and the line `fs(13)` `inkDim` under it, logind's
// refusal as an error line, then Cancel (quiet) and "{Action} now" (danger)
// in two equal columns 8 apart. The clock, the user and the footer stay
// around it. Esc cancels. No list of apps with unsaved work: their titles
// name files, and the screen shows nothing of the session behind it. The
// seconds tick only while the countdown shows.
Column {
    id: view

    property bool shown: false
    // The slot's crossfade with the password form.
    property bool asking: false
    readonly property var words: Power.action(LockPower.action || shownAction)
    property string shownAction: "poweroff"
    property int secondsLeft: LockPower.seconds

    function count() {
        secondsLeft = Math.max(0, Math.ceil((LockPower.deadline - Date.now()) / 1000));
    }

    spacing: 12
    opacity: asking ? 1 : 0
    visible: opacity > 0
    enabled: asking

    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }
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

    Row {
        spacing: 14

        Item {
            width: 56
            height: 56

            // Esc cancels; the password field takes the keyboard back as
            // the form returns.
            CountdownRing {
                id: ring

                glyph: view.shownAction === "reboot" ? Theme.glyph.restart : Theme.glyph.power
                scale: 56 / size
                transformOrigin: Item.TopLeft
                Keys.onEscapePressed: LockPower.cancel()
            }
        }

        Column {
            y: 8
            width: view.width - 56 - 14
            spacing: 2

            CountdownLine {
                action: view.words.title
                seconds: view.secondsLeft
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: view.words.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    ErrorLine {
        text: LockPower.error !== "" ? "Could not " + view.words.title.toLowerCase() + ": " + LockPower.error : ""
    }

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
