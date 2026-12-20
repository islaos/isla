pragma ComponentBehavior: Bound

// The banner's content: the sender's picture, the text, the action buttons and the reply field.
import QtQuick
import qs.notifications
import qs.notifications.notice
import qs.pill
import qs.services.state
import qs.ui

Item {
    id: content

    // The notification and the banner's metrics (scale, padding, gap, text line).
    property var note: null
    property real k: 1
    property int pad: 14
    property int gap: 10
    property int line: 17
    property var buttons: []
    property bool canReply: false
    property bool hasActions: false
    property bool replying: false
    property bool hovered: false
    // Height the banner needs: the picture or text, then the actions or the reply field.
    readonly property real wantedHeight: pad + Math.max(picture.height, textBlock.implicitHeight) + (replying ? gap + replyField.implicitHeight : hasActions ? gap + actions.replyHeight : 0) + pad

    // Done with it (an action ran, the banner was clicked or closed).
    signal finished
    signal replyStarted
    signal replyCancelled

    // Cross-fades the content in place, for a notification replacing another.
    function fade() {
        swap.restart();
    }

    function clearReply() {
        replyField.clear();
    }

    function focusReply() {
        replyField.focusInput();
    }

    NumberAnimation {
        id: swap

        target: content
        property: "opacity"
        from: 0
        to: 1
        duration: 260
        easing.type: Easing.OutCubic
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (!content.note)
                return;
            if (event.button === Qt.RightButton)
                NotificationCenter.hide(content.note);
            else
                NotificationCenter.open(content.note);
            content.finished();
        }
    }

    Artwork {
        id: picture

        x: content.pad
        y: content.pad
        size: Math.round(40 * content.k)
        icon: !NoticePicture.hasPicture(content.note)
        fallback: Theme.glyph.bell
        source: NoticePicture.iconFor(content.note)
        // A tile raised off the banner's sheet.
        color: picture.bare ? "transparent" : Theme.raised
    }

    AppMark {
        k: content.k
        source: NoticePicture.markFor(content.note)
        x: picture.x + picture.width - width + Math.round(4 * content.k)
        y: picture.y + picture.height - height + Math.round(4 * content.k)
        color: Theme.sheet
    }

    BannerText {
        id: textBlock

        x: picture.x + picture.width + Math.round(12 * content.k)
        y: content.pad
        width: content.width - x - content.pad
        k: content.k
        line: content.line
        note: content.note
        hovered: content.hovered
        onCloseRequested: {
            if (content.note)
                NotificationCenter.hide(content.note);
            content.finished();
        }
    }

    BannerActions {
        id: actions

        x: textBlock.x
        y: Math.max(picture.y + picture.height, textBlock.y + textBlock.implicitHeight) + content.gap
        width: textBlock.width
        k: content.k
        buttons: content.buttons
        canReply: content.canReply
        visible: content.hasActions && !content.replying
        onInvoked: action => {
            NotificationCenter.invoke(content.note, action);
            content.finished();
        }
        onReplyClicked: content.replyStarted()
    }

    ReplyField {
        id: replyField

        k: content.k
        x: textBlock.x
        y: actions.y
        width: textBlock.width
        visible: content.replying
        notification: content.note
        onCancelled: content.replyCancelled()
        onSent: {
            if (content.note)
                NotificationCenter.dismiss(content.note);
            content.finished();
        }
    }
}
