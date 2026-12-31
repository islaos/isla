pragma ComponentBehavior: Bound

// The inline colour picker under a calendar row: eight 24 px swatches from CalendarStore.palette, a ring on the current one.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar
import qs.apps.calendar.accounts.parts

Rectangle {
    id: picker

    required property var calendar
    property real pop: 0

    signal picked(string color)

    function same(a, b) {
        return String(a).toLowerCase() === String(b).toLowerCase();
    }

    implicitHeight: 10 + title.implicitHeight + 8 + 24 + 12
    radius: 14
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border
    opacity: pop
    scale: 0.96 + 0.04 * pop
    transformOrigin: Item.TopRight

    Component.onCompleted: pop = 1

    Behavior on pop {
        enabled: !Theme.reducedMotion

        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Text {
        id: title

        x: 12
        y: 10
        text: qsTrId("calendar.colorPicker.colorOf").arg(picker.calendar.name)
        font.family: Theme.font
        font.pointSize: Theme.pt(11.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Row {
        x: 12
        y: title.y + title.implicitHeight + 8
        width: picker.width - 24
        spacing: (width - 8 * 24) / 7

        Repeater {
            model: CalendarStore.palette

            Item {
                id: swatch

                required property var modelData
                readonly property string hex: modelData.color
                // The hue as drawn on this theme (it may vanish on Light as is).
                readonly property color tint: Theme.legibleTint(hex, 3)
                readonly property bool current: picker.same(hex, picker.calendar.color) || picker.same(tint, picker.calendar.color)

                width: 24
                height: 24
                scale: mouse.containsMouse ? 1.12 : 1

                Accessible.role: Accessible.Button
                Accessible.name: qsTrId(swatch.modelData.name)
                Accessible.onPressAction: picker.picked(swatch.hex)

                Behavior on scale {
                    NumberAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }

                // The ring: 2 px of the picker's face, then 2 px of the colour.
                Rectangle {
                    anchors.centerIn: parent
                    visible: swatch.current
                    width: 32
                    height: 32
                    radius: 16
                    color: swatch.tint
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: swatch.current
                    width: 28
                    height: 28
                    radius: 14
                    color: picker.color
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: swatch.tint

                    Glyph {
                        anchors.centerIn: parent
                        visible: swatch.current
                        text: Icons.check
                        size: 14
                        color: Theme.sheet
                    }
                }
                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: picker.picked(swatch.hex)
                }
            }
        }
    }
}
