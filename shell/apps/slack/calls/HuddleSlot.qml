// The pill's huddle segment after the workspaces: timer, sharing state with its Stop chip, or "You left the huddle".
import QtQuick
import qs.apps.slack
import qs.services.state
import qs.ui

// The left half of the huddle on the resting pill, 10 px after the
// workspace strip. Live: green headphones and the timer (counted from the
// first live report, Slack does not say when the huddle began). Sharing:
// a pulsing red dot, "Sharing screen" and the timer; hovering the segment
// widens it by a Stop chip that stops sharing through Slack's own control.
// Ended: headphones off and "You left the huddle", dim, for 2.5 s, then
// the slot closes. Clicking the timer opens the Slack view.
PillSlot {
    id: slot

    // Output the pill is on: the Slack view opens there.
    property string screenName
    property bool leaving: false
    // The last form shown, kept while the slot closes so it does not blank.
    property string form: ""
    property real startedAt: 0

    readonly property var huddle: SlackCalls.huddle
    readonly property string mode: huddle !== null ? (huddle.sharing ? "sharing" : "live") : leaving ? "left" : ""
    // The pointer is on the live segment: the hover panel waits
    // (IslaWindow), so the timer and the Stop chip stay clickable.
    readonly property bool hovered: (hover.containsMouse || stopChip.hovered) && huddle !== null
    // On the sharing segment it also widens by the Stop chip.
    readonly property bool widened: hovered && mode === "sharing"
    readonly property real stopWidth: widened ? stopChip.implicitWidth + 9 : 0
    readonly property real formWidth: {
        if (form === "sharing")
            return sharing.implicitWidth + stopWidth + 3;
        return form === "left" ? left.implicitWidth : live.implicitWidth;
    }

    extent: mode === "" ? 0 : 10 + formWidth

    onModeChanged: {
        if (mode === "")
            return;
        if (form === "")
            arrive.restart();
        form = mode;
    }
    onHuddleChanged: {
        if (huddle === null)
            return;
        startedAt = huddle.startedAt;
        leaving = false;
        hold.stop();
    }

    Connections {
        target: SlackCalls

        function onEndedAtChanged() {
            slot.leaving = true;
            hold.restart();
        }
    }

    Timer {
        id: hold

        interval: 2500
        onTriggered: slot.leaving = false
    }

    // The form leaves for good once the slot has closed.
    Connections {
        target: slot

        function onWidthChanged() {
            if (slot.width === 0 && slot.mode === "")
                slot.form = "";
        }
    }

    Item {
        id: content

        x: 10
        width: slot.formWidth
        height: slot.height

        // Slides in from 8 px left as the slot opens (the mock's call-slot).
        ParallelAnimation {
            id: arrive

            NumberAnimation {
                target: content
                property: "x"
                from: 2
                to: 10
                duration: 320
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: content
                property: "opacity"
                from: 0
                to: 1
                duration: 320
                easing.type: Easing.OutCubic
            }
        }

        // The segment's hover (widens it, holds the panel) and its click
        // (opens the Slack view).
        MouseArea {
            id: hover

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: slot.form !== "left" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (slot.form !== "left") IslaState.openSlack(slot.screenName)
        }

        Row {
            id: live

            anchors.verticalCenter: parent.verticalCenter
            visible: slot.form === "live"
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: CallStyle.green
                text: CallStyle.headphones
            }
            Timer13 {
                text: CallStyle.elapsed(slot.startedAt)
                color: Theme.ink
            }
        }

        Row {
            id: left

            anchors.verticalCenter: parent.verticalCenter
            visible: slot.form === "left"
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: Theme.inkDim
                text: CallStyle.headphonesOff
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "You left the huddle"
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }

        Row {
            id: sharing

            anchors.verticalCenter: parent.verticalCenter
            visible: slot.form === "sharing"
            spacing: 7

            RecordDot {}

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Sharing screen"
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
            Timer13 {
                text: CallStyle.elapsed(slot.startedAt)
                color: Theme.inkDim
                font.weight: Font.Normal
            }
        }

        // The Stop chip, uncovered as the segment widens.
        Item {
            x: sharing.implicitWidth
            width: slot.stopWidth
            height: parent.height
            visible: slot.form === "sharing"
            clip: true
            opacity: slot.widened ? 1 : 0

            Behavior on width {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }

            StopChip {
                id: stopChip

                x: 9
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    component Timer13: Text {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
        renderType: Text.NativeRendering
    }

    // 8 px red dot whose halo spreads 6 px and fades, 1.4 s a loop.
    component RecordDot: Item {
        id: dot

        property real phase: 0

        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: 11
        height: 8

        NumberAnimation on phase {
            running: dot.visible
            from: 0
            to: 1
            duration: 1400
            loops: Animation.Infinite
            easing.type: Easing.OutCubic
        }

        Rectangle {
            x: 2 - 6 * dot.phase
            y: -6 * dot.phase
            width: 8 + 12 * dot.phase
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.danger, 0.55 * (1 - dot.phase))
        }
        Rectangle {
            x: 2
            width: 8
            height: 8
            radius: 4
            color: Theme.danger
        }
    }
}
