// A glance card's keyboard stops: Tab, Shift+Tab and the arrows move between them, Enter or Space activates the focused one; nothing is focused until a key moves.
import QtQuick

// The card lists its stops as keys ("back", "switch", "exit:<id>") in
// order and passes its key events to handle(). The focus ring shows only
// after a key (HANDOFF "focused": keyboard only); `focusKey` is "" until
// then and once its own stop leaves the list. activated(key) runs a stop.
QtObject {
    id: keys

    property var stops: []
    // The focused stop by its key, so it stays on the same stop while
    // others come and go (a peer going offline, a busy switch), and goes
    // (index -1) when its own stop does.
    property string current: ""
    readonly property int index: stops.indexOf(current)
    readonly property string focusKey: index >= 0 ? current : ""

    signal activated(string key)

    function move(step) {
        if (stops.length === 0)
            return;
        const at = index < 0 ? (step > 0 ? 0 : stops.length - 1) : (index + step + stops.length) % stops.length;
        current = stops[at];
    }

    // True when the key was one of the card's.
    function handle(event) {
        switch (event.key) {
        case Qt.Key_Tab:
        case Qt.Key_Down:
            move(1);
            return true;
        case Qt.Key_Backtab:
        case Qt.Key_Up:
            move(-1);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            if (focusKey === "")
                return false;
            activated(focusKey);
            return true;
        default:
            return false;
        }
    }
}
