// The countdown's two buttons: Cancel and "{Action} now", equal width.
import QtQuick
import qs.control.parts
import qs.services.power
import qs.ui

Reveal {
    id: buttons

    // The action's title (Words.action), whether it is a log out, and the keyboard's button (-1 none).
    property string title: ""
    property bool logout: false
    property int focusIndex: -1

    height: 36
    fromScale: 0.96

    Row {
        width: parent.width
        spacing: 8

        PillButton {
            width: (parent.width - 8) / 2
            text: "Cancel"
            focused: buttons.focusIndex === 0
            available: !Session.running
            onClicked: Session.cancel()
        }
        PillButton {
            width: (parent.width - 8) / 2
            text: buttons.title + " now"
            primary: buttons.logout
            danger: !buttons.logout
            available: !Session.running
            focused: buttons.focusIndex === 1
            onClicked: Session.now()
        }
    }
}
