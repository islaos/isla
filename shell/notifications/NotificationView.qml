pragma ComponentBehavior: Bound

// Notification banner view: the island opens into one notification with its actions and the reply field.
import QtQuick
import qs.notifications.notice
import qs.pill
import qs.services.state
import qs.ui

// The deck's "notification" screen (gestures SPEC 2.2), opened by a click
// on a notification glance, its ear, a Pending row or Reply: the
// pill grows into a banner with the sender's picture, the summary, two
// lines of body and its actions, until Esc, a click outside or an action
// closes it. One its app can answer (NotificationCenter.replyTarget) has
// Reply, which turns the actions into a ReplyField (focused at once
// when opened from the quick actions); the banner closes once the reply
// is sent. At 100% notification size it is 440 wide, padding 14, radius
// 30, the picture 40 and 12 from the text, lines of 17 and a 30 tall
// action row 10 under them; every metric is multiplied by k (Theme.notice).
Activity {
    id: banner

    // This island's Deck: the open entry carries the notification.
    required property var deck
    required property string screenName

    // Last opened notification, kept while the banner fades out so the
    // content does not blank under the closing pill.
    property var n: null
    readonly property var buttons: NotificationCenter.buttonsFor(n)
    readonly property bool canReply: NoticeReplies.replyTarget(n) !== ""
    readonly property bool hasActions: buttons.length > 0 || canReply
    property bool replying: false
    readonly property real k: Theme.notice
    readonly property int pad: Math.round(14 * k)
    readonly property int gap: Math.round(10 * k)
    // One text line: the title's box and each body line.
    readonly property int line: Math.round(17 * Theme.text * k)

    name: "notification"
    priority: 90
    wanted: deck.openView === "notification"
    keyboard: true
    radius: Math.round(30 * k)
    implicitWidth: Math.round(440 * k)
    implicitHeight: pad + Math.max(picture.height, textBlock.implicitHeight) + (replying ? gap + replyField.implicitHeight : hasActions ? gap + replyButton.height : 0) + pad

    function startReply() {
        replyField.clear();
        replying = true;
        replyField.focusInput();
    }

    // Done with it: the island closes back to the glance under it.
    function finish() {
        replying = false;
        deck.close("action");
    }

    onDismissRequested: finish()
    onShownChanged: if (shown && !replying) forceActiveFocus()
    // Esc: back to where it opened from (the panel, when its chip did).
    Keys.onEscapePressed: {
        replying = false;
        deck.close("esc");
    }

    Connections {
        target: banner.deck

        function onOpened(view) {
            const e = banner.deck.openEntry;
            if (view !== "notification" || !e || !e.data)
                return;
            // Another one replacing the one on screen cross-fades in place.
            if (banner.n !== null && banner.shown && banner.n !== e.data.n)
                swap.restart();
            banner.n = e.data.n;
            banner.replying = false;
            if (e.data.reply && banner.canReply)
                Qt.callLater(banner.startReply);
        }
    }

    HoverHandler {
        id: hover

        // Hidden, the banner still sits over the resting pill: it must
        // not take the pointer from what is drawn there.
        enabled: banner.shown
    }

    Reveal {
        id: reveal

        anchors.fill: parent
        shown: banner.shown
        delay: 90
        fromScale: 0.96

        Item {
            id: content

            anchors.fill: parent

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
                    if (!banner.n)
                        return;
                    if (event.button === Qt.RightButton)
                        NotificationCenter.hide(banner.n);
                    else
                        NotificationCenter.open(banner.n);
                    banner.finish();
                }
            }

            Artwork {
                id: picture

                x: banner.pad
                y: banner.pad
                size: Math.round(40 * banner.k)
                icon: !NoticePicture.hasPicture(banner.n)
                fallback: Theme.glyph.bell
                source: NoticePicture.iconFor(banner.n)
                // A tile raised off the banner's sheet.
                color: picture.bare ? "transparent" : Theme.raised
            }

            AppMark {
                k: banner.k
                source: NoticePicture.markFor(banner.n)
                x: picture.x + picture.width - width + Math.round(4 * banner.k)
                y: picture.y + picture.height - height + Math.round(4 * banner.k)
                color: Theme.sheet
            }

            Column {
                id: textBlock

                x: picture.x + picture.width + Math.round(12 * banner.k)
                y: banner.pad
                width: banner.width - x - banner.pad
                spacing: Math.round(2 * banner.k)

                // Lines of banner.line with the glyphs centered in them, as
                // on the page, whatever the font's own leading: at 100% a
                // title and two lines of body make the banner 81 tall.
                Item {
                    width: parent.width
                    height: banner.line

                    Text {
                        id: summary

                        width: parent.width - meta.width - Math.round(8 * banner.k)
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -1
                        elide: Text.ElideRight
                        text: NotificationCenter.summaryOf(banner.n)
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(14 * banner.k)
                        font.weight: Font.Bold
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }

                    Row {
                        id: meta

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(6 * banner.k)

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(now.implicitWidth, closeButton.width)
                            height: closeButton.height

                            Text {
                                id: now

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !hover.hovered
                                text: "now"
                                font.family: Theme.font
                                font.pixelSize: Theme.fs(12 * banner.k)
                                color: Theme.inkFaint
                                renderType: Theme.textRendering
                            }

                            CircleButton {
                                id: closeButton

                                anchors.right: parent.right
                                diameter: Math.round(22 * banner.k)
                                quiet: true
                                visible: hover.hovered
                                label: "Close"
                                glyph: Theme.glyph.close
                                onClicked: {
                                    if (banner.n)
                                        NotificationCenter.hide(banner.n);
                                    banner.finish();
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: body.lineCount * banner.line
                    visible: body.text !== ""

                    Text {
                        id: body

                        y: -1
                        width: parent.width
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: NotificationCenter.bodyOf(banner.n)
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13 * banner.k)
                        lineHeightMode: Text.FixedHeight
                        lineHeight: banner.line
                        color: Theme.inkDim
                        renderType: Theme.textRendering
                    }
                }
            }

            Row {
                id: actions

                // Every button gets an equal share of the row.
                readonly property int slots: banner.buttons.length + (banner.canReply ? 1 : 0)
                readonly property real slotWidth: slots > 0 ? (width - spacing * (slots - 1)) / slots : width

                x: textBlock.x
                y: Math.max(picture.y + picture.height, textBlock.y + textBlock.implicitHeight) + banner.gap
                width: textBlock.width
                spacing: Math.round(6 * banner.k)
                visible: banner.hasActions && !banner.replying

                Repeater {
                    model: banner.buttons

                    delegate: BannerButton {
                        required property var modelData

                        k: banner.k
                        width: actions.slotWidth
                        text: modelData.text
                        onClicked: {
                            NotificationCenter.invoke(banner.n, modelData);
                            banner.finish();
                        }
                    }
                }

                BannerButton {
                    id: replyButton

                    k: banner.k
                    visible: banner.canReply
                    width: actions.slotWidth
                    text: "Reply"
                    glyph: Theme.glyph.reply
                    onClicked: banner.startReply()
                }
            }

            ReplyField {
                id: replyField

                k: banner.k
                x: textBlock.x
                y: actions.y
                width: textBlock.width
                visible: banner.replying
                notification: banner.n
                onCancelled: {
                    banner.replying = false;
                    banner.forceActiveFocus();
                }
                onSent: {
                    if (banner.n)
                        NotificationCenter.dismiss(banner.n);
                    banner.finish();
                }
            }
        }
    }
}
