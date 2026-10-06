// A card's heading (mock .cx-head): a 40 px glyph disc, the 17 px title and an optional faint line.
import QtQuick
import qs.services.state
import qs.ui

// `tone` "accent" or "danger" tints the disc; `spin` turns its glyph once a
// second (the loading wheel), held still under reduced motion.
Item {
    id: head

    property string glyph
    property string title
    property string sub
    property string tone: ""
    property bool spin: false

    implicitWidth: 376
    implicitHeight: Math.max(40, text.implicitHeight)

    Rectangle {
        id: tile

        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: 20
        color: head.tone === "accent" ? Theme.accentTint : head.tone === "danger" ? Theme.dangerTint : Theme.fill

        Glyph {
            id: icon

            anchors.centerIn: parent
            text: head.glyph
            size: 21
            color: head.tone === "accent" ? Theme.accent : head.tone === "danger" ? Theme.danger : Theme.inkDim

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
                running: head.spin && !Theme.reducedMotion && head.visible
            }
        }
    }

    Column {
        id: text

        anchors.left: tile.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: head.title
            wrapMode: Text.Wrap
            lineHeight: Math.round(22 * Theme.text)
            lineHeightMode: Text.FixedHeight
            font.family: Theme.font
            font.pixelSize: Theme.fs(17)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            visible: head.sub !== ""
            text: head.sub
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
