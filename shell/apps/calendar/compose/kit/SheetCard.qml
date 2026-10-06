// The calendar's modal card (the mock's c-sheet, 460): icon tile, title, text, a body column and right-aligned actions; pops in.
import QtQuick
import qs.services.state
import qs.ui

// The view's overlay dims behind it and centres it. Esc emits `dismissed`,
// Return or Enter `accepted` (the owner's main action).
FocusScope {
    id: sheet

    property string glyph
    property bool danger: false
    property string title
    property string text
    property real cardWidth: 460
    default property alias content: body.data
    property alias actions: acts.data

    signal dismissed
    signal accepted

    implicitWidth: cardWidth
    implicitHeight: column.implicitHeight + 40
    focus: true

    Keys.onEscapePressed: sheet.dismissed()
    Keys.onReturnPressed: sheet.accepted()
    Keys.onEnterPressed: sheet.accepted()

    Rectangle {
        id: card

        anchors.fill: parent
        radius: 24
        color: Theme.raised
        border.width: 1
        border.color: Theme.border
        opacity: 0
        scale: Theme.reducedMotion ? 1 : 0.96

        Component.onCompleted: {
            opacity = 1;
            scale = 1;
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 120 : 200
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: column

            x: 20
            y: 20
            width: parent.width - 40
            spacing: 12

            Rectangle {
                visible: sheet.glyph !== ""
                width: 40
                height: 40
                radius: 12
                color: sheet.danger ? Theme.dangerTint : Theme.accentTint

                Glyph {
                    anchors.centerIn: parent
                    text: sheet.glyph
                    size: 20
                    color: sheet.danger ? Theme.danger : Theme.accent
                }
            }
            Text {
                width: parent.width
                text: sheet.title
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: Theme.fs(16)
                font.weight: Font.Bold
                lineHeight: 22
                lineHeightMode: Text.FixedHeight
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                visible: sheet.text !== ""
                width: parent.width
                text: sheet.text
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                lineHeight: 18
                lineHeightMode: Text.FixedHeight
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Column {
                id: body

                width: parent.width
                spacing: 12
            }
            Item {
                width: parent.width
                height: 38

                Row {
                    id: acts

                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: 8
                }
            }
        }
    }
}
