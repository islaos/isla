// Circular toggle button with an optional progress ring.
import QtQuick
import qs.services.state
import qs.ui.circle

// Circular toggle-style button. `on` fills it with the accent; `level`
// (0..1, or -1 for none) draws a progress ring around the edge.
//
// Refined looks, all off by default: `dim` (a quiet glyph in ink dim that
// lights to ink on hover, fill press when pressed), `faint` (ink faint at
// rest: something unavailable), `toggled` (accent glyph and a 4 px accent
// dot, no fill), `lit` (accent glyph only), `solid` (the ink disc with a
// glyph of the sheet: the one play button; hovered, a 2 px fill hover ring
// shows around it, never a size change), `accent` (the accent disc with a
// glyph of `inkOnAccent`, as `on` draws it but not a toggle's state: a
// primary action, like the password field's send button).
// `available: false` fades it to 34% and
// ignores the pointer. With keyboard focus, Enter and Space click it; put a
// FocusRing inside to show that focus.
Item {
    id: button

    property string glyph
    property bool on: false
    property real level: -1
    property real diameter: 40
    property string label
    // Quiet buttons sit on an inset fill already, so they only light up on hover.
    property bool quiet: false
    property bool dim: false
    property bool toggled: false
    property bool faint: false
    property bool lit: false
    property bool solid: false
    property bool accent: false
    property bool available: true
    // Toggles announce a checked state to screen readers.
    property bool checkable: false
    property real glyphSize: Math.round(diameter * 0.43)
    property real glyphOffset: 0
    property real glyphScale: 1
    // Pins the hover look (scenes, a key hint showing the press).
    property bool pinHover: false
    readonly property bool hovered: mouse.containsMouse || pinHover
    // The accent laid over the face: a toggle that is on, or an accent action.
    readonly property bool filled: on || accent

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter
    opacity: available ? 1 : 0.34

    Accessible.role: checkable ? Accessible.CheckBox : Accessible.Button
    Accessible.name: label
    Accessible.checkable: checkable
    Accessible.checked: toggled
    Accessible.onPressAction: button.clicked()

    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    function faceColor() {
        if (solid)
            return Theme.ink;
        // `on` is the accent laid over this face (HoverFill, below), so the
        // face never fades between the opaque accent and a fill.
        if (dim && mouse.pressed)
            return Theme.fillPress;
        if (hovered)
            return Theme.fillHover;
        // The hover fill at alpha 0, not "transparent" (black): the fade
        // to the hover fill then keeps its colour (ui/motion/HoverFill).
        return quiet || dim || toggled || lit ? Qt.alpha(Theme.fillHover, 0) : Theme.fill;
    }

    function glyphColor() {
        if (solid)
            return Theme.sheet;
        if (filled)
            return Theme.inkOnAccent;
        if (toggled || lit)
            return Theme.accent;
        if (faint && !hovered)
            return Theme.inkFaint;
        return dim && !hovered ? Theme.inkDim : Theme.ink;
    }

    CircleFace {
        id: face

        anchors.fill: parent
        color: button.faceColor()
        scale: pressSpring.value
        on: button.filled
        toggled: button.toggled
        glyph: button.glyph
        glyphSize: button.glyphSize
        glyphOffset: button.glyphOffset
        glyphScale: button.glyphScale
        glyphColor: button.glyphColor()
    }

    // The press: a spring (0.2 / 0.62) so release overshoots a hair.
    Spring {
        id: pressSpring

        target: mouse.pressed ? 0.92 : 1
        response: 0.2
        dampingFraction: 0.62
        epsilon: 0.0005
        value: 1
    }

    // The solid disc's hover: colour only, just outside the face.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.fillHover
        visible: button.solid
        opacity: button.hovered ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 120
                easing.type: Easing.OutCubic
            }
        }
    }

    CircleLevelRing {
        anchors.fill: parent
        level: button.level
        diameter: button.diameter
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
