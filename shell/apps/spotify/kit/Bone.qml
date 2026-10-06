// A skeleton bone for loading states: a fill-colored bar with a soft highlight sweeping across.
import QtQuick
import qs.services.state

// Size it like the text or art it stands for. The highlight band crosses
// every 1.4 s; under reduced motion the bone holds still at 80%.
Rectangle {
    id: bone

    readonly property bool sweeping: visible && !Theme.reducedMotion

    radius: 6
    color: Theme.fill
    opacity: sweeping ? 1 : 0.8
    clip: true

    // A band three bones wide, clear at its ends with a highlight at its
    // middle that lifts the fill to fillHover (ink 6.6% over ink 9% on
    // black), slid from -2w to +w as the CSS background-position sweep.
    Rectangle {
        id: band

        visible: bone.sweeping
        width: bone.width * 3
        height: bone.height
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0.35
                color: Qt.alpha(Theme.ink, 0)
            }
            GradientStop {
                position: 0.5
                color: Qt.alpha(Theme.ink, 0.066)
            }
            GradientStop {
                position: 0.65
                color: Qt.alpha(Theme.ink, 0)
            }
        }

        XAnimator on x {
            from: -2 * bone.width
            to: bone.width
            duration: 1400
            loops: Animation.Infinite
            running: bone.sweeping
        }
    }
}
