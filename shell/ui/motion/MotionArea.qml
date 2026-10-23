// A hover MouseArea whose `moved` fires only on real pointer motion, never for content moving under a resting pointer.
import QtQuick
import "pointer.js" as Pointer

// Qt sends hover events to whatever lands under a still pointer when the
// scene changes (a list rebuilt by a new query, a scroll, a page swap), so
// onEntered and onPositionChanged alone let a resting pointer steal a
// keyboard selection. `moved` compares the pointer's global position with
// the last one any MotionArea saw instead.
MouseArea {
    id: area

    // The pointer really moved over this area: hover may select.
    signal moved

    // Hovered and really moved since entering: for a hover tint that reads
    // like a selection.
    readonly property bool hot: containsMouse && _moved
    property bool _moved: false

    function _sight() {
        const p = area.mapToGlobal(area.mouseX, area.mouseY);
        if (!Pointer.moved(p.x, p.y))
            return;
        area._moved = true;
        area.moved();
    }

    hoverEnabled: true
    onEntered: _sight()
    onPositionChanged: _sight()
    onExited: _moved = false
    // A new area means rows were (re)built, maybe under a resting pointer:
    // its next hover is a baseline, not a move.
    Component.onCompleted: Pointer.forget()
}
