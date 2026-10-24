pragma ComponentBehavior: Bound

// The palettes of a source as pills that wrap: the chosen one on the overlay in bold ink, the rest on the fill; the page's keys move it.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui.motion

// For lists too long for one segmented control (Noctalia's cache can hold
// dozens). Pills 28 high, padding 0 12, radius 14, 8 apart, 12 px, as the
// segmented items; hover `fillHover` over the fill. `names` are the values
// and labels at once.
Flow {
    id: chips

    property var names: []
    property string current
    property string label
    property bool focused: false

    signal picked(string name)

    readonly property int at: names.indexOf(current)

    function step(dir) {
        const i = Math.max(0, Math.min(names.length - 1, at + dir));
        if (i !== at)
            picked(names[i]);
    }

    spacing: 8

    Accessible.role: Accessible.List
    Accessible.name: label + ": " + current

    Repeater {
        model: chips.names

        delegate: Rectangle {
            id: chip

            required property string modelData
            readonly property bool on: modelData === chips.current

            width: text.implicitWidth + 24
            height: 28
            radius: 14
            color: on ? Theme.overlay : Theme.fill

            HoverFill {
                radius: 14
                color: Theme.fillHover
                under: Theme.fill
                on: !chip.on && mouse.hot
            }

            Text {
                id: text

                anchors.centerIn: parent
                text: chip.modelData
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: chip.on ? Font.Bold : Font.Normal
                color: chip.on ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }

            Ring {
                shown: chip.on && chips.focused
                cornerRadius: 14
            }

            MotionArea {
                id: mouse

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: chips.picked(chip.modelData)
            }
        }
    }
}
