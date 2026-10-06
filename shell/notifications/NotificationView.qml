pragma ComponentBehavior: Bound

// Notification banner view: the island opens into one notification with its actions and the reply field.
import QtQuick
import qs.pill
import qs.services.state
import qs.ui

// The deck's "notification" screen (gestures SPEC 2.2), opened by a click
// on a notification glance, its ear, a Pendentes row or Responder: the
// pill grows into a banner with the sender's picture, the summary, two
// lines of body and its actions, until Esc, a click outside or an action
// closes it. One its app can answer (NotificationCenter.replyTarget) has
// Responder, which turns the actions into a ReplyField (focused at once
// when opened from the quick actions); the banner closes once the reply
// is sent.
Activity {
    id: banner

    // This island's Deck: the open entry carries the notification.
    required property var deck
    required property string screenName

    // Last opened notification, kept while the banner fades out so the
    // content does not blank under the closing pill.
    property var n: null
    readonly property var buttons: NotificationCenter.buttonsFor(n)
    readonly property bool canReply: NotificationCenter.replyTarget(n) !== ""
    readonly property bool hasActions: buttons.length > 0 || canReply
    property bool replying: false
    readonly property int pad: 14

    name: "notification"
    priority: 90
    wanted: deck.openView === "notification"
    keyboard: true
    radius: 30
    implicitWidth: 440
    implicitHeight: pad + Math.max(picture.height, textBlock.implicitHeight) + (replying ? 10 + replyField.implicitHeight : hasActions ? 10 + 30 : 0) + pad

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
    Keys.onEscapePressed: finish()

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
                size: 40
                icon: !NotificationCenter.hasPicture(banner.n)
                fallback: Theme.glyph.bell
                source: NotificationCenter.iconFor(banner.n)
            }

            AppMark {
                source: NotificationCenter.markFor(banner.n)
                x: picture.x + picture.width - width + 4
                y: picture.y + picture.height - height + 4
            }

            Column {
                id: textBlock

                x: picture.x + picture.width + 12
                y: banner.pad
                width: banner.width - x - banner.pad
                spacing: 2

                // Lines of 17 px with the glyphs centered in them, as on
                // the page, whatever the font's own leading: a title and
                // two lines of body make the banner 81 tall.
                Item {
                    width: parent.width
                    height: 17

                    Text {
                        id: summary

                        width: parent.width - meta.width - 8
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -1
                        elide: Text.ElideRight
                        text: banner.n ? (banner.n.summary || banner.n.appName) : ""
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Theme.ink
                        renderType: Text.NativeRendering
                    }

                    Row {
                        id: meta

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(now.implicitWidth, 22)
                            height: 22

                            Text {
                                id: now

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !hover.hovered
                                text: "agora"
                                font.family: Theme.font
                                font.pixelSize: 12
                                color: Theme.inkFaint
                                renderType: Text.NativeRendering
                            }

                            CircleButton {
                                anchors.right: parent.right
                                diameter: 22
                                quiet: true
                                visible: hover.hovered
                                label: "Fechar"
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
                    height: body.lineCount * 17
                    visible: body.text !== ""

                    Text {
                        id: body

                        y: -1
                        width: parent.width
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: banner.n ? banner.n.body : ""
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: 13
                        lineHeightMode: Text.FixedHeight
                        lineHeight: 17
                        color: Theme.inkDim
                        renderType: Text.NativeRendering
                    }
                }
            }

            Row {
                id: actions

                // Every button gets an equal share of the row.
                readonly property int slots: banner.buttons.length + (banner.canReply ? 1 : 0)
                readonly property real slotWidth: slots > 0 ? (width - spacing * (slots - 1)) / slots : width

                x: textBlock.x
                y: Math.max(picture.y + picture.height, textBlock.y + textBlock.implicitHeight) + 10
                width: textBlock.width
                spacing: 6
                visible: banner.hasActions && !banner.replying

                Repeater {
                    model: banner.buttons

                    delegate: BannerButton {
                        required property var modelData

                        width: actions.slotWidth
                        text: modelData.text
                        onClicked: {
                            NotificationCenter.invoke(banner.n, modelData);
                            banner.finish();
                        }
                    }
                }

                BannerButton {
                    visible: banner.canReply
                    width: actions.slotWidth
                    text: "Responder"
                    glyph: Theme.glyph.reply
                    onClicked: banner.startReply()
                }
            }

            ReplyField {
                id: replyField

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
