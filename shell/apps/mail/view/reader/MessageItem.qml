pragma ComponentBehavior: Bound

// One message of the open conversation: its head, then when open the Show images bar, the body (HTML on a white sheet, or plain text) and the attachments.
import QtQuick
import qs.apps.mail.view.reader.body
import qs.services.state

Column {
    id: item

    required property var message
    required property date now
    property bool expanded: false
    // Remote images were asked for in this conversation.
    property bool imagesShown: false
    // The reader's flickable (the wheel over an HTML body scrolls it) and its web profile maker.
    property Flickable flick: null
    property var profile: null
    readonly property bool html: (message.html || "") !== ""

    signal toggled
    signal imagesWanted
    signal linkOpened(string url)
    signal noticed(string text)

    // Copies the body's selection (Ctrl+C), if any.
    function copy() {
        const html = body.item as HtmlBody;
        const text = body.item as TextBody;
        if (html)
            html.copy();
        else if (text)
            text.copy();
    }

    spacing: 10
    bottomPadding: expanded ? 14 : 0

    MessageHead {
        width: item.width
        message: item.message
        now: item.now
        expanded: item.expanded
        onToggled: item.toggled()
    }

    ImagesBar {
        width: item.width
        visible: item.expanded && item.html && !!item.message.remoteImages && !item.imagesShown
        onShowWanted: item.imagesWanted()
    }

    Loader {
        id: body

        width: item.width
        active: item.expanded
        visible: active
        sourceComponent: item.html ? htmlBody : textBody
    }

    Attachments {
        width: item.width
        active: item.expanded
        message: item.message
        onNoticed: text => item.noticed(text)
    }

    Component {
        id: htmlBody

        HtmlBody {
            html: item.message.html
            images: item.imagesShown
            profile: item.profile()
            flick: item.flick
            onLinkActivated: url => item.linkOpened(url)
        }
    }
    Component {
        id: textBody

        TextBody {
            leftPadding: 46
            plain: item.message.text || ""
            onOpened: url => item.linkOpened(url)
        }
    }

    Rectangle {
        width: item.width
        height: 1
        color: Theme.line
    }
}
