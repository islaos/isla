// Isla Viewer's keys (the mock's table): paging, zoom and pan for pictures, play, seek, volume, Loop and speed for videos, the actions, and Esc closing what is open first.
import QtQuick

// `handle(event)` from the frame's Keys.onPressed; true when it took the
// key. A video's keys go first (Shift with the arrows seeks), then a
// picture's (the arrows pan while zoomed), then the ones for any file.
// Esc closes the help, then Info, then unpins the docked strip (a pinned
// strip with one file is not shown, so it is skipped), then the viewer.
QtObject {
    id: keys

    required property var frame
    readonly property int pan: 80

    function handle(event) {
        const f = frame;
        if (Viewer.video ? video(event, f) : picture(event, f))
            return true;
        return any(event, f);
    }

    function video(event, f) {
        const t = f.transport;
        const v = f.video;
        const shift = event.modifiers & Qt.ShiftModifier;
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_K:
            t?.toggle();
            return true;
        case Qt.Key_J:
            v?.seek(Math.max(0, v.positionMs - 5000));
            return true;
        case Qt.Key_L:
            v?.seek(Math.min(v.durationMs, v.positionMs + 5000));
            return true;
        case Qt.Key_Left:
        case Qt.Key_Right:
            if (!shift || !v)
                return false;
            v.seek(Math.max(0, Math.min(v.durationMs, v.positionMs + (event.key === Qt.Key_Left ? -5000 : 5000))));
            return true;
        default:
            return videoMore(event, f.playback);
        }
    }

    function videoMore(event, p) {
        switch (event.key) {
        case Qt.Key_Up:
            p.nudge(0.05);
            return true;
        case Qt.Key_Down:
            p.nudge(-0.05);
            return true;
        case Qt.Key_M:
            p.muted = !p.muted;
            return true;
        case Qt.Key_R:
            p.loop = !p.loop;
            return true;
        case Qt.Key_BracketLeft:
            p.step(-1);
            return true;
        case Qt.Key_BracketRight:
            p.step(1);
            return true;
        default:
            return false;
        }
    }

    function picture(event, f) {
        const port = f.port;
        if (!port)
            return false;
        const zoomed = port.zoomed;
        switch (event.key) {
        case Qt.Key_Plus:
        case Qt.Key_Equal:
            port.zoomIn();
            return true;
        case Qt.Key_Minus:
            port.zoomOut();
            return true;
        case Qt.Key_0:
            port.fit();
            return true;
        case Qt.Key_1:
            port.actual();
            return true;
        case Qt.Key_E:
            Viewer.edit();
            return true;
        default:
            return zoomed && panKey(event, port);
        }
    }

    function panKey(event, port) {
        const step = {
            [Qt.Key_Left]: [pan, 0],
            [Qt.Key_Right]: [-pan, 0],
            [Qt.Key_Up]: [0, pan],
            [Qt.Key_Down]: [0, -pan]
        }[event.key];
        if (!step)
            return false;
        port.panBy(step[0], step[1]);
        return true;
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
}
