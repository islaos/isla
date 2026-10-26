// A property eased to `to` whenever `to` changes, stepped by one window's frames only (Isla.Wave's FrameTween); a NumberAnimation on Qt's clock without the module.
import QtQuick

// In place of `Behavior on <prop> { NumberAnimation { duration; easing.type } }`:
// `target`'s `prop` starts at `to`, and whenever `to` changes goes there
// from where it is over `duration` ms on `easing` (an Easing type; 0 ms
// jumps). The property must hold no binding of its own. A NumberAnimation
// would wake every exposed window while it runs (docs/qt.md, "The
// animation driver"); this asks only its window: `window` when given (a
// QQuickWindow, for a target outside the item tree), else the one this
// item is in. The engine is made on the first change, so a tile that
// never fades costs one write. jump() lands on `to` at once, whatever
// runs. An invisible item: never put one in a positioner.
Item {
    id: tween

    property QtObject target: null
    property string prop
    property real to: 0
    property int duration: 250
    property int easing: Easing.Linear
    property QtObject window: null

    visible: false

    property var engine: null
    // Completed: `to` set by its first binding is the start, not a change.
    property bool ready: false

    function write() {
        if (plain)
            plain.stop();
        if (target)
            target[prop] = to;
    }

    function jump() {
        if (engine)
            engine.jump();
        else
            write();
    }

    // The first change makes the engine, which then follows `to` itself;
    // without Isla.Wave each change restarts a NumberAnimation instead.
    function begin() {
        if (Waves.glides) {
            engine = Waves.createTween(tween, {
                target: Qt.binding(() => tween.target),
                property: Qt.binding(() => tween.prop),
                to: target[prop],
                duration: Qt.binding(() => tween.duration),
                easing: Qt.binding(() => tween.easing),
                window: Qt.binding(() => tween.window ?? tween.Window.window)
            });
            engine.to = Qt.binding(() => tween.to);
            return;
        }
        if (!plain)
            plain = Waves.plainTween(tween);
        // Set here: a binding to `to` could update after this runs.
        plain.to = to;
        plain.restart();
    }

    onToChanged: {
        if (!ready || engine)
            return;
        if (!target || duration <= 0)
            write();
        else
            begin();
    }
    Component.onCompleted: {
        write();
        ready = true;
    }

    property var plain: null
}
