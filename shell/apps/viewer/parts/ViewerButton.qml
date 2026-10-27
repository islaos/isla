// Isla Viewer's round button (36, glyph 18): quiet at rest, a fill on hover, a fill and the accent glyph while its state is on, its name and key in the viewer's tooltip.
import QtQuick
import qs.panel.hub
import qs.services.state
import qs.ui
import qs.ui.motion

// The mock's `.tb`: no fill at rest (`filled` keeps `fillHover` under it,
// Play's look), `fill` laid over on hover and `fillPress` pressed, both
// HoverFills, so no colour fades between alphas; `on` is the fill and
// the accent glyph (Info open, Loop on). `quiet` dims the glyph (Close,
// the zoom steps). Off `available` it fades to 0.4 and takes no pointer.
// `tips` (the frame's TipLayer) shows `tipTitle` and `tipKey` under it.
Item {
    id: button

    property string glyph
    property real glyphSize: 18
    property bool on: false
    property bool quiet: false
    property bool filled: false
    property bool available: true
    property string tipTitle
    property string tipKey
    property var tips: null
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: 36
    implicitHeight: 36
    opacity: available ? 1 : 0.4
    activeFocusOnTab: available

    Accessible.role: Accessible.Button
    Accessible.name: tipTitle
    Accessible.onPressAction: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    onHoveredChanged: tips?.track(button, hovered)

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.fillHover
        visible: button.on || button.filled
    }
    HoverFill {
        radius: width / 2
        color: Theme.fill
        on: button.hovered && !mouse.pressed
    }
    HoverFill {
        radius: width / 2
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }
    Glyph {
        anchors.centerIn: parent
        size: button.glyphSize
        text: button.glyph
        color: button.on ? Theme.accent : button.quiet && !button.hovered ? Theme.inkDim : Theme.ink
    }
    HubRing {
        shown: button.activeFocus
        cornerRadius: button.width / 2
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: button.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
