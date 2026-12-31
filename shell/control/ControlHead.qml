// A Control center page's head: the back button (or the head icon), the title over a dim line, and the page's trailing control.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// HANDOFF "Head": min height 40, padding 0 4, gap 12; title 15 bold, line
// 12 dim, 4 apart. `back`: a 40 px quiet `back` arrow (the fill only on hover) (`backLabel`
// for screen readers); else `glyph` in a 40 px accent tint circle. The
// trailing control (a page's `trailing` Component) has `focused` and
// activate(). Keyboard stops: the back button, then the trailing control.
Item {
    id: head

    property string glyph: Theme.glyph.tune
    property string title
    property string sub
    property bool back: false
    property string backLabel: qsTrId("control.controlHead.back")
    property Component trailing: null
    // The hub keys' focused stop in the head, -1 for none.
    property int focusIndex: -1
    // The loaded trailing control, untyped: each page's has activate().
    readonly property var trailItem: trail.item

    readonly property int stops: (back ? 1 : 0) + (trailing ? 1 : 0)

    signal backRequested

    function activate(i) {
        if (back && i === 0)
            backRequested();
        else if (trailItem)
            trailItem.activate();
    }

    implicitHeight: Math.max(40, titles.implicitHeight)

    CircleButton {
        id: backButton

        x: 4
        anchors.verticalCenter: parent.verticalCenter
        visible: head.back
        diameter: 40
        glyphSize: 20
        label: head.backLabel
        quiet: true
        glyph: Theme.glyph.back
        onClicked: head.backRequested()

        Ring {
            shown: head.focusIndex === 0 && head.back
            cornerRadius: 20
        }
    }

    Rectangle {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        visible: !head.back
        width: 40
        height: 40
        radius: 20
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 20
            text: head.glyph
            color: Theme.accent
        }
    }

    Column {
        id: titles

        x: 56
        anchors.verticalCenter: parent.verticalCenter
        width: (trail.item ? trail.x - 12 : head.width - 4) - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: head.title
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: head.sub
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Loader {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: head.trailing
        onLoaded: item.focused = Qt.binding(() => head.focusIndex === (head.back ? 1 : 0))
    }
}
