// Small rounded toggle label for picker places, filters and print options.
import QtQuick
import qs.apps.files.widgets
import qs.services.state
import qs.ui
import qs.ui.motion

// A small rounded label that picks something: a place, a filter, a paper
// size. `on` raises it onto a fill, `tinted` washes it with the accent (an
// active filter), `outline` rings it (an option that is off).
Rectangle {
    id: chip

    property string text
    property string glyph
    property bool on: false
    property bool tinted: false
    property bool outline: false
    property real size: 28
    // Demo mode: blurs the label (a folder's name outside ~/Demo).
    property bool veiled: false
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: row.implicitWidth + Math.round(size * 0.86)
    implicitHeight: size
    radius: height / 2
    color: tinted ? Qt.alpha(Theme.fill, 0) : (on ? Theme.fillHover : (hovered ? Theme.fill : Qt.alpha(Theme.fill, 0)))
    border.width: outline ? 1 : 0
    border.color: Theme.fillHover
    Accessible.role: Accessible.Button
    Accessible.name: text

    // The accent wash fades in by opacity over the ink fills.
    HoverFill {
        anchors.fill: parent
        radius: chip.radius
        color: chip.hovered ? Theme.accentTint2 : Theme.accentTint
        on: chip.tinted
        duration: 120

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(chip.size * 0.2)

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.glyph !== ""
            text: chip.glyph
            size: Math.round(chip.size * 0.54)
            color: label.color
        }

        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            text: chip.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(chip.size * 0.45))
            color: chip.on || chip.tinted || chip.outline || chip.hovered ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
            layer.enabled: chip.veiled
            layer.effect: DemoBlur {}
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }
}
