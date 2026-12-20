// Quick Look's card: header, the loaded body and the footer hint, over a click-swallowing surface.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state

Rectangle {
    id: card

    // The Quick Look overlay and its controller.
    required property var host
    required property QuickLookController controller
    // The loader holding the current body.
    property alias body: body


    readonly property real margin: Math.max(12, Math.min(22, card.host.height * 0.03))

    anchors.centerIn: parent
    width: Math.min(card.host.width - 2 * margin, Math.max(520, card.host.width * 0.64))
    height: card.host.height - 2 * margin
    radius: 22
    color: Theme.overlay
    opacity: card.host.progress
    scale: 0.96 + 0.04 * card.host.progress
    clip: true

    // Swallows clicks so they never reach the backdrop.
    MouseArea {
        anchors.fill: parent
        onClicked: card.host.forceActiveFocus()
    }

    QuickLookHeader {
        id: header

        width: parent.width
        controller: card.controller
        onOpenClicked: card.controller.openDefault()
        onCloseClicked: card.host.hide()
    }

    Rectangle {
        id: bodyArea

        y: header.height
        width: parent.width
        height: parent.height - header.height - footer.height
        color: Theme.raised
        clip: true

        Loader {
            id: body

            // The loaded body, untyped: its members (scroll, toggle,
            // selectedText) depend on the kind.
            readonly property var shown: item

            // Demo mode: the whole preview (picture, text, pages, the
            // name on a glyph card) outside ~/Demo.
            layer.enabled: card.controller.veiled
            layer.effect: DemoBlur {}

            anchors.fill: parent
        }
    }

    QuickLookFooter {
        id: footer

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        count: card.host.entries.length
        navKeys: card.host.navKeys
        opens: !card.controller.onDrive
        bodyItem: body.shown
    }
}
