pragma ComponentBehavior: Bound
// A rounded calendar chip: glyph or colour dot, label, optional account mark, tag and chevron; on, tinted, outlined or dashed.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// The mock's c-chip. `on` fills it with the accent (an answer, a choice),
// `tint` with the accent at 16% (Google Meet on), `outline` draws a 1 px
// ring (Somente leitura), `dashed` a dashed one (a missing field you can
// click). `danger` turns `on` red (No chosen). Clickable when `clickable`.
Rectangle {
    id: chip

    property string text
    property string glyph
    property color dot: "transparent"
    property string mark
    property string tag
    property string tail
    property bool on: false
    property bool tint: false
    property bool outline: false
    property bool dashed: false
    property bool danger: false
    property bool bold: false
    property bool clickable: true
    property bool numeric: false
    property real size: 28
    property real fontSize: size >= 28 ? 12.5 : 12
    property real pad: size >= 28 ? 12 : 10
    property color face: Theme.fill
    property color glyphColor: chip.inkColor
    readonly property bool hovered: mouse.containsMouse
    readonly property color inkColor: on ? (danger ? Theme.inkOnDanger : Theme.inkOnAccent) : tint ? Theme.accent : dashed && !hovered ? Theme.inkFaint : outline ? Theme.inkDim : Theme.ink

    signal clicked

    implicitWidth: row.implicitWidth + 2 * pad
    implicitHeight: size
    radius: height / 2
    // The rest face; `on` and `tint` fade in over it by opacity (below), so
    // no colour animates between the accent and a translucent fill.
    color: tint ? Qt.alpha(Theme.fill, 0) : dashed || outline ? (hovered && clickable ? Theme.fill : Qt.alpha(Theme.fill, 0)) : hovered && clickable ? Theme.fillHover : face
    border.width: outline ? 1 : 0
    border.color: Theme.fillHover
    scale: mouse.pressed ? 0.96 : 1

    Accessible.role: Accessible.Button
    Accessible.name: text
    Keys.onReturnPressed: chip.clicked()
    Keys.onSpacePressed: chip.clicked()

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    HoverFill {
        anchors.fill: parent
        anchors.margins: chip.border.width
        radius: chip.radius - chip.border.width
        color: Theme.accentTint
        on: chip.tint && !chip.on
    }
    HoverFill {
        anchors.fill: parent
        anchors.margins: chip.border.width
        radius: chip.radius - chip.border.width
        color: chip.danger ? Theme.danger : Theme.accent
        on: chip.on
    }

    ChipDash {
        host: chip
    }

    ChipRow {
        id: row

        host: chip
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: chip.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
