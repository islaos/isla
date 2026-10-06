// A short message over the Desk's foot that fades out after a few seconds.
import QtQuick
import qs.services.state

Rectangle {
    id: toast

    function show(text) {
        label.text = text;
        timer.restart();
    }

    width: Math.min(label.implicitWidth + 32, parent.width - 80)
    height: 36
    radius: 18
    color: Theme.overlay
    border.width: 1
    border.color: Theme.line
    opacity: timer.running ? 1 : 0
    visible: opacity > 0.01

    Text {
        id: label

        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - 32)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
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
