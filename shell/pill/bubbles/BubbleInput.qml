// Pointer input on one bubble: click grows it, right click opens its quick actions, drag merges it, push up closes its card.
import QtQuick

// SPEC 2.3.1 and 4.3. A parked bubble follows the pointer past the 6 px
// slop (y at 0.8) and merges when let go 3 px or less from the pill, else
// springs back to its slot. On an open card a drag does nothing but a push
// up of 30 px, which closes it; the card's own controls sit above this area
// and take their clicks first.
MouseArea {
    id: input

    required property var bubble

    property point start
    property bool dragging: false
    // This press moved past the slop: its click is not a click.
    property bool dragged: false
    property bool onCard: false
    property real gap: 1000
    property real bx: 0

    acceptedButtons: Qt.LeftButton | Qt.RightButton
    preventStealing: true
    cursorShape: bubble.cardOn ? Qt.ArrowCursor : dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

    function at(mouse) {
        return mapToItem(bubble.host, mouse.x, mouse.y);
    }

    function open() {
        const b = bubble;
        if (!b.def || !b.def.activateBubble(b.deck, b.entry))
            b.deck.bubbles.openCard(b.key);
    }

    // Enter or Space grows (or closes) it, Delete merges it, Menu or
    // Shift+F10 opens its quick actions with the first row focused.
    function keyPressed(event) {
        const b = bubble;
        const shiftF10 = event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier);
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
            b.cardOn ? b.deck.bubbles.closeCard() : open();
        else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && b.mode === "park")
            b.deck.bubbles.merge(b.key);
        else if (event.key === Qt.Key_Menu || shiftF10)
            b.deck.menu.show(b.key, "bubble");
        else
            return;
        event.accepted = true;
    }

    onPressed: mouse => {
        start = at(mouse);
        dragging = false;
        dragged = false;
        onCard = bubble.cardOn;
        bx = bubble.drawX;
        gap = 1000;
    }

    onPositionChanged: mouse => {
        if (onCard || !pressed || !(mouse.buttons & Qt.LeftButton) || bubble.mode !== "park" && bubble.mode !== "drag")
            return;
        const p = at(mouse);
        const dx = p.x - start.x;
        const dy = p.y - start.y;
        if (!dragging) {
            if (Math.hypot(dx, dy) < 6)
                return;
            dragging = true;
            dragged = true;
            bubble.deck.gesture = true;
            bubble.moves.beginDrag();
        }
        gap = bubble.moves.dragTo(bx + dx, Math.max(0, dy * 0.8));
    }

    onReleased: mouse => {
        const p = at(mouse);
        const b = bubble;
        if (onCard) {
            if (p.y - start.y < -30)
                b.deck.bubbles.closeCard();
            return;
        }
        if (!dragging)
            return;
        dragging = false;
        b.deck.gesture = false;
        if (gap <= 3)
            b.deck.bubbles.merge(b.key);
        else
            b.moves.fly();
    }

    onCanceled: {
        if (!dragging)
            return;
        dragging = false;
        bubble.deck.gesture = false;
        bubble.moves.fly();
    }

    onClicked: mouse => {
        const b = bubble;
        if (mouse.button === Qt.RightButton)
            b.deck.menu.show(b.key, "bubble", "pointer");
        else if (!onCard && !dragged && b.mode === "park")
            open();
    }
}
