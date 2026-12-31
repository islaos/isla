// The battery outline and its fill, which grows from the left on a spring; a sheen crosses it twice on plug in.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: cell

    // 0 to 1, as drawn (BatteryMark springs it).
    property real level: 0
    property color fill: Theme.success

    function shine() {
        if (!Theme.reducedMotion)
            sheen.restart();
    }

    function stopShine() {
        sheen.stop();
        shineBar.x = -shineBar.width;
    }

    width: 28
    height: 12

    Rectangle {
        width: 24
        height: 12
        radius: 4
        color: "transparent"
        border.width: 1.5
        border.color: Theme.inkDim

        Rectangle {
            id: bar

            x: 3
            y: 3
            width: 18
            height: 6
            radius: 1
            color: cell.fill
            transform: Scale {
                xScale: Math.max(0, Math.min(1, cell.level))
            }

            Behavior on color {
                enabled: !Theme.reducedMotion

                ColorAnimation {
                    duration: 220
                }
            }
        }

        Item {
            x: 3
            y: 3
            width: 18
            height: 6
            clip: true
            visible: sheen.running

            Rectangle {
                id: shineBar

                x: -width
                width: 8
                height: 6
                color: Theme.knob
                opacity: 0.7
            }
        }
    }
    Rectangle {
        x: 26
        y: 4
        width: 2
        height: 4
        radius: 1
        color: Theme.inkDim
    }

    NumberAnimation {
        id: sheen

        target: shineBar
        property: "x"
        from: -8
        to: 18
        duration: 900
        loops: 2
        easing.type: Easing.OutCubic
    }
}
