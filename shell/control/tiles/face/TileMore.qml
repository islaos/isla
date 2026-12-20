// The Control tile's chevron area: its own hover fill, glyph, focus ring and click, on the tile's right end.
import QtQuick
import qs.control.parts
import qs.control.tiles
import qs.services.state
import qs.ui
import qs.ui.motion

// The chevron area: its fill clipped to the tile's right corners, its
// ring outside the clip. The fill fades by opacity (HoverFill).
Item {
    id: area

    property TileDef def
    property color ink
    property color quiet
    // The chevron's keyboard stop.
    property bool focused: false

    // Right-click: the owner pops the tile's menu; a click opens the page.
    signal menuRequested(Item item, real x, real y)
    signal opened

    width: 28

    Item {
        anchors.fill: parent
        clip: true

        Item {
            x: -22
            width: parent.width + 22
            height: parent.height

            HoverFill {
                radius: 22
                color: area.def.on ? Qt.alpha(Theme.inkOnAccent, 0.1) : Theme.fill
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
        color: moreMouse.hot ? area.ink : area.def.on ? area.quiet : Theme.inkFaint
        text: Theme.glyph.chevronRight
    }

    // The chevron's own stop: a ring around the tile's right end,
    // on its corners, inset from the glyph column's left.
    Item {
        anchors.fill: parent
        anchors.leftMargin: 2

        Ring {
            shown: area.focused
            cornerRadius: 14
        }
    }

    MotionArea {
        id: moreMouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? area.menuRequested(moreMouse, mouse.x, mouse.y) : area.opened()

        Accessible.role: Accessible.Button
        Accessible.name: area.def.detailLabel
    }
}

