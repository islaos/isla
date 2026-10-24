// A calendar text button (the mock's c-pbtn): accent, ghost, danger or plain, 34 or 28 high, with an optional key cap.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: button

    // Its own flag, not `enabled`: a parent turned off (the view closing)
    // must not dim it, only the button's own state.
    property bool available: true
    property string text
    property string glyph
    property string keyHint
    property bool accent: false
    property bool ghost: false
    property bool danger: false
    property bool small: false
    // Accent label in a ghost button ("Open in Maps").
    property bool accentText: false
    readonly property bool hovered: mouse.containsMouse
    readonly property color inkColor: accent ? Theme.inkOnAccent : danger ? Theme.inkOnDanger : accentText ? Theme.accent : ghost && !hovered ? Theme.inkDim : Theme.ink

    signal clicked

    implicitWidth: row.implicitWidth + (small ? 24 : 30)
    implicitHeight: small ? 28 : 34
    radius: height / 2
    enabled: available
    opacity: available ? 1 : 0.45
    color: accent ? (hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : danger ? (hovered ? Qt.lighter(Theme.danger, 1.08) : Theme.danger) : ghost ? (hovered ? Theme.fill : Qt.alpha(Theme.fill, 0)) : hovered ? Theme.fillHover : Theme.fill
    scale: mouse.pressed ? 0.96 : 1
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Theme.accent

    Accessible.role: Accessible.Button
    Accessible.name: text
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: button.small ? 6 : 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            text: button.glyph
            size: button.small ? 15 : 16
            color: button.inkColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.font
            font.pointSize: Theme.pt(button.small ? 12.5 : 13)
            font.weight: button.ghost && !button.accentText ? Font.Normal : Font.Bold
            color: button.inkColor
            renderType: Theme.textRendering
        }
        // The key cap ("Enter", "Ctrl ↵").
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.keyHint !== ""
            width: Math.max(18, cap.implicitWidth + 10)
            height: 18
            radius: 5
            color: Qt.alpha(button.inkColor, 0.18)

            Text {
                id: cap

                anchors.centerIn: parent
                text: button.keyHint
                font.family: Theme.font
                font.pointSize: Theme.pt(10.5)
                font.weight: Font.Bold
                color: button.inkColor
                renderType: Theme.textRendering
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
