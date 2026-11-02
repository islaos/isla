// The app's 40 px toolbar: back, forward, Today, the date chip; search; modes, Calendars and + New. Searching, the field takes the row.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Item {
    id: toolbar

    required property var view
    required property var keys
    readonly property bool searching: view.searching
    readonly property int motion: Theme.reducedMotion ? 0 : 320

    height: 40

    // Each side group collapses to nothing while searching (320 ms OutCubic) and fades in 200 ms.
    Item {
        id: left

        width: toolbar.searching ? 0 : leftRow.implicitWidth
        height: parent.height
        clip: true
        opacity: toolbar.searching ? 0 : 1
        enabled: !toolbar.searching

        Behavior on width {
            NumberAnimation {
                duration: toolbar.motion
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
                    label: "Previous (Alt+Left)"
                    onClicked: toolbar.view.step(-1)
                }
                CircleButton {
                    diameter: 34
                    quiet: true
                    glyph: G.chevronRight
                    glyphSize: 17
                    label: "Next (Alt+Right)"
                    onClicked: toolbar.view.step(1)
                }
            }
            PillButton {
                text: "Today"
                onClicked: toolbar.view.goToday()
            }
            DateChip {
                view: toolbar.view
            }
        }
    }

    SearchField {
        id: search

        readonly property real restX: toolbar.width - rightRow.implicitWidth - 10 - 180

        x: toolbar.searching ? 0 : restX
        width: toolbar.searching ? toolbar.width : 180
        anchors.verticalCenter: parent.verticalCenter
        view: toolbar.view
        keys: toolbar.keys

        Behavior on x {
            NumberAnimation {
                duration: toolbar.motion
                easing.type: Easing.OutCubic
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: toolbar.motion
                easing.type: Easing.OutCubic
            }
        }
    }

    Item {
        id: right

        x: toolbar.width - width
        width: toolbar.searching ? 0 : rightRow.implicitWidth
        height: parent.height
        clip: true
        opacity: toolbar.searching ? 0 : 1
        enabled: !toolbar.searching

        Behavior on width {
            NumberAnimation {
                duration: toolbar.motion
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 200
            }
        }

        Row {
            id: rightRow

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            ModeSwitch {
                view: toolbar.view
            }
            CalendarsButton {
                view: toolbar.view
            }
            RefreshButton {
                view: toolbar.view
            }
            PillButton {
                accent: true
                glyph: G.plus
                text: "New"
                onClicked: toolbar.view.compose("quick")
            }
        }
    }
}
