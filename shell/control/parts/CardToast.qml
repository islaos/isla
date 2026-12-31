// The Control center's toast ("Sound plays on Headset"): 36 high, radius 18, raised high, over the card's foot for 2.6 s.
import QtQuick
import qs.services.state

// Like the apps' toasts (calendar's AppToast): show(text) restarts it; it
// rises 8 px and fades in, and fades out when its time is up. Under
// reduced motion it only fades. With an action (show(text, "Undo", fn)) it
// carries it as an accent word and stays 5 s instead of 2.6.
Rectangle {
    id: toast

    property real lift: 0
    property var action: null

    function show(text, actionLabel, act) {
        label.text = text;
        actionText.text = actionLabel || "";
        action = act || null;
        timer.interval = actionLabel ? 5000 : 2600;
        timer.restart();
        if (!Theme.reducedMotion)
            rise.restart();
    }

    function hide() {
        timer.stop();
    }

    // From the words' own widths: the row's follows this width, so reading
    // it back would hold both at zero.
    width: Math.min(label.implicitWidth + (actionText.visible ? actionText.implicitWidth + 12 : 0) + 32, parent ? parent.width - 48 : 320)
    height: 36
    radius: 18
    color: Theme.raisedHigh
    opacity: timer.running ? 1 : 0
    visible: opacity > 0.01

    Accessible.role: Accessible.AlertMessage
    Accessible.name: label.text

    transform: Translate {
        y: toast.lift
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 120 : 180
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
            width: Math.min(implicitWidth, toast.width - 32 - (actionText.visible ? actionText.width + 12 : 0))
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            id: actionText

            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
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
