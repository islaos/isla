// The floating camera's pointer: drag to move it, its edge to resize it, the wheel to zoom the picture, Ctrl and drag to choose what the frame shows.
import QtQuick
import Quickshell
import qs.services.camera
import "../services/camera/frame.js" as Rules

// Moving and resizing are handed to the compositor, which keeps the
// pointer until the button is up; it comes back with an enter, the moment
// to read where the window ended up (`returned`).
MouseArea {
    id: area

    required property var window
    required property real radius
    // The picture's rectangle in the frame (Rules.cover).
    required property var picture

    readonly property string grip: Rules.grip(mouseX, mouseY, width, height, radius)
    property bool framing: false
    property point last

    signal returned

    function edges() {
        const v = grip.startsWith("top") ? Edges.Top : Edges.Bottom;
        return v | (grip.endsWith("left") ? Edges.Left : Edges.Right);
    }

    function pan(dx, dy) {
        const s = FloatingCamera.settings;
        FloatingCamera.assign({
            x: s.x + Rules.panStep(dx, width, picture.width),
            y: s.y + Rules.panStep(dy, height, picture.height)
        });
    }

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    cursorShape: framing ? Qt.ClosedHandCursor : grip === "" || grip === "move" ? Qt.ArrowCursor : grip === "top-left" || grip === "bottom-right" ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor

    onContainsMouseChanged: if (containsMouse)
        returned()
    onPressed: mouse => {
        if (grip === "")
            return;
        if (mouse.modifiers & Qt.ControlModifier) {
            framing = true;
            last = Qt.point(mouse.x, mouse.y);
        } else if (grip === "move") {
            window.startSystemMove();
        } else {
            window.startSystemResize(edges());
        }
    }
    onPositionChanged: mouse => {
        if (!framing)
            return;
        pan(mouse.x - last.x, mouse.y - last.y);
        last = Qt.point(mouse.x, mouse.y);
    }
    onReleased: framing = false
    onCanceled: framing = false
    onWheel: wheel => FloatingCamera.set("zoom", FloatingCamera.settings.zoom * Math.pow(1.1, wheel.angleDelta.y / 120))
}
