// The island's confirm toast: a raised capsule that rises into place, 2.6 s, or 5.6 s when it carries an action such as Undo.
import QtQuick
import qs.services.state
import qs.ui

// The mock's kit Toast (36 high, radius 18, raisedHigh, 13 px bold ink,
// 16 each side, 4 on the action's). show(text) confirms; show(text, label,
// action) adds one quiet accent button and keeps the toast 3 s longer
// since it needs reading. It rises 8 px over 200 ms and fades in over
// 180 ms, then fades out over 140 ms; under reduced motion it only fades.
// Place it at the island's foot and add `room` to the island's height;
// it stays out of the way (invisible) while it is not showing.
Rectangle {
    id: toast

    // The island this toast floats under; it shows only what is asked for it.
    required property string screenName
    property real lift: 0
    property string actionLabel
    property var action: null
    readonly property bool showing: timer.running
    // The strip the island grows by while the toast shows, so it sits
    // under the content like the mock's (it never covers text).

    function show(text, label, act) {
        words.text = text;
        actionLabel = label ?? "";
        action = act ?? null;
        timer.interval = action ? 5600 : 2600;
        timer.restart();
        if (!Theme.reducedMotion)
            rise.restart();
    }

    Connections {
        target: ToastBus

        function onAsked() {
            if (ToastBus.screenName === toast.screenName)
                toast.show(ToastBus.text, ToastBus.label, ToastBus.action);
        }
    }

    function hide() {
        timer.stop();
    }

    width: words.implicitWidth + (actionLabel !== "" ? 12 + button.width : 32) + 0
    height: 36
    radius: 18
    color: Theme.raisedHigh
    border.width: 1
    border.color: Theme.line
    opacity: timer.running ? 1 : 0
    visible: opacity > 0.01
    transform: Translate {
        y: toast.lift
    }

    Accessible.role: Accessible.AlertMessage
    Accessible.name: words.text

    Behavior on opacity {
        NumberAnimation {
            duration: toast.showing ? 180 : 140
            easing.type: toast.showing ? Easing.OutCubic : Easing.InQuad
        }
    }

    NumberAnimation {
        id: rise

        target: toast
        property: "lift"
        from: 8
        to: 0
        duration: 200
        easing.type: Easing.OutCubic
    }

    Text {
        id: words

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    // The action: a 28 high quiet button in the accent, 4 from the right.
    Rectangle {
        id: button

        visible: toast.actionLabel !== ""
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: label.implicitWidth + 20
        height: 28
        radius: 14
        color: press.pressed ? Theme.fillPress : press.containsMouse ? Theme.fillHover : "transparent"
        scale: press.pressed ? 0.97 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Accessible.role: Accessible.Button
        Accessible.name: toast.actionLabel
        Accessible.onPressAction: press.clicked(null)

        Text {
            id: label

            anchors.centerIn: parent
            text: toast.actionLabel
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.accent
            renderType: Theme.textRendering
        }

        MouseArea {
            id: press

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                const act = toast.action;
                toast.hide();
                if (act)
                    act();
            }
        }
    }

    Timer {
        id: timer
    }
}
