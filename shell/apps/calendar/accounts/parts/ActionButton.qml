// A pill button of the accounts cards (mock .c-pbtn): accent, ghost or danger, with an optional glyph and key cap.
import QtQuick
import qs.services.state
import qs.ui

// `small` is the 28 px row button; `keyCap` draws the shortcut ("Enter",
// "Esc") after the label. Disabled it fades to 40% and ignores the pointer.
// With keyboard focus, Enter and Space press it.
Rectangle {
    id: button

    // Its own flag, not `enabled`: a parent turned off (the view closing)
    // must not dim it, only the button's own state.
    property bool available: true
    property string text
    property string glyph
    property string keyCap
    property bool accent: false
    property bool ghost: false
    property bool danger: false
    property bool small: false
    // Side paddings (mock 15, or 12 small); the footer's add button tucks its start in.
    property real padStart: small ? 12 : 15
    property real padEnd: small ? 12 : 15
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    readonly property color ink: accent ? Theme.inkOnAccent : danger ? Theme.inkOnDanger : ghost && !hovered ? Theme.inkDim : Theme.ink

    implicitWidth: row.implicitWidth + padStart + padEnd
    implicitHeight: Math.max(small ? 28 : 34, row.implicitHeight + 10)
    radius: height / 2
    enabled: available
    opacity: available ? 1 : 0.4
    scale: mouse.pressed ? 0.96 : 1
    color: {
        if (accent)
            return hovered ? Theme.mix(Theme.accent, Theme.ink, 0.08) : Theme.accent;
        if (danger)
            return hovered ? Theme.mix(Theme.danger, Theme.ink, 0.08) : Theme.danger;
        if (ghost)
            return hovered ? Theme.fill : Qt.alpha(Theme.fill, 0);
        return hovered ? Theme.fillHover : Theme.fill;
    }
    border.width: activeFocus ? 2 : 0
    border.color: Theme.ink
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Row {
        id: row

        x: button.padStart + (button.width - button.implicitWidth) / 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: button.small ? 6 : 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            text: button.glyph
            size: button.small ? 15 : 16
            color: button.ink
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.font
            font.pointSize: Theme.pt(button.small ? 12.5 : 13)
            font.weight: button.ghost ? Font.Normal : Font.Bold
            color: button.ink
            renderType: Theme.textRendering
        }
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.keyCap !== ""
            text: button.keyCap
            textColor: button.ghost ? Theme.inkDim : button.ink
            face: button.ghost ? Theme.fillHover : Qt.alpha(button.ink, 0.16)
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
