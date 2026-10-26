// A Spring stepped by one window's frames only (Isla.Wave's FrameSpring), so its motion wakes no other window; a Spring on Qt's clock without the module.
import QtQuick
import Isla.Motion
import qs.services.state

// Spring's model (shell/ui/Spring.qml): chases `target` with `response`,
// `dampingFraction` and `epsilon`, snapping under reduced motion. A Spring
// steps on Qt's animation clock, and while anything runs there every
// exposed window renders each of its frames (docs/qt.md, "The animation
// driver"): both islands and both wallpapers redraw through an overlay's
// open. This one steps on `window`'s frames (a QQuickWindow) and asks that
// window alone; moving without one, it waits for it. `value` and `moving`
// read the engine; jump(v) puts it at v, at rest.
QtObject {
    id: spring

    property real target: 0
    property real response: 0.42
    property real dampingFraction: 0.8
    property real epsilon: 0.04
    property QtObject window: null

    readonly property real value: engine ? engine.value : target
    readonly property bool moving: engine ? engine.moving : false

    function jump(v) {
        engine.value = v;
        engine.velocity = 0;
    }

    property var engine: null

    // Spring's own engine: shell/ui's Spring is this NativeSpring with
    // `snaps` bound, and qs.ui imports this module, never the other way.
    readonly property Component plain: Component {
        NativeSpring {}
    }

    Component.onCompleted: {
        const props = {
            target: Qt.binding(() => spring.target),
            response: Qt.binding(() => spring.response),
            dampingFraction: Qt.binding(() => spring.dampingFraction),
            epsilon: Qt.binding(() => spring.epsilon),
            window: Qt.binding(() => spring.window),
            snaps: Qt.binding(() => Theme.reducedMotion)
        };
        engine = Waves.createSpring(spring, props) ?? plain.createObject(spring, props);
    }
}
