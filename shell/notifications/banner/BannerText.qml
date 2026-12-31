// The banner's text: the title with its time or Close, and up to two lines of body.
import QtQuick
import qs.notifications
import qs.services.state
import qs.ui

Column {
    id: block

    // The banner's scale and one text line's height.
    property real k: 1
    property int line: 17
    // The notification shown, and whether the pointer is over the banner.
    property var note: null
    property bool hovered: false

    signal closeRequested

    spacing: Math.round(2 * k)

    // Lines of block.line with the glyphs centered in them, as
    // on the page, whatever the font's own leading: at 100% a
    // title and two lines of body make the banner 81 tall.
    Item {
        width: parent.width
        height: block.line

        Text {
            id: summary

            width: parent.width - meta.width - Math.round(8 * block.k)
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -1
            elide: Text.ElideRight
            text: NotificationCenter.summaryOf(block.note)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(14 * block.k)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Row {
            id: meta

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(6 * block.k)

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(now.implicitWidth, closeButton.width)
                height: closeButton.height

                Text {
                    id: now

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !block.hovered
                    text: qsTrId("notifications.bannerText.now")
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12 * block.k)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }

                CircleButton {
                    id: closeButton

                    anchors.right: parent.right
                    diameter: Math.round(22 * block.k)
                    quiet: true
                    visible: block.hovered
                    label: qsTrId("notifications.bannerText.close")
                    glyph: Theme.glyph.close
                    onClicked: block.closeRequested()
                }
            }
        }
    }

    Item {
        width: parent.width
        height: body.lineCount * block.line
        visible: body.text !== ""

        Text {
            id: body

            y: -1
            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: NotificationCenter.bodyOf(block.note)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13 * block.k)
            lineHeightMode: Text.FixedHeight
            lineHeight: block.line
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
