// The press scale of a pressable surface: a light spring that sinks while pressed and bounces a hair on release.
import qs.ui

// Bind `scale: press.value` on the surface that sinks. `amount` follows the
// mock's kit by footprint: 0.92 small circles, 0.96 capsules, 0.97 tiles,
// 0.985 rows. The spring (response 0.2, damping 0.62) keeps its velocity
// when the press ends mid-flight; reduced motion snaps it (Spring.qml).
Spring {
    property bool pressed: false
    property real amount: 0.985

    target: pressed ? amount : 1
    response: 0.2
    dampingFraction: 0.62
    epsilon: 0.0005
    value: 1
}
