// An app's routing chip on the Sound page: the output it plays on; a click moves it to the next output.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "App volumes": 28 high, padding 0 12, radius 14, `fill`; a 14 px
// `speaker`, the device's name 12 dim, `swapHorizontal` 14, 8 apart.
// Playing somewhere other than the default output (`moved`) it takes the
// accent tint with accent text. Hover moves the fill one step.
Rectangle {
    id: chip

    property string device
    property bool moved: false
    property bool focused: false

    signal clicked

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 28
    radius: 14
    // The chip's own fill changes at once; hover and press are overlays
    // whose alpha tops it up to the hover token's (fillHover, or
    // accentTint2 on the accent tint), only their opacity animating.
    readonly property color base: moved ? Theme.accentTint : Theme.fill
    readonly property color hoverToken: moved ? Theme.accentTint2 : Theme.fillHover

    color: base

    Accessible.role: Accessible.Button
    Accessible.name: "Plays on " + device + ", move to the next output"
    Accessible.onPressAction: chip.clicked()

    HoverFill {
        radius: 14
        color: chip.hoverToken
        under: chip.base
        on: mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: 14
        color: Theme.fillPress
        under: chip.base
        on: mouse.pressed
        instant: true
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: chip.moved ? Theme.accent : Theme.inkDim
            text: Theme.glyph.speaker
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            text: chip.device
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: chip.moved ? Theme.accent : Theme.inkDim
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: chip.moved ? Theme.accent : Theme.inkDim
            text: Theme.glyph.swapHorizontal
        }
    }

    Ring {
        shown: chip.focused
        cornerRadius: 14
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
