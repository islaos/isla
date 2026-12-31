// An error line that carries the one action fixing it: the alert glyph and its words, then a small quiet button (Retry).
import QtQuick
import qs.control.parts
import qs.services.state

// The Storybook's ErrorLine with an `action`: "what to do" is easier done
// than read. Hidden while `text` is empty.
Item {
    id: line

    property string text
    property string actionText: qsTrId("control.retryLine.retry")
    property string actionGlyph: Theme.glyph.reload

    signal retried

    width: parent ? parent.width : 0
    height: Math.max(error.height, button.height)
    visible: text !== ""

    ErrorLine {
        id: error

        anchors.verticalCenter: parent.verticalCenter
        width: line.width - button.width - 8
        text: line.text
    }

    PillButton {
        id: button

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        small: true
        glyph: line.actionGlyph
        text: line.actionText
        onClicked: line.retried()
    }
}
