pragma ComponentBehavior: Bound

// The polkit dialog's Details: a link that opens or closes the block with the action id, the program, the process and the identity.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Slice 13": the link `fs(12)` bold `inkDim` with `chevronRight`
// (closed) or `chevronDown` (open), indented 60 under the head's text;
// hover takes the ink (colour only). Open, a `raised` block, radius 16,
// padding 16, 12 under the link: two columns of label (`fs(11)`
// `inkFaint`) over value (monospace `fs(12)`, at most two lines).
Column {
    id: details

    property bool open: false
    property bool focused: false
    // [[label, value, mono]...], in reading order.
    property var rows: []

    signal toggled

    spacing: 12

    Item {
        id: link

        x: 60
        width: row.implicitWidth
        height: 20

        Accessible.role: Accessible.Button
        Accessible.name: qsTrId("polkit.polkitDetails.details")
        Accessible.onPressAction: details.toggled()

        Row {
            id: row

            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 14
                color: label.color
                text: details.open ? Theme.glyph.chevronDown : Theme.glyph.chevronRight
            }
            Text {
                id: label

                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("polkit.polkitDetails.details")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: mouse.hot ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering

                Behavior on color {
                    enabled: !Theme.reducedMotion

                    ColorAnimation {
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Ring {
            shown: details.focused
            cornerRadius: 6
        }

        MotionArea {
            id: mouse

            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: details.toggled()
        }
    }

    Rectangle {
        x: 60
        width: details.width - x
        height: grid.implicitHeight + 32
        visible: details.open
        radius: 16
        color: Theme.raised

        Grid {
            id: grid

            x: 16
            y: 16
            width: parent.width - 32
            columns: 2
            columnSpacing: 16
            rowSpacing: 12

            Repeater {
                model: details.rows

                Column {
                    id: cell

                    required property var modelData

                    width: (grid.width - grid.columnSpacing) / 2
                    spacing: 4

                    Text {
                        width: parent.width
                        text: cell.modelData[0]
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                    Text {
                        width: parent.width
                        text: cell.modelData[1]
                        textFormat: Text.PlainText
                        wrapMode: Text.WrapAnywhere
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: cell.modelData[2] ? Theme.mono : Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                }
            }
        }
    }
}
