// One Wallhaven result: its thumbnail at 16:9 with the resolution over its foot, the selected and hover rings, and the loading bar while the thumbnail or its download is on its way.
import QtQuick
import Quickshell.Widgets
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui
import qs.ui.motion
import "../apps/files/core/format.js" as Format

// HANDOFF "Slice 9" thumbnails and the concept's `wallhaven` scene: radius
// 14; the resolution 12 bold in white, 12 in and 8 up, on a soft dark
// fade, with the rating after it when it is not safe for work; selected, a
// 3 px `accent` ring; hover, a 2 px `fillHover` ring faded in by opacity
// (no scale). The thumbnail is isla-system's cached file, decoded off the
// GUI thread at the tile's own pixel size; until it arrives, a `raised`
// box with the loading bar at its foot (the bar stays while the full
// image downloads). A thumbnail that cannot be had leaves the box with
// the image glyph. Pressed, the face scales to 0.97 (never the hit area).
Item {
    id: tile

    property string thumb
    property bool broken: false
    // "3840x2160".
    property string pixels
    // sfw, sketchy or nsfw.
    property string purity: "sfw"
    property bool selected: false
    property bool focused: false
    property bool downloading: false

    signal picked
    signal applied

    Accessible.role: Accessible.RadioButton
    Accessible.name: pixels.replace("x", " by ") + (purity !== "sfw" ? ", " + purity : "")
    Accessible.checkable: true
    Accessible.checked: selected
    Accessible.onPressAction: picked()

    Item {
        id: face

        anchors.fill: parent
        scale: mouse.pressed && !Theme.reducedMotion ? 0.97 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        ClippingRectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.raised

            Image {
                id: thumb

                anchors.fill: parent
                source: tile.thumb !== "" ? Format.fileUrl(tile.thumb) : ""
                // The tile's pixels at the island's scale (Theme.ui).
                sourceSize: Qt.size(Math.ceil(tile.width * Theme.ui * Screen.devicePixelRatio), Math.ceil(tile.height * Theme.ui * Screen.devicePixelRatio))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }

            Glyph {
                anchors.centerIn: parent
                visible: tile.broken
                size: 20
                color: Theme.inkFaint
                text: Theme.glyph.image
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 40
                visible: thumb.status === Image.Ready
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.rgba(0, 0, 0, 0)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.rgba(0, 0, 0, 0.45)
                    }
                }
            }

            Text {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                // The loading bar takes its place while the image downloads.
                visible: thumb.status === Image.Ready && !tile.downloading
                elide: Text.ElideRight
                text: tile.pixels + (tile.purity === "sfw" ? "" : tile.purity === "nsfw" ? ", NSFW" : ", Sketchy")
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: "white"
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.35)
                renderType: Theme.textRendering
            }

            LoadingBar {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                label: tile.downloading ? "Downloading" : "Loading"
                visible: tile.downloading || (thumb.status !== Image.Ready && !tile.broken)
            }
        }

        // Hover: a 2 px ring, faded by opacity.
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.fillHover
            opacity: mouse.hot && !tile.selected ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 3
            border.color: Theme.accent
            visible: tile.selected
        }

        Ring {
            shown: tile.focused
            cornerRadius: 14
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.picked()
        onDoubleClicked: tile.applied()
    }
}
