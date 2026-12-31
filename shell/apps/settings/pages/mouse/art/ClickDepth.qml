// The button's travel from the side, with where it clicks and lets go, and a press to try it.
import QtQuick
import qs.control.parts
import qs.services.state
import "depth.js" as Depth

// SPEC "ClickDepth": a 2.4 s loop that pauses with `gate`; "Hold to try"
// stops it and the cap follows the hold, 600 ms down and 220 ms back.
// Under reduced motion nothing moves and a hold turns the cap accent.
Rectangle {
    id: depth

    property int actuation: 1
    // Without a rapid trigger control, 0 and no "Lets go" line.
    property int rapidTrigger: 0
    property int haptics: 0
    property int max: 10
    property bool dragged: false
    property bool focused: false
    required property var gate

    property real phase: 0
    readonly property real travel: hold.trying ? hold.travel : Depth.travel(phase, actuation, rapidTrigger, max)

    function tap() {
        hold.tap();
    }

    HoldPress {
        id: hold

        from: depth.travel
        max: depth.max
        actuation: depth.actuation
        rapidTrigger: depth.rapidTrigger
    }

    width: 176
    height: column.implicitHeight + 18
    radius: 14
    color: Theme.fill

    NumberAnimation on phase {
        from: 0
        to: 1
        duration: 2400
        loops: Animation.Infinite
        running: !Theme.reducedMotion && !hold.trying
        paused: running && !depth.gate.running
        onRunningChanged: if (!running)
            depth.phase = 0
    }

    Column {
        id: column

        x: 8
        y: 8
        width: parent.width - 16
        spacing: 6

        DepthDrawing {
            anchors.horizontalCenter: parent.horizontalCenter
            actuation: depth.actuation
            rapidTrigger: depth.rapidTrigger
            haptics: depth.haptics
            max: depth.max
            dragged: depth.dragged
            travel: depth.travel
            phase: hold.trying ? 0 : depth.phase
            clicked: hold.trying ? (hold.hit ? 1 : 0) : Depth.clicked(depth.phase)
        }

        PillButton {
            id: button

            width: parent.width
            small: true
            text: qsTrId("settings.mousePage.holdToTry")
            focused: depth.focused
            color: Theme.chip

            // Over the button's own click, which has no hold.
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: hold.press()
                onReleased: hold.release()
                onCanceled: hold.release()
            }
        }
    }
}
