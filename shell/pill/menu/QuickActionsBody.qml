pragma ComponentBehavior: Bound

// The quick actions card with its concave neck and shadow, and the spring in and the fade out.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.ui

Item {
    id: body

    required property var qa
    readonly property point at: qa.anchorOf()
    readonly property alias card: card
    readonly property alias neck: neck

    x: Math.round(at.x - width / 2)
    y: Math.round(at.y)
    width: card.width
    height: 12 + card.height
    visible: card.opacity > 0.001 || neckScale.yScale > 0.001
    state: qa.open && qa.entry ? "shown" : "" // i18n: not text

    MenuNeck {
        id: neck

        anchors.horizontalCenter: parent.horizontalCenter
        transform: Scale {
            id: neckScale

            yScale: 0
        }
    }

    RectangularShadow {
        anchors.fill: card
        radius: 20
        blur: 30
        offset.y: 10
        color: Theme.shadow
        opacity: card.opacity
        scale: card.scale
        transformOrigin: Item.Top
    }

    QuickActionsCard {
        id: card

        y: 12
        head: body.qa.head
        rows: body.qa.rows
        focusIndex: body.qa.focusIndex
        flashIndex: body.qa.flashIndex
        shown: body.state === "shown"
        onRun: i => body.qa.run(i)
        onKeyPressed: event => body.qa.keyPressed(event)
        onHoverChanged: hovered => body.qa.menu.hovered = hovered && body.qa.open
    }

    states: State {
        name: "shown" // i18n: not text

        PropertyChanges {
            card.opacity: 1
            card.scale: 1
            neckScale.yScale: 1
        }
    }

    transitions: [
        Transition {
            to: "shown"

            NumberAnimation {
                target: neckScale
                property: "yScale"
                duration: Theme.reducedMotion ? 0 : 260
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: Theme.reducedMotion ? 0 : 40
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: card
                        property: "scale"
                        duration: Theme.reducedMotion ? 0 : 340
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.4
                    }
                    NumberAnimation {
                        target: card
                        property: "opacity"
                        duration: Theme.reducedMotion ? 140 : 200
                        easing.type: Easing.OutCubic
                    }
                }
            }
        },
        Transition {
            from: "shown"

            NumberAnimation {
                targets: [card, neckScale]
                properties: "scale,yScale,opacity"
                duration: Theme.reducedMotion ? 140 : 180
                easing.type: Easing.OutCubic
            }
        }
    ]
}
