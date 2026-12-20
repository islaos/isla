// The share picker's keyboard: arrows and Tab move the selection, Enter shares, Esc cancels.
import QtQuick

Item {
    id: keys

    signal moved(int dx, int dy)
    signal accepted
    signal cancelled

    focus: true
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape)
            keys.cancelled();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            keys.accepted();
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab)
            keys.moved(-1, 0);
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
            keys.moved(1, 0);
        else if (event.key === Qt.Key_Up)
            keys.moved(0, -1);
        else if (event.key === Qt.Key_Down)
            keys.moved(0, 1);
        else
            return;
        event.accepted = true;
    }
}
