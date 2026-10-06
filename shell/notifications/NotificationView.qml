pragma ComponentBehavior: Bound

// Notification banner activity: the pill swells to show one notification and its actions.
import QtQuick
import qs.pill
import qs.services.state
import qs.ui

// A notification as a Live Activity: the pill swells into a banner with the
// sender's picture, the summary, two lines of body and its actions, then
// tucks back in when its time is up. Hovering holds it; a click opens it.
Activity {
    id: banner

    // Output this island is on; the banner shows where it was routed.
    required property string screenName

    // Last presented notification, kept while the banner fades out so the
    // content does not blank under the closing pill.
    property var n: null
    readonly property var buttons: NotificationCenter.buttonsFor(n)
    readonly property int waiting: NotificationCenter.queue.length - 1
    readonly property int pad: 14

    name: "notification"
    priority: 90
    wanted: NotificationCenter.current !== null && NotificationCenter.screen === screenName
    radius: 30
    implicitWidth: 440
    implicitHeight: pad + Math.max(picture.height, textBlock.implicitHeight) + (buttons.length > 0 ? 10 + 30 : 0) + pad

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
        }
    }

    HoverHandler {
        id: hover

        // Hidden, the banner still sits over the resting pill: it must
        // not take the pointer from what is drawn there.
        enabled: banner.shown

        onHoveredChanged: {
            if (banner.shown)
                NotificationCenter.paused = hovered;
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

                x: textBlock.x
                y: Math.max(picture.y + picture.height, textBlock.y + textBlock.implicitHeight) + 10
                width: textBlock.width
                spacing: 6
                visible: banner.buttons.length > 0

                Repeater {
                    model: banner.buttons

                    delegate: Rectangle {
                        id: action

                        required property var modelData

                        width: (actions.width - actions.spacing * (banner.buttons.length - 1)) / banner.buttons.length
                        height: 30
                        radius: 15
                        color: actionMouse.containsMouse ? Theme.fillHover : Theme.fill
                        scale: actionMouse.pressed ? 0.96 : 1

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                        Behavior on scale {
                            NumberAnimation {
                                duration: 140
                                easing.type: Easing.OutBack
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: action.modelData.text
                            textFormat: Text.PlainText
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.ink
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: actionMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationCenter.invoke(banner.n, action.modelData)
                        }

                        Accessible.role: Accessible.Button
                        Accessible.name: action.modelData.text
                    }
                }
            }
        }
    }
}
