// The toolbar's left group: back, forward, Today and the date chip. It collapses while searching.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Item {
    id: left

    required property var view
    required property bool searching
    required property int motion

    width: left.searching ? 0 : leftRow.implicitWidth
    height: parent.height
    clip: true
    opacity: left.searching ? 0 : 1
    enabled: !left.searching

    Behavior on width {
        NumberAnimation {
            duration: left.motion
            easing.type: Easing.OutCubic
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 200
        }
    }

    Row {
        id: leftRow

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Row {
            spacing: 2
            rightPadding: 4

            CircleButton {
                diameter: 34
                quiet: true
                glyph: G.chevronLeft
                glyphSize: 17
                label: qsTrId("calendar.toolbarLeft.previousAltLeft")
                onClicked: left.view.step(-1)
            }
            CircleButton {
                diameter: 34
                quiet: true
                glyph: G.chevronRight
                glyphSize: 17
                label: qsTrId("calendar.toolbarLeft.nextAltRight")
                onClicked: left.view.step(1)
            }
        }
        PillButton {
            text: qsTrId("calendar.toolbarLeft.today")
            disabled: left.view.onToday
            onClicked: left.view.goToday()
        }
        DateChip {
            view: left.view
        }
    }
}
