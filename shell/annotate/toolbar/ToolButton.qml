// One of Annotate's round tool buttons: 36 px with a 20 px glyph, the fill under a moving pointer, and on its tool (or Freeze) `fillHover` with the glyph in accent.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Beyond Noctalia", Annotate: tool buttons 36, the selected one
// `fillHover` with an `accent` glyph. Hover `fill` faded by opacity
// (HoverFill), pressed `fillPress`; disabled at 0.34 with no pointer.
Item {
    id: button

    property string glyph
    property string label
    property bool on: false
    property bool available: true

    signal clicked

    implicitWidth: 36
    implicitHeight: 36
    opacity: available ? 1 : 0.34

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: on
    Accessible.onPressAction: if (available)
        clicked()

    HoverFill {
        radius: 18
        color: Theme.fillHover
        on: button.on
    }
    HoverFill {
        radius: 18
        color: Theme.fill
        on: !button.on && mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: 18
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }

    Glyph {
        anchors.centerIn: parent
        size: 20
        color: button.on ? Theme.accent : Theme.ink
        text: button.glyph
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: button.available
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
