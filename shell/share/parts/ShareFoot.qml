// The share picker's footer: Cancel and Share, right aligned.
import QtQuick
import qs.services.state
import qs.ui

Reveal {
    id: foot

    signal cancelled
    signal shared

    x: 20
    width: 720
    height: 34
    fromScale: 0.97

    Row {
        anchors.right: parent.right
        spacing: 8

        ShareButton {
            text: qsTrId("share.shareFoot.cancel")
            onClicked: foot.cancelled()
        }
        ShareButton {
            primary: true
            glyph: Theme.glyph.monitorShare
            //: Verb, on the button that starts sharing the screen.
            text: qsTrId("share.shareFoot.share")
            onClicked: foot.shared()
        }
    }
}
