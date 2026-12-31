pragma Singleton

// Isla.Wave's components (wave/NativeOscillator, NativeCycle, NativeFrameSpring, NativeFrameTween), compiled once on first use; without the module, a warning, nothing loops and WaveSpring and WaveTween run on Qt's clock.
import QtQuick
import Quickshell
import qs.services.state

// Nothing imports Isla.Wave by name but the Native*.qml files here,
// loaded by URL: a shell whose QML_IMPORT_PATH lacks isla-native still
// loads, what would loop (the waveform, every pulse) holds its
// rest pose, and WaveSpring and WaveTween fall back to Spring and
// NumberAnimation (an isla-native older than FrameSpring costs those
// alone). A component that failed to load is never instantiated (`ok`
// and `glides` first).
Singleton {
    id: root

    readonly property Component oscillator: Qt.createComponent(Qt.resolvedUrl("NativeOscillator.qml"), Component.PreferSynchronous, root)
    readonly property Component cycle: Qt.createComponent(Qt.resolvedUrl("NativeCycle.qml"), Component.PreferSynchronous, root)
    readonly property Component spring: Qt.createComponent(Qt.resolvedUrl("NativeFrameSpring.qml"), Component.PreferSynchronous, root)
    readonly property Component tween: Qt.createComponent(Qt.resolvedUrl("NativeFrameTween.qml"), Component.PreferSynchronous, root)
    readonly property bool ok: ready(oscillator) && ready(cycle)
    readonly property bool glides: ready(spring) && ready(tween)

    function ready(c) {
        return c !== null && c.status === Component.Ready;
    }

    // An Oscillator writing into `target`'s `property` with `props`, owned
    // by `parent`; null without the module.
    function create(parent, props) {
        return ok ? oscillator.createObject(parent, props) : null;
    }

    // A Cycle with `props`, owned by `parent`; null without the module.
    function createCycle(parent, props) {
        return ok ? cycle.createObject(parent, props) : null;
    }

    // A FrameSpring with `props`, owned by `parent`; null without it.
    function createSpring(parent, props) {
        return glides ? spring.createObject(parent, props) : null;
    }

    // A spring stepped by its window's frames alone, in place of `Spring
    // { ... }` (shell/ui/Spring.qml): a FrameSpring, the same model and
    // API (target, value, velocity, response, dampingFraction, epsilon,
    // follow, window, moving, snap, step, kick), snapping under reduced
    // motion; without Isla.Wave the NativeSpring that Spring is. `props`
    // as for createObject (Qt.binding for live ones), owned by `parent`.
    // Each call has a component of its own (the engine keeps the type
    // compiled): making one spring can evaluate a binding that makes
    // another, and a component refuses a new instance while one of its
    // own is still being made.
    function windowSpring(parent, props) {
        const all = Object.assign({
            snaps: Qt.binding(() => Theme.reducedMotion)
        }, props);
        const url = Qt.resolvedUrl(glides ? "NativeFrameSpring.qml" : "PlainSpring.qml");
        return Qt.createComponent(url, Component.PreferSynchronous, parent).createObject(parent, all);
    }

    // A FrameTween with `props`, owned by `parent`; null without it.
    function createTween(parent, props) {
        return glides ? tween.createObject(parent, props) : null;
    }

    // The fallback of WaveTween `tween`: a NumberAnimation on its target,
    // property and duration, with its easing, owned by it; made on its
    // first change.
    function plainTween(tween) {
        const anim = plain.createObject(tween, {
            target: Qt.binding(() => tween.target),
            property: Qt.binding(() => tween.prop),
            duration: Qt.binding(() => tween.duration)
        });
        (anim as NumberAnimation).easing.type = tween.easing;
        return anim;
    }

    readonly property Component plain: Component {
        NumberAnimation {}
    }

    function warn(what, list) {
        const bad = list.find(c => !ready(c));
        console.warn("isla: " + what + " (Isla.Wave did not load): " + (bad ? bad.errorString().trim() : "no component")); // i18n: not text
    }

    Component.onCompleted: {
        if (!ok)
            warn("nothing loops, the waveform and the pulses hold still", [oscillator, cycle]); // i18n: not text
        if (!glides)
            warn("overlays and fades step on Qt's clock, which wakes every window", [spring, tween]); // i18n: not text
    }
}
