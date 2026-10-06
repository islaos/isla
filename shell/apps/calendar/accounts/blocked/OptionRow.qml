// One way out of a blocked account (mock .cx-opt): a 56 px row with a 34 px glyph disc, title, hint and a trailing glyph.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Rectangle {
    id: option

    property string glyph
    property string title
    property string sub
    property string tail: Icons.chevronRight
    property bool accent: false

    signal clicked

    implicitHeight: Math.max(56, texts.implicitHeight + 16)
    radius: 16
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Theme.ink

    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: option.clicked()
    Keys.onReturnPressed: option.clicked()
    Keys.onSpacePressed: option.clicked()

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        id: disc

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 17
        color: option.accent ? Theme.accentTint : Theme.fill

        Glyph {
            anchors.centerIn: parent
            text: option.glyph
            size: 17
            color: option.accent ? Theme.accent : Theme.inkDim
        }
    }

    Column {
        id: texts

        anchors.left: disc.right
        anchors.leftMargin: 12
        anchors.right: tailGlyph.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: option.title
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pointSize: Theme.pt(13.5)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        BodyText {
            width: parent.width
            visible: option.sub !== ""
            size: 12
            line: 15
            color: Theme.inkFaint
            text: option.sub
        }
    }

    Glyph {
        id: tailGlyph

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: option.tail
        size: 15
        color: Theme.inkFaint
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: option.clicked()
    }
}
