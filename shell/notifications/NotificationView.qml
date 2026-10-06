pragma ComponentBehavior: Bound

// Notification banner activity: the pill swells to show one notification and its actions.
import QtQuick
import qs.pill
import qs.services.state
import qs.ui

// A notification as a Live Activity: the pill swells into a banner with the
// sender's picture, the summary, two lines of body and its actions, then
// tucks back in when its time is up. Hovering holds it; a click opens it.
// One its app can answer (NotificationCenter.replyTarget) has Reply, which
// turns the actions into a ReplyField: the island takes the keyboard, the
// banner holds until the reply is sent (then closes), cancelled with Esc,
// or a click outside.
Activity {
    id: banner

    // Output this island is on; the banner shows where it was routed.
    required property string screenName

    // Last presented notification, kept while the banner fades out so the
    // content does not blank under the closing pill.
    property var n: null
    readonly property var buttons: NotificationCenter.buttonsFor(n)
    readonly property bool canReply: NotificationCenter.replyTarget(n) !== ""
    readonly property bool hasActions: buttons.length > 0 || canReply
    property bool replying: false
    readonly property int waiting: NotificationCenter.queue.length - 1
    readonly property int pad: 14

    name: "notification"
    priority: 90
    wanted: NotificationCenter.current !== null && NotificationCenter.screen === screenName
    keyboard: replying
    radius: 30
    implicitWidth: 440
    implicitHeight: pad + Math.max(picture.height, textBlock.implicitHeight) + (replying ? 10 + replyField.implicitHeight : hasActions ? 10 + 30 : 0) + pad

    function startReply() {
        replyField.clear();
        replying = true;
        replyField.focusInput();
    }

    onDismissRequested: replying = false
    // A banner being answered holds still, the pointer on it or not.
    onReplyingChanged: if (shown) NotificationCenter.paused = replying || hover.hovered

    Connections {
        target: NotificationCenter

        function onCurrentChanged() {
            const next = NotificationCenter.current;
            if (next === null)
                return;
            // A queued one replacing the one on screen cross-fades in place.
            if (banner.n !== null && banner.shown)
                swap.restart();
            banner.n = next;
            banner.replying = false;
        }
    }

    HoverHandler {
        id: hover

        // Hidden, the banner still sits over the resting pill: it must
        // not take the pointer from what is drawn there.
        enabled: banner.shown

        onHoveredChanged: {
            if (banner.shown)
                NotificationCenter.paused = hovered || banner.replying;
        }
    }

    onShownChanged: {
        if (!shown && NotificationCenter.screen === screenName)
            NotificationCenter.paused = false;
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

                        // More banners wait behind this one.
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: banner.waiting > 0
                            width: count.implicitWidth + 12
                            height: 18
                            radius: 9
                            color: Qt.alpha(Theme.accent, 0.22)

                            Text {
                                id: count

                                anchors.centerIn: parent
                                text: "+" + banner.waiting
                                font.family: Theme.font
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                font.features: { "tnum": 1 }
                                color: Theme.accent
                                renderType: Text.NativeRendering
                            }
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(now.implicitWidth, 22)
                            height: 22

                            Text {
                                id: now

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !hover.hovered
                                text: "now"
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
                                label: "Close banner"
                                glyph: Theme.glyph.close
                                onClicked: if (banner.n) NotificationCenter.hide(banner.n)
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
                        onClicked: NotificationCenter.invoke(banner.n, modelData)
                    }
                }

                BannerButton {
                    visible: banner.canReply
                    width: actions.slotWidth
                    text: "Reply"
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
                onCancelled: banner.replying = false
                onSent: if (banner.n) NotificationCenter.dismiss(banner.n)
            }
        }
    }
}
