// Isla Viewer's video keys: play, seek, volume, mute, Loop and frame steps.
import QtQuick

// Shift with the arrows seeks; J and L seek 5 s. `handle(event, f)` is true
// when it took the key, `f` being the frame.
QtObject {
    id: keys

    function handle(event, f) {
        const t = f.transport;
        const v = f.video;
        const key = event.key;
        if (key === Qt.Key_Space || key === Qt.Key_K) {
            t?.toggle();
            return true;
        }
        const jump = {
            [Qt.Key_J]: -5000,
            [Qt.Key_L]: 5000
        }[key];
        if (jump !== undefined) {
            v?.seek(Math.max(0, Math.min(v.durationMs, v.positionMs + jump)));
            return true;
        }
        if (key === Qt.Key_Left || key === Qt.Key_Right) {
            if (!(event.modifiers & Qt.ShiftModifier) || !v)
                return false;
            v.seek(Math.max(0, Math.min(v.durationMs, v.positionMs + (key === Qt.Key_Left ? -5000 : 5000))));
            return true;
        }
        return more(event, f.playback);
    }

    function more(event, p) {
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
}
