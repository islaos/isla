// The "Shift Enter to queue" hint at the right of the browser bar.
import QtQuick
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Row {
    id: hint

    property bool shown: false

    anchors.right: parent.right
    anchors.rightMargin: 18
    y: 9
    spacing: 2
    opacity: shown ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: 160
        }
    }

    KeyHint {
        anchors.verticalCenter: parent.verticalCenter
        small: true
        keys: ["⇧", "↵"]
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        //: After the Shift and Enter key caps.
        text: qsTrId("spotify.queueHint.toQueue")
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
