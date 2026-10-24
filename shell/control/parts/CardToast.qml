// The Control center's toast ("Sound plays on Headset"): 36 high, radius 18, raised high, over the card's foot for 2.6 s.
import QtQuick
import qs.services.state

// Like the apps' toasts (calendar's AppToast): show(text) restarts it; it
// rises 8 px and fades in, and fades out when its time is up. Under
// reduced motion it only fades.
Rectangle {
    id: toast

    property real lift: 0

    function show(text) {
        label.text = text;
        timer.restart();
        if (!Theme.reducedMotion)
            rise.restart();
    }

    function hide() {
        timer.stop();
    }

    width: Math.min(label.implicitWidth + 32, parent ? parent.width - 48 : 320)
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

    Text {
        id: label

        anchors.centerIn: parent
        width: Math.min(implicitWidth, toast.width - 32)
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Timer {
        id: timer

        interval: 2600
    }
}
