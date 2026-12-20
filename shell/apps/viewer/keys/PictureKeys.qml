// Isla Viewer's picture keys: zoom, fit, actual size, Edit, and pan while zoomed.
import QtQuick
import qs.apps.viewer

// `handle(event, f)` is true when it took the key, `f` being the frame.
QtObject {
    id: keys

    readonly property int pan: 80

    function handle(event, f) {
        const port = f.port;
        if (!port)
            return false;
        const action = {
            [Qt.Key_Plus]: () => port.zoomIn(),
            [Qt.Key_Equal]: () => port.zoomIn(),
            [Qt.Key_Minus]: () => port.zoomOut(),
            [Qt.Key_0]: () => port.fit(),
            [Qt.Key_1]: () => port.actual(),
            [Qt.Key_E]: () => Viewer.edit()
        }[event.key];
        if (action) {
            action();
            return true;
        }
        return port.zoomed && panKey(event, port);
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
}
