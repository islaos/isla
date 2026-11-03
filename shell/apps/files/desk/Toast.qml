// A short message over the Desk's foot that fades out after a few seconds, with an optional action button.
import QtQuick
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state

Rectangle {
    id: toast

    // The folder the message is about. Demo mode blurs the message outside
    // ~/Demo: it may name a file there.
    property string about: ""
    // {text, run} for the button, or null.
    property var action: null

    // `action` ({text, run}) adds a button and keeps the toast up longer.
    function show(text, folder, newAction) {
        label.text = text;
        about = folder || "";
        action = newAction || null;
        timer.interval = action ? 6000 : 2600;
        timer.restart();
    }

    width: Math.min(label.implicitWidth + 32 + (button.visible ? button.width + 4 : 0), parent.width - 80)
    height: 36
    radius: 18
    color: Theme.overlay
    border.width: 1
    border.color: Theme.line
    opacity: timer.running ? 1 : 0
    visible: opacity > 0.01

    Text {
        id: label

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width - 32 - (button.visible ? button.width + 4 : 0))
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
        layer.enabled: !Demo.reveals(toast.about)
        layer.effect: DemoBlur {}
    }

    DeskButton {
        id: button

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 28
        fontSize: 12
        visible: toast.action !== null
        text: toast.action ? toast.action.text : ""
        onClicked: {
            const run = toast.action.run;
            timer.stop();
            run();
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 180
        }
    }

    Timer {
        id: timer

        interval: 2600
    }
}
