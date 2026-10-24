// The overview's keys while it holds the keyboard: the arrows and Tab move between workspaces, Enter goes, Esc closes; the keyboard leaving closes it.
import QtQuick

Item {
    id: keys

    property bool up: false
    // The overlay has had the keyboard since it came up.
    property bool held: false

    readonly property bool hasKeys: up && Window.active
    // The window still has the keyboard, up or fading: going somewhere
    // waits for it to let go (Overview.holdsKeys).
    readonly property bool windowActive: Window.active

    onWindowActiveChanged: Overview.holdsKeys = windowActive
    // An overlay whose monitor goes takes its keyboard with it, and closes
    // the overview it showed.
    Component.onDestruction: {
        if (windowActive)
            Overview.holdsKeys = false;
        if (up)
            Overview.close();
    }

    function press(event) {
        const k = event.key;
        if (k === Qt.Key_Escape)
            Overview.close();
        else if (k === Qt.Key_Right || k === Qt.Key_Tab)
            Overview.step(1, 0);
        else if (k === Qt.Key_Left || k === Qt.Key_Backtab)
            Overview.step(-1, 0);
        else if (k === Qt.Key_Down)
            Overview.step(0, 1);
        else if (k === Qt.Key_Up)
            Overview.step(0, -1);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
            Overview.commit();
    }

    focus: true
    Keys.onPressed: event => {
        event.accepted = true;
        keys.press(event);
    }

    onUpChanged: {
        held = false;
        if (up)
            forceActiveFocus();
    }
    onHasKeysChanged: {
        if (hasKeys)
            held = true;
        else if (held && up)
            Overview.close();
    }
}
