// The mail app's pill button (34, small 28): fill, accent or ghost, with an optional glyph and key cap; `busy` dims it and ignores clicks.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: button

    property string text
    property string glyph
    property string key
    property bool accent: false
    property bool ghost: false
    property bool small: false
    property bool busy: false
    property color textColor: accent ? Theme.inkOnAccent : (ghost && !mouse.containsMouse ? Theme.inkDim : Theme.ink)
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: row.implicitWidth + (small ? 24 : 30)
    implicitHeight: small ? 28 : 34
    radius: height / 2
    color: accent ? (hovered && !busy ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : hovered ? (ghost ? Theme.fill : Theme.fillHover) : ghost ? Qt.alpha(Theme.fill, 0) : Theme.fill
    opacity: busy ? 0.6 : 1
    scale: mouse.pressed && !busy ? 0.96 : 1
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: text
    Keys.onReturnPressed: if (!busy)
        clicked()
    Keys.onSpacePressed: if (!busy)
        clicked()

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    // Keyboard focus: a 2 px accent ring just outside.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: height / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: button.activeFocus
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
            color: button.textColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.text !== ""
            text: button.text
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pointSize: Theme.pt(button.small ? 12.5 : 13)
            font.weight: button.accent ? Font.Bold : Font.Normal
            color: button.textColor
            renderType: Theme.textRendering
        }
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.key !== ""
            key: button.key
            color: button.accent ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.18) : Theme.fillHover
            textColor: button.textColor
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: button.busy ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: if (!button.busy)
            button.clicked()
    }
}
