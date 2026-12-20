// The app's keyboard: Esc layering, 1/2/3 modes, arrows, T, G, / or Ctrl+F, Ctrl+R, Ctrl+D, N, E, Del, J, then the mode's own keys.
import QtQuick
import qs.apps.calendar
import "../compose/draft/draft-out.js" as DraftOut

QtObject {
    id: keys

    required property var view
    // MainColumn (handleKey for the mode's rows and cursors) and the overlays (popover, sheet items).
    required property var main
    required property var overlays
    // Is a text field typing right now? Its keys stay with it.
    property bool typing: false

    signal closeWanted

    // True when the key did something (the event is then accepted).
    function handleKey(event) {
        const k = event.key;
        if (k === Qt.Key_Escape) {
            if (!view.closeTop())
                closeWanted();
            return true;
        }
        if (view.sheet !== "")
            return false;
        if (view.popover !== "") {
            const item = overlays.popoverItem;
            return !!item && typeof item.handleKey === "function" && item.handleKey(event);
        }
        if (view.searching && main.handleKey(event))
            return true;
        if (typing)
            return false;
        return shortcut(event) || modeKey(event);
    }

    function shortcut(event) {
        if (event.modifiers & Qt.MetaModifier)
            return false;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        if (ctrl)
            return ctrlShortcut(event.key);
        if (alt)
            return altShortcut(event.key);
        return plainShortcut(event.key);
    }

    function ctrlShortcut(key) {
        if (key === Qt.Key_F) {
            view.openSearch("");
            return true;
        }
        if (key === Qt.Key_R) {
            CalendarStore.refresh();
            return true;
        }
        if (key === Qt.Key_D) {
            const ev = view.selected;
            if (ev && !ev.readOnly)
                view.compose("form", DraftOut.duplicate(ev));
            return !!ev;
        }
        return false;
    }

    function altShortcut(key) {
        if (key === Qt.Key_Left || key === Qt.Key_Right) {
            view.step(key === Qt.Key_Right ? 1 : -1);
            return true;
        }
        return false;
    }

    function plainShortcut(key) {
        if (key === Qt.Key_Slash) {
            view.openSearch("");
            return true;
        }
        if (key === Qt.Key_F5) {
            CalendarStore.refresh();
            return true;
        }
        const action = plainActions()[key];
        if (!action)
            return false;
        action();
        return true;
    }

    function plainActions() {
        const a = {};
        a[Qt.Key_1] = () => view.setMode("agenda");
        a[Qt.Key_2] = () => view.setMode("week");
        a[Qt.Key_3] = () => view.setMode("month");
        a[Qt.Key_N] = () => view.compose("quick");
        a[Qt.Key_G] = () => view.openJump();
        a[Qt.Key_T] = () => view.goToday();
        a[Qt.Key_E] = () => view.edit();
        a[Qt.Key_Delete] = () => view.remove();
        a[Qt.Key_Backspace] = () => view.remove();
        a[Qt.Key_J] = () => view.join();
        return a;
    }

    // The mode's keys; in the agenda Left/Right step the days in view.
    function modeKey(event) {
        if (main.handleKey(event))
            return true;
        if (view.mode === "agenda" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
            view.step(event.key === Qt.Key_Right ? 1 : -1);
            return true;
        }
        return false;
    }
}
