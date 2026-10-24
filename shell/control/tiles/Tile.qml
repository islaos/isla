// One Control center tile: 88 high, the glyph over its title and state; the main area toggles, the chevron area opens its page.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Tiles": radius 22, `raised`; main area padding 16 0 16 16,
// glyph 20 at the top, title 13 bold and state 12 dim 4 apart at the
// bottom; the 32 px chevron area with `chevronRight` 16 in ink faint on
// the glyph's row. On: the accent with its ink, state and chevron at 72%.
// Hover is colour only: on, the main area mixes the accent 14% toward the
// ink (two opaque ends); off, `fillHover` fades in over `raised` by
// opacity (`raised` and `hover` derive alike in dark). The chevron area
// gets the fill (on: the accent's ink at 10%); pressed, fill press over
// it. Two keyboard stops: `focusedArea` "main" or "more".
Item {
    id: tile

    required property TileDef def
    property string focusedArea: ""
    // The ControlView, for the chevron's detail().
    property var view: null

    readonly property color ink: def.on ? Theme.inkOnAccent : Theme.ink
    readonly property color quiet: def.on ? Qt.alpha(Theme.inkOnAccent, 0.72) : Theme.inkDim

    implicitHeight: 88

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: tile.def.on ? (main.hot ? Theme.mix(Theme.accent, Theme.ink, 0.14) : Theme.accent) : Theme.raised

        Behavior on color {
            enabled: !Theme.reducedMotion

            ColorAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    HoverFill {
        radius: 22
        color: Theme.fillHover
        on: !tile.def.on && main.hot && !main.pressed
    }

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.fillPress
        visible: main.pressed
    }

    // The chevron area: its fill clipped to the tile's right corners, its
    // ring outside the clip. The fill fades by opacity (HoverFill).
    Item {
        id: more

        anchors.right: parent.right
        width: 32
        height: parent.height

        Item {
            anchors.fill: parent
            clip: true

            Item {
                x: -22
                width: parent.width + 22
                height: parent.height

                HoverFill {
                    radius: 22
                    color: tile.def.on ? Qt.alpha(Theme.inkOnAccent, 0.1) : Theme.fill
                    on: moreMouse.hot && !moreMouse.pressed
                }
                HoverFill {
                    radius: 22
                    color: Theme.fillPress
                    on: moreMouse.pressed
                    instant: true
                }
            }
        }

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 18
            height: 16
            size: 16
            color: moreMouse.hot ? tile.ink : tile.def.on ? tile.quiet : Theme.inkFaint
            text: Theme.glyph.chevronRight
        }

        // The chevron's own stop: a ring around the tile's right end,
        // on its corners, inset from the glyph column's left.
        Item {
            anchors.fill: parent
            anchors.leftMargin: 2

            Ring {
                shown: tile.focusedArea === "more"
                cornerRadius: 14
            }
        }

        MotionArea {
            id: moreMouse

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.def.detail(tile.view)

            Accessible.role: Accessible.Button
            Accessible.name: tile.def.detailLabel
        }
    }

    Item {
        id: face

        width: more.x
        height: parent.height

        // CSS line boxes: the glyph's 20, the title's and state's 16.
        Glyph {
            x: 16
            y: 16
            height: 20
            size: 20
            color: tile.ink
            text: tile.def.glyph
        }

        // The text runs under the chevron's column (below its glyph), as
        // the concept's does, 12 from the tile's edge.
        Column {
            x: 16
            y: 36
            width: tile.width - 16 - 12
            spacing: 4

            Text {
                width: parent.width
                height: 16
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: tile.def.title
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: tile.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                height: 16
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: tile.def.state
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: tile.quiet
                renderType: Theme.textRendering
            }
        }

        Ring {
            shown: tile.focusedArea === "main"
            cornerRadius: 22
        }

        MotionArea {
            id: main

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.def.toggle()

            Accessible.role: Accessible.CheckBox
            Accessible.name: tile.def.title + ", " + tile.def.state
            Accessible.checkable: true
            Accessible.checked: tile.def.on
            Accessible.onPressAction: tile.def.toggle()
        }
    }
}
