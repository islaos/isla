// The picker tray's keyboard: maps keys to the controller's actions; Quick Look takes them while open.
import QtQuick

// `handle(event)` returns whether the key was used, for `event.accepted`.
QtObject {
    id: keys

    required property TrayController controller

    function handle(event) {
        const c = keys.controller;
        if (c.look.open)
            return c.look.handleKey(event);
        return keys.move(event.key) || keys.browse(event) || keys.act(event);
    }

    // Left, Right, Home and End walk the strip.
    function move(key) {
        const c = keys.controller;
        switch (key) {
        case Qt.Key_Left:
            c.moveTo(c.cursor - 1);
            return true;
        case Qt.Key_Right:
            c.moveTo(c.cursor + 1);
            return true;
        case Qt.Key_Home:
            c.moveTo(0);
            return true;
        case Qt.Key_End:
            c.moveTo(c.entries.length - 1);
            return true;
        }
        return false;
    }

    // Space picks (or opens a folder, Shift previews), P previews, Up and
    // Backspace go back, Down opens a folder, Tab and Backtab cycle places.
    function browse(event) {
        const c = keys.controller;
        const entry = c.entries[c.cursor];
        switch (event.key) {
        case Qt.Key_Space:
            if (event.modifiers & Qt.ShiftModifier)
                c.preview(c.cursor);
            else if (entry && entry.dir)
                c.enter(entry);
            else
                c.toggle(entry);
            return true;
        case Qt.Key_P:
            c.preview(c.cursor);
            return true;
        case Qt.Key_Up:
        case Qt.Key_Backspace:
            c.back();
            return true;
        case Qt.Key_Down:
            if (entry && entry.dir)
                c.enter(entry);
            return true;
        case Qt.Key_Tab:
            c.nextPlace(1);
            return true;
        case Qt.Key_Backtab:
            c.nextPlace(-1);
            return true;
        }
        return false;
    }

    // Esc cancels, F flips the type filter, Ctrl+A picks every file,
    // Enter attaches.
    function act(event) {
        const c = keys.controller;
        switch (event.key) {
        case Qt.Key_Escape:
            c.cancel();
            return true;
        case Qt.Key_F:
            if (c.types.length > 0)
                c.showAll = !c.showAll;
            return true;
        case Qt.Key_A:
            if ((event.modifiers & Qt.ControlModifier) && c.multiple) {
                c.selected = c.entries.filter(e => !e.dir);
                return true;
            }
            return false;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            c.attach();
            return true;
        }
        return false;
    }
}
