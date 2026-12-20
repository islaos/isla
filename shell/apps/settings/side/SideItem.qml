// One section in the Settings app's sidebar: an 18 px glyph and its name, dim at rest, the fill under a moving pointer, the fill and bold ink while it is the section on screen, and an accent dot when it has something new.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Slice 15", sidebar items: 32 high, padding 0 12, gap 12,
// radius 8; the glyph 18 in a 20 slot; 13 px `inkDim`. Hover `fill`
// (HoverFill: by opacity, on real pointer motion only); current `fill`,
// `ink`, bold. `focused` shows the keyboard ring.
Item {
    id: item

    property string glyph
    property string title
    property bool current: false
    property bool focused: false
    // Features' dot: something landed since the last look (Guide.hasNew).
    property bool marked: false

    signal clicked
    // A right click, at the pointer in this item's own coordinates.
    signal contextRequested(real x, real y)

    width: parent ? parent.width : 0
    height: 32

    Accessible.role: Accessible.PageTab
    Accessible.name: title
    Accessible.selected: current
    Accessible.onPressAction: clicked()

    HoverFill {
        radius: 8
        color: Theme.fill
        on: item.current || mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: 8
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        size: 18
        color: item.current ? Theme.ink : Theme.inkDim
        text: item.glyph
    }

    Text {
        x: 44
        width: item.width - x - (dot.visible ? 30 : 12)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: item.title
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: item.current ? Font.Bold : Font.Normal
        color: item.current ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }

    Rectangle {
        id: dot

        x: item.width - 12 - width
        anchors.verticalCenter: parent.verticalCenter
        visible: item.marked
        width: 6
        height: 6
        radius: 3
        color: Theme.accent
    }

    Ring {
        shown: item.focused
        cornerRadius: 8
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? item.contextRequested(mouse.x, mouse.y) : item.clicked()
    }
}
