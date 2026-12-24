pragma ComponentBehavior: Bound

// The Features map's card (HANDOFF "Overlay dialog", as the overview's): the sheet with a hairline ring and a deep shadow, the head, every feature in four columns of areas, and the foot.
import QtQuick
import QtQuick.Effects
import qs.services.guide
import qs.services.state
import qs.ui.scroll
import "map.js" as Map

// 1280 wide (Map), its height every column whole, or `room` with the
// columns scrolling under the head when a small monitor or a large
// interface size leaves less. Built only while the map shows (the
// window's Loader); the plan is read once, so a keystroke rebuilds no row.
Rectangle {
    id: card

    property real room: 984
    property bool up: false

    readonly property var plan: Map.plan(IslaState.featureView)
    readonly property var places: Map.places(IslaState.featureView)

    // Keeps the keyboard's row in view.
    function follow() {
        const p = places[Guide.selected];
        if (!p || !Guide.keyed)
            return;
        if (p.y - 12 < flick.contentY)
            flick.contentY = Math.max(0, p.y - 36);
        else if (p.y + 32 + 12 > flick.contentY + flick.height)
            flick.contentY = Math.min(flick.contentHeight - flick.height, p.y + 44 - flick.height);
    }

    width: Map.cardWidth()
    height: Math.min(room, Map.fullHeight(IslaState.featureView))
    radius: 34
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line

    Connections {
        target: Guide

        function onSelectedChanged() {
            card.follow();
        }
    }

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: card.radius
        blur: 80
        offset.y: 24
        color: Theme.shadow
    }

    GuideHead {
        id: head

        x: 24
        y: 20
        width: card.width - 48
        up: card.up
        places: card.places
    }

    Flickable {
        id: flick

        x: 24
        y: head.y + head.height + 16
        width: card.width - 48
        height: card.height - Map.fixedHeight()
        contentWidth: width
        contentHeight: columns.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: interactive

        Row {
            id: columns

            spacing: 16

            Repeater {
                model: card.plan

                delegate: Column {
                    id: column

                    required property var modelData

                    width: (flick.width - 3 * 16) / 4
                    spacing: 12

                    Repeater {
                        model: column.modelData.areas

                        delegate: Column {
                            id: area

                            required property var modelData

                            width: column.width

                            Text {
                                x: 8
                                height: 24
                                verticalAlignment: Text.AlignTop
                                text: area.modelData.title
                                font.family: Theme.font
                                font.pixelSize: Theme.fs(11)
                                font.weight: Font.Bold
                                color: Theme.inkDim
                                renderType: Theme.textRendering
                                Accessible.role: Accessible.Heading
                                Accessible.name: text
                            }

                            Repeater {
                                model: area.modelData.rows

                                delegate: GuideRow {
                                    required property var modelData

                                    width: area.width
                                    entry: modelData
                                }
                            }
                        }
                    }
                }
            }
        }

        EdgeScroll {}
    }

    GuideFoot {
        x: 24
        y: card.height - 24 - height
        width: card.width - 48
    }
}
