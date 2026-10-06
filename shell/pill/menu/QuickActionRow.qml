// One quick action: a 34 px row with a 16 px glyph, the label and an optional faint hint at the right.
import QtQuick
import qs.services.state
import qs.ui

// The mock's .f-qa-row: padding 0 12, gap 10, radius 14, label 13.5,
// glyph 16 in an 18 px box (ink dim, accent while `on`), hint 12 faint
// 24 px after the label (the flex gap plus its 14 px padding). Hover or
// keyboard focus fills it; a `keep` row that ran flashes the accent for
// 220 ms.
Item {
    id: row

    required property var action
    property bool focused: false
    property bool flashing: false

    signal triggered

    implicitWidth: 12 + 18 + 10 + label.implicitWidth + (hint.text !== "" ? 24 + hint.implicitWidth : 0) + 12
    implicitHeight: 34

    Rectangle {
        anchors.fill: parent
        radius: 14
        // Keyboard focus is the selected row (its text one level up), the
        // pointer a fill step; a run flashes the accent tint.
        color: row.flashing ? Theme.accentTint2 : row.focused ? Theme.selected : hover.hovered ? Theme.fillHover : "transparent"
    }

    Glyph {
        x: 12
        width: 18
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        text: row.action.glyph ?? ""
        color: row.focused ? Theme.ink : row.action.on ? Theme.accent : Theme.inkDim
    }

    Text {
        id: label

        x: 40
        anchors.verticalCenter: parent.verticalCenter
        text: row.action.label ?? ""
        color: Theme.ink
        font.family: Theme.font
        // The mock's 13.5 px: Qt sets whole pixels, so 14 a hair tighter.
        font.pixelSize: Theme.fs(14)
        font.letterSpacing: -0.25
    }

    Text {
        id: hint

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: row.action.hint ?? ""
        color: row.focused ? Theme.inkDim : Theme.inkFaint
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: row.triggered()
    }
}
