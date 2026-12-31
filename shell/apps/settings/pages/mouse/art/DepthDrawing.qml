// The drawn side view: walls and ticks, the cap at `travel`, the haptic rings and the two lines.
import QtQuick
import qs.services.state
import qs.ui.motion
import "depth.js" as Depth

// 156 x 178, 13 px a step at 10 steps.
Item {
    id: art

    property int actuation: 1
    property int rapidTrigger: 0
    property int haptics: 0
    property int max: 10
    property bool dragged: false
    property real travel: 0
    property real phase: 0
    property real clicked: 0

    readonly property real step: 130 / max
    readonly property int lets: Math.max(0, actuation - rapidTrigger)

    implicitWidth: 156
    implicitHeight: 178

    Accessible.role: Accessible.Graphic
    Accessible.name: qsTrId("settings.mousePage.buttonTravel").arg(max).arg(actuation)

    DepthScale {
        max: art.max
        step: art.step
    }

    HapticRings {
        y: 26 + act.at * art.step - 11
        phase: art.phase
        haptics: art.haptics
    }

    Item {
        transform: Translate {
            y: art.travel * art.step
        }

        Rectangle {
            x: 33
            y: 10
            width: 38
            height: 14
            radius: 7
            color: Theme.ink

            Rectangle {
                anchors.fill: parent
                radius: 7
                color: Theme.accent
                opacity: art.clicked
            }
        }
        Rectangle {
            x: 49
            y: 22
            width: 6
            height: 6
            radius: 1
            color: Theme.border
        }
    }

    DepthLine {
        id: act

        at: travelled.value
        step: art.step
        strong: true
        text: qsTrId("settings.mousePage.clicksAt").arg(art.actuation)

        ValueSpring {
            id: travelled

            target: art.actuation
            follow: art.dragged
            window: art.Window.window
        }
    }

    DepthLine {
        visible: art.rapidTrigger > 0
        at: released.value
        step: art.step
        text: qsTrId("settings.mousePage.letsGo")
        // Lifted clear of the click's label when the two are close.
        raised: art.actuation - art.lets < 1.2

        ValueSpring {
            id: released

            target: art.lets
            follow: art.dragged
            window: art.Window.window
        }
    }
}
