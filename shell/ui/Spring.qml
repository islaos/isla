// Frame-rate independent damped spring that chases `target`.
import Isla.Motion
import qs.services.state

// A damped spring that chases `target`, solved in closed form every frame.
// The engine is NativeSpring (packages/isla-motion), C++ so no JavaScript
// runs per frame; this file only ties it to Theme.reducedMotion.
//
// QML's SpringAnimation integrates on a fixed tick, which judders at 155 and
// 240 Hz. This one reads the real frame time, so the curve is identical on
// any refresh rate, and keeps its velocity when the target moves mid-flight,
// which is what makes interrupted morphs feel continuous.
//
// `response` (0.42) and `dampingFraction` (0.8) follow SwiftUI's
// spring(response: dampingFraction:): response is the undamped period in
// seconds, and a damping fraction below 1 overshoots before settling. It
// settles within `epsilon` (0.04) of the target. Under reduced motion
// (`snaps`) or while `follow` is on it snaps to every new target; a target
// set before the component completes snaps too.
//
// `window`: the window whose frames step the spring. Qt's animation clock
// ticks for every monitor's frames together (about 395 times a second with
// the desk's 155 and 240 Hz), so without one a spring that resizes the
// island steps, and relayouts it, more often than its window draws. With
// one, the clock's time adds up and the spring steps once per frame of that
// window, just before it is drawn. Any QQuickWindow, Quickshell's
// ProxiedWindow included. A stalled frame steps at most 1/30 s.
//
// `moving` is true while it chases; snap() jumps to the target, step(dt)
// advances it by hand, and kick() sets it moving with its current velocity
// (add to `velocity` first).
NativeSpring {
    snaps: Theme.reducedMotion
}
