pragma ComponentBehavior: Bound

// The session countdown card: the island grows over the scrim into a 10 s ring, "{Action} in {n} s", the apps with unsaved work, Cancel and "{Action} now"; at 0 the action runs.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.control.parts
import qs.control.states
import qs.panel.hub
import qs.pill
import qs.services.power
import qs.services.state
import qs.ui
import "../services/power/power.js" as Words
import "../services/power/unsaved.js" as Unsaved

// HANDOFF "Slice 4", Countdown (concept scene `session-confirm`): card 420,
// padding 24 20 20, sections 16 apart; the ring 72; the title 18 bold with
// its number in a 2 ch tabular box, the line 13 dim 8 under it; a warning
// row per window with unsaved work (8 apart); Cancel (quiet) and
// "{Action} now" (danger, primary for Log out), equal width. Esc and a
// click outside cancel. Session owns the deadline and runs the action,
// and only while this card shows it (`Session.cardShown`): covered by the
// pairing card (ranked 110, over this 105), the countdown is cancelled.
// The card counts the seconds it shows (a 1 s tick while shown) and
// starts the ring over the time left. Once the call is out, Cancel and
// Esc do nothing. A failed call stays up with logind's words, and
// "{Action} now" tries again.
Activity {
    id: view

    readonly property string screenName: (QsWindow.window as PanelWindow)?.screen?.name ?? ""
    readonly property var words: Words.action(Session.action || shownAction)
    // The action the card last showed, kept through its exit.
    property string shownAction: "poweroff"
    property int secondsLeft: Session.seconds
    // Off for a turn to ask the window for the keyboard again: an outside
    // click while the call was out ended the focus grab (cancel does
    // nothing then), and a failed call leaves the card up to answer.
    property bool regrab: false
    readonly property var unsaved: shown ? Unsaved.scan(Hyprland.toplevels.values.map(t => ({
                    title: t.title,
                    cls: t.wayland && t.wayland.appId ? t.wayland.appId : t.lastIpcObject?.class ?? ""
                }))) : []

    readonly property real titleY: 24 + 72 + 16
    readonly property real rowsY: titleY + line.y + line.implicitHeight + 16
    readonly property real rowsHeight: unsaved.length > 0 ? rows.implicitHeight + 16 : 0
    readonly property real errorHeight: Session.error !== "" ? error.implicitHeight + 16 : 0
    // The concept's buttons sit 12 below the section gap, as the pairing
    // card's do.
    readonly property real buttonsY: rowsY + rowsHeight + errorHeight + 12

    function count() {
        secondsLeft = Math.max(0, Math.ceil((Session.deadline - Date.now()) / 1000));
    }

    function start() {
        shownAction = Session.action;
        count();
        ring.run(Math.max(0, Session.deadline - Date.now()), Session.seconds * 1000);
        keys.reset();
        keys.forceActiveFocus();
    }

    name: "session"
    priority: 105
    covers: true
    keyboard: !regrab
    radius: 34
    wanted: Session.action !== "" && Session.screen === screenName
    implicitWidth: 420
    implicitHeight: buttonsY + 36 + 20
    onDismissRequested: Session.cancel()
    onShownChanged: if (shown)
        start()
    else
        ring.stop()

    Binding {
        when: view.shown
        target: Session
        property: "cardShown"
        value: true
    }

    Connections {
        target: Session

        function onDeadlineChanged() {
            if (view.shown)
                view.start();
        }

        function onErrorChanged() {
            if (Session.error === "" || !view.shown)
                return;
            ring.stop();
            view.regrab = true;
            Qt.callLater(() => {
                view.regrab = false;
                keys.reset();
                keys.forceActiveFocus();
            });
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: view.shown && Session.error === "" && view.secondsLeft > 0
        onTriggered: view.count()
    }

    HubKeys {
        id: keys

        sections: [keys.group("buttons", 2, 2, i => i === 0 ? Session.cancel() : Session.now())]
        onEscapePressed: Session.cancel()
    }

    Reveal {
        x: (view.width - 72) / 2
        y: 24
        width: 72
        height: 72
        shown: view.shown
        delay: 80
        fromScale: 0.96

        CountdownRing {
            id: ring

            glyph: view.shownAction === "logout" ? Theme.glyph.logout : view.shownAction === "reboot" ? Theme.glyph.restart : Theme.glyph.power
        }
    }

    Reveal {
        x: 20
        y: view.titleY
        width: view.width - 40
        height: line.y + line.implicitHeight
        shown: view.shown
        delay: 120
        fromScale: 0.96

        Row {
            id: title

            anchors.horizontalCenter: parent.horizontalCenter

            Text {
                text: view.words.title + " in "
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.Bold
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
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.Bold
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

    Reveal {
        x: 20
        y: view.rowsY
        width: view.width - 40
        height: rows.implicitHeight
        shown: view.shown && view.unsaved.length > 0
        delay: 160
        fromScale: 0.96

        Column {
            id: rows

            width: parent.width
            spacing: 8

            Repeater {
                model: view.unsaved

                delegate: UnsavedRow {
                    required property var modelData

                    width: rows.width
                    cls: modelData.cls
                    file: modelData.file
                }
            }
        }
    }

    ErrorLine {
        id: error

        x: 20
        y: view.rowsY + view.rowsHeight
        width: view.width - 40
        text: Session.error !== "" ? "Could not " + view.words.title.toLowerCase() + ": " + Session.error : ""
    }

    Reveal {
        x: 20
        y: view.buttonsY
        width: view.width - 40
        height: 36
        shown: view.shown
        delay: 200
        fromScale: 0.96

        Row {
            width: parent.width
            spacing: 8

            PillButton {
                width: (parent.width - 8) / 2
                text: "Cancel"
                focused: keys.indexIn("buttons") === 0
                available: !Session.running
                onClicked: Session.cancel()
            }
            PillButton {
                width: (parent.width - 8) / 2
                text: view.words.title + " now"
                primary: view.shownAction === "logout"
                danger: view.shownAction !== "logout"
                available: !Session.running
                focused: keys.indexIn("buttons") === 1
                onClicked: Session.now()
            }
        }
    }
}
