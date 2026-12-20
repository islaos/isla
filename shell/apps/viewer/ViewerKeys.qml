// Isla Viewer's keys (the mock's table): paging, zoom and pan for pictures, play, seek, volume, Loop and speed for videos, the actions, and Esc closing what is open first.
import QtQuick
import qs.apps.viewer.keys

// `handle(event)` from the frame's Keys.onPressed; true when it took the
// key. A video's keys go first (Shift with the arrows seeks), then a
// picture's (the arrows pan while zoomed), then the ones for any file.
// Esc closes the help, then Info, then unpins the docked strip (a pinned
// strip with one file is not shown, so it is skipped), then the viewer.
QtObject {
    id: keys

    required property var frame

    function handle(event) {
        const f = frame;
        if (Viewer.video ? videoKeys.handle(event, f) : pictureKeys.handle(event, f))
            return true;
        return any(event, f);
    }

    function any(event, f) {
        const ctrl = event.modifiers & Qt.ControlModifier;
        if (ctrl)
            return withCtrl(event);
        switch (event.key) {
        case Qt.Key_Escape:
            back(f);
            return true;
        case Qt.Key_Left:
        case Qt.Key_PageUp:
            Viewer.prev();
            return true;
        case Qt.Key_Right:
        case Qt.Key_PageDown:
            Viewer.next();
            return true;
        case Qt.Key_Home:
            Viewer.first();
            return true;
        case Qt.Key_End:
            Viewer.last();
            return true;
        default:
            return actions(event, f);
        }
    }

    function withCtrl(event) {
        if (event.key === Qt.Key_C)
            Viewer.copy();
        else if (event.key === Qt.Key_Z)
            Viewer.undo();
        else
            return false;
        return true;
    }

    function actions(event, f) {
        switch (event.key) {
        case Qt.Key_F:
            Viewer.showInFiles();
            return true;
        case Qt.Key_Delete:
            Viewer.moveToTrash();
            return true;
        case Qt.Key_I:
            f.infoOpen = !f.infoOpen;
            return true;
        case Qt.Key_S:
            f.stripPinned = !f.stripPinned;
            return true;
        case Qt.Key_Question:
            f.helpOpen = !f.helpOpen;
            return true;
        default:
            return false;
        }
    }

    function back(f) {
        if (f.helpOpen)
            f.helpOpen = false;
        else if (f.infoOpen)
            f.infoOpen = false;
        else if (f.stripDocked)
            f.stripPinned = false;
        else
            Viewer.close();
    }

    readonly property VideoKeys videoKeys: VideoKeys {}
    readonly property PictureKeys pictureKeys: PictureKeys {}
}
