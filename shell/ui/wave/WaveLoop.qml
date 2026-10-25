// A looping keyframe track on one property, stepped by its own window's frames only (Isla.Wave's Cycle); holds `rest` without the module.
import QtQuick

// Declarative like a SequentialAnimation of NumberAnimations: `keys`
// [v0 ... vn] joined by `durations` ms, each eased by `easings` (Easing
// types or bezier spline lists; none: linear), looping unless `loops` is
// false, starting over whenever `running` turns true, `offset` ms into the
// cycle after `delay` ms in that pose; `paused` holds it. Stopped, it
// writes `rest` when given; so does a shell without Isla.Wave, which then
// never moves. Qt's animations would wake every window while they run
// (docs/qt.md, "The animation driver"); this wakes only the window it is
// in. An invisible item, for its window: never put one in a positioner.
Item {
    id: loop

    property QtObject target: null
    property string prop
    property list<real> keys
    property list<int> durations
    property var easings: []
    property int offset: 0
    property int delay: 0
    property bool loops: true
    property var rest
    property bool running: false
    property bool paused: false

    visible: false

    property QtObject engine: null

    // Without Isla.Wave: the rest pose, again whenever it changes (reduced
    // motion turning on or off).
    function holdRest() {
        if (engine || !target || rest === undefined)
            return;
        const path = prop.split(".");
        let owner = target;
        for (const part of path.slice(0, -1))
            owner = owner[part];
        owner[path[path.length - 1]] = rest;
    }

    onRestChanged: holdRest()

    Component.onCompleted: {
        engine = Waves.createCycle(loop, {
            target: Qt.binding(() => loop.target),
            property: Qt.binding(() => loop.prop),
            window: Qt.binding(() => loop.Window.window),
            keys: Qt.binding(() => loop.keys),
            durations: Qt.binding(() => loop.durations),
            easings: Qt.binding(() => loop.easings),
            offset: Qt.binding(() => loop.offset),
            delay: Qt.binding(() => loop.delay),
            loops: Qt.binding(() => loop.loops),
            rest: Qt.binding(() => loop.rest),
            paused: Qt.binding(() => loop.paused),
            running: Qt.binding(() => loop.running)
        });
        holdRest();
    }
}
