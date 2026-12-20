// The polkit card's keyboard stop for everything but the field: Tab steps, Enter acts, Esc cancels, and nothing but Esc acts until the card arms.
import QtQuick
import qs.services.polkit

Item {
    id: keys

    property bool armed: false

    signal step(int dir)
    signal act
    signal early

    // A held Esc or Enter repeats: only its first press acts.
    Keys.onPressed: event => {
        if (event.isAutoRepeat && [Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter].includes(event.key))
            event.accepted = true;
        else if (event.key === Qt.Key_Escape)
            Polkit.pressEscape();
        else if (!keys.armed)
            keys.early();
        else if (event.key === Qt.Key_Tab)
            keys.step(1);
        else if (event.key === Qt.Key_Backtab)
            keys.step(-1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            keys.act();
        else
            return;
        event.accepted = true;
    }

    // Over everything on the card, seeing every press first: until the card
    // arms a press only restarts the wait; then it passes through.
    anchors.fill: parent
    z: 1
    MouseArea {
        anchors.fill: parent
        onPressed: mouse => {
            mouse.accepted = !keys.armed;
            if (!keys.armed)
                keys.early();
        }
    }
}
