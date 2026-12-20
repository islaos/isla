// The jump popover's foot: Today and the key hints.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import qs.ui
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Item {
    id: footer

    required property var host

    width: parent.width
    height: 28

    PillButton {
        small: true
        glyph: G.calToday
        text: "Today"
        key: "T"
        onClicked: footer.host.go(Clock.now)
    }
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        KeyHint {
            keys: ["Enter"]
            text: "go"
        }
        KeyHint {
            keys: ["Esc"]
            text: "close"
        }
    }
}
