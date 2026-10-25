// One video in the picker's grid: checking, its thumbnail with the Video badge and the name, the hover preview from the sandboxed player, or why it cannot play.
import QtQuick
import Quickshell.Widgets
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui
import qs.ui.motion
import "../../services/wallpaper/words.js" as Words
import "../../apps/files/core/format.js" as Format

// review/animated-wallpaper/ui-1b, direction A. The image and shader
// tiles' look (radius 14, the name 12 bold over a soft dark fade, a 3 px
// `accent` ring when selected, a 2 px `fillHover` ring faded by opacity
// on hover, the face scaled to 0.97 while pressed) plus the Video badge,
// the `filmstrip` glyph and "Video", as the shader's. Checking: the
// `raised` box, the badge on `fill` in dim ink, the name dim and the
// loading bar at its foot. Ready: the thumbnail (VideoCheck's, the first
// frame), the preview fading in over it while the pointer rests on it.
// Failed: the raised box, `fileAlert` 20 dim with a 12 bold title and an
// 11 dim line in its middle, the name dim at its foot; not pickable.
Item {
    id: tile

    // {path, name} from the folder.
    required property var video
    property bool selected: false
    property bool focused: false
    property bool available: true

    signal picked

    // The loaded NativeTile, untyped: it comes by URL.
    readonly property var media: native.item
    readonly property string phase: !media || media.status === "" || media.status === "checking" ? "checking" : media.status
    readonly property var why: phase === "failed" ? Words.failure(media.error, media.limit) : ["", ""]
    readonly property bool pickable: available && phase !== "failed"

    opacity: available ? 1 : 0.34

    Accessible.role: Accessible.RadioButton
    Accessible.name: video.name + (phase === "failed" ? ", " + why[0] : phase === "checking" ? ", checking" : "")
    Accessible.checkable: true
    Accessible.checked: selected
    Accessible.onPressAction: if (pickable)
        picked()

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
                anchors.fill: parent
                visible: tile.phase === "ready"
                source: tile.phase === "ready" && tile.media.thumb !== "" ? Format.fileUrl(tile.media.thumb) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }

            Loader {
                id: native

                anchors.fill: parent
                active: VideoKit.ok
                sourceComponent: VideoKit.ok ? VideoKit.tile : null
                onLoaded: {
                    item.source = Qt.binding(() => tile.video.path);
                    item.previewing = Qt.binding(() => mouse.hot && tile.pickable && tile.phase === "ready" && !Theme.reducedMotion);
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 40
                visible: tile.phase === "ready"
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

            LoadingBar {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                visible: tile.phase === "checking"
                label: "Checking"
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                // Centred in the room above the name at its foot.
                anchors.verticalCenterOffset: -12
                width: parent.width - 24
                visible: tile.phase === "failed"
                spacing: 2

                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 20
                    color: Theme.inkDim
                    text: Theme.glyph.fileAlert
                }
                TileText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.why[0]
                    color: Theme.ink
                }
                TileText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.why[1]
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    font.pixelSize: Theme.fs(11)
                    font.weight: Font.Normal
                    color: Theme.inkDim
                }
            }

            VideoBadge {
                x: 8
                y: 8
                visible: tile.phase !== "failed"
                onImage: tile.phase === "ready"
            }

            TileText {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: tile.phase === "checking" ? 24 : 8
                text: tile.video.name
                color: tile.phase === "ready" ? "white" : Theme.inkDim
            }
        }

        // Hover: a 2 px ring, faded by opacity.
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.fillHover
            opacity: mouse.hot && tile.pickable && !tile.selected ? 1 : 0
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
        enabled: tile.available
        cursorShape: tile.pickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (tile.pickable)
            tile.picked()
    }

    // The tile's text: 12 bold, one line, elided, plain.
    component TileText: Text {
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        renderType: Theme.textRendering
    }
}
