// Frame-rate independent damped spring that chases `target`.
import QtQuick
import qs.services.state

// A damped spring that chases `target`, solved in closed form every frame.
//
// QML's SpringAnimation integrates on a fixed tick, which judders at 155 and
// 240 Hz. This one reads the real frame time, so the curve is identical on
// any refresh rate, and keeps its velocity when the target moves mid-flight,
// which is what makes interrupted morphs feel continuous.
//
// `response` and `dampingFraction` follow SwiftUI's spring(response:
// dampingFraction:): response is the undamped period in seconds, and a
// damping fraction below 1 overshoots before settling. Under reduced motion
// (Theme.reducedMotion) or while `follow` is on it snaps to every new target.
QtObject {
    id: spring

    property real target: 0
    property real value: 0
    property real velocity: 0
    property real response: 0.42
    property real dampingFraction: 0.8
    // Settled once within this distance of the target, in output units.
    property real epsilon: 0.04
    // Follows the target directly, without motion: the value is the
    // target on every change (a dragged pager drives the pill this way).
    property bool follow: false
    // The window whose frames step the spring. Qt's animation clock ticks
    // for every monitor's frames together (about 395 times a second with
    // the desk's 155 and 240 Hz), so without one a spring that resizes the
    // island steps, and relayouts it, more often than its window draws.
    // With one, the clock's time adds up and the spring steps once per
    // frame of that window, just before it is drawn.
    // A QtObject: the island's is Quickshell's ProxiedWindow, which the
    // QML Window type does not accept.
    property QtObject window: null
    readonly property bool moving: driver.running

    property bool _ready: false
    property real _elapsed: 0

    function snap() {
        driver.running = false;
        _elapsed = 0;
        velocity = 0;
        value = target;
    }

    function step(dt) {
        const d0 = value - target;
        const v0 = velocity;
        const w0 = 2 * Math.PI / Math.max(response, 0.01);
        const z = dampingFraction;
        let d, v;
        if (z < 1) {
            const a = z * w0;
            const wd = w0 * Math.sqrt(1 - z * z);
            const b = (v0 + a * d0) / wd;
            const e = Math.exp(-a * dt);
            const c = Math.cos(wd * dt);
            const s = Math.sin(wd * dt);
            d = e * (d0 * c + b * s);
            v = e * ((b * wd - a * d0) * c - (a * b + d0 * wd) * s);
        } else {
            const k = v0 + w0 * d0;
            const e = Math.exp(-w0 * dt);
            d = (d0 + k * dt) * e;
            v = (k - w0 * (d0 + k * dt)) * e;
        }
        if (Math.abs(d) < epsilon && Math.abs(v) < epsilon * 20) {
            snap();
            return;
        }
        velocity = v;
        value = target + d;
    }

    onTargetChanged: {
        if (_ready && !follow && !Theme.reducedMotion)
            driver.running = true;
        else
            snap();
    }
    onFollowChanged: {
        if (follow)
            snap();
    }

    Component.onCompleted: {
        value = target;
        _ready = true;
    }

    property FrameAnimation driver: FrameAnimation {
        running: false
        // A stalled frame (compositor hiccup) must not fling the spring.
        onTriggered: {
            if (spring.window)
                spring._elapsed += frameTime;
            else
                spring.step(Math.min(frameTime, 1 / 30));
        }
    }

    // Emitted by the window once the clock has advanced for its frame.
    property Connections frames: Connections {
        target: spring.window
        enabled: spring.driver.running

        function onAfterAnimating() {
            if (spring._elapsed <= 0)
                return;
            spring.step(Math.min(spring._elapsed, 1 / 30));
            spring._elapsed = 0;
        }
    }
}
