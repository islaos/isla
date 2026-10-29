// The mail app's toast: 36 high, radius 18, over the foot; 2.6 s, or 6 s with Undo (also z while it shows).
import QtQuick
import qs.services.state

Rectangle {
    id: toast

    property var action: null
    // The action while the toast shows (z runs it), else null.
    readonly property var liveAction: timer.running ? action : null
    property real lift: 0

    function show(text, actionLabel, act) {
        label.text = text;
        actionText.text = actionLabel || "";
        action = act || null;
        timer.interval = actionLabel ? 6000 : 2600;
        timer.restart();
        if (!Theme.reducedMotion)
            rise.restart();
    }

    function hide() {
        timer.stop();
    }

    width: Math.min(row.implicitWidth + 32, parent.width - 80)
    height: 36
    radius: 18
    color: Theme.raisedHigh
    opacity: timer.running ? 1 : 0
    visible: opacity > 0.01


    transform: Translate {
        y: toast.lift
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 180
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

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 12

        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, toast.parent ? toast.parent.width - 160 : implicitWidth)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            id: actionText

            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.accent
            renderType: Theme.textRendering

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const act = toast.action;
                    toast.hide();
                    if (act)
                        act();
                }
            }
        }
    }

    Timer {
        id: timer

        interval: 2600
    }
}
