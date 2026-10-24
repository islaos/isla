// The switcher overlay's keys while it holds the keyboard: Tab and the arrows step, Enter and Alt's release switch, Esc cancels; the keyboard leaving cancels.
import QtQuick

// Hyprland's binds take Alt+Tab, Shift+Tab and Alt's release first
// (modules/hyprland.conf; Alt's release still reaches the overlay too);
// Esc, the arrows and Enter are the overlay's own. Any other key pressed
// without Alt means Alt went up unseen, which switches as its release
// would; a modifier pressed alone (Shift before Shift+Tab, Ctrl, Super)
// is no such key.
Item {
    id: keys

    property bool up: false
    // The overlay has had the keyboard since it came up.
    property bool held: false

    readonly property bool hasKeys: up && Window.active
    // The window still has the keyboard, up or fading: a switch waits for
    // it to let go (Switcher.holdsKeys).
    readonly property bool windowActive: Window.active

    onWindowActiveChanged: Switcher.holdsKeys = windowActive
    // An overlay whose monitor goes takes its keyboard with it, and ends
    // the switcher it showed.
    Component.onDestruction: {
        if (windowActive)
            Switcher.holdsKeys = false;
        if (up)
            Switcher.cancel();
    }

    readonly property var lone: [Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_CapsLock]

    function press(event) {
        if (event.key === Qt.Key_Escape)
            Switcher.cancel();
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right)
            Switcher.step(1);
        else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left)
            Switcher.step(-1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            Switcher.commit();
        else if (!(event.modifiers & Qt.AltModifier) && !lone.includes(event.key))
            Switcher.commit();
    }

    focus: true
    Keys.onPressed: event => {
        event.accepted = true;
        keys.press(event);
    }
    Keys.onReleased: event => {
        event.accepted = true;
        if (event.key === Qt.Key_Alt)
            Switcher.commit();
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
            Switcher.cancel();
    }
}
