// One Workshop result: its preview at 16:9 with the title over its foot, a check when it is already subscribed, the selected and hover rings, and the loading bar while the preview is on its way.
import QtQuick
import Quickshell.Widgets
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui
import qs.ui.motion
import "../apps/files/core/format.js" as Format

// Wallhaven's tile (radius 14, 12 bold white over a soft dark fade, a 3
// px `accent` ring when selected, a 2 px `fillHover` ring faded by opacity
// on hover, the face scaled to 0.97 while pressed) with the item's title
// for the resolution, and the `check` glyph on the badges' 42% black disc
// at the top right for an item already in Steam's libraries. The preview
// is isla-system's checked file (at most 2 MiB and 2048x2048), decoded by
// Qt's image loader off the GUI thread at the tile's own pixel size; a
// GIF shows its first frame. Titles are the authors': plain text.
Item {
    id: tile

    property string thumb
    property bool broken: false
    property string title
    property bool subscribed: false
    property bool selected: false
    property bool focused: false

    signal picked
    signal applied

    Accessible.role: Accessible.RadioButton
    Accessible.name: title + (subscribed ? ", subscribed" : "")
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
                sourceSize: Qt.size(Math.ceil(tile.width * Theme.ui * Screen.devicePixelRatio), Math.ceil(tile.height * Theme.ui * Screen.devicePixelRatio))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
            }

            Glyph {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -8
                visible: tile.broken || thumb.status === Image.Error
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
                x: 8
                width: parent.width - 16
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                visible: thumb.status === Image.Ready || tile.broken || thumb.status === Image.Error
                elide: Text.ElideRight
                text: tile.title
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: thumb.status === Image.Ready ? "white" : Theme.inkDim
                style: thumb.status === Image.Ready ? Text.Raised : Text.Normal
                styleColor: Qt.rgba(0, 0, 0, 0.35)
                renderType: Theme.textRendering
            }

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                width: 20
                height: 20
                radius: 10
                visible: tile.subscribed
                color: thumb.status === Image.Ready ? Qt.rgba(0, 0, 0, 0.42) : Theme.fill

                Glyph {
                    anchors.centerIn: parent
                    size: 13
                    color: thumb.status === Image.Ready ? "white" : Theme.inkDim
                    text: Theme.glyph.check
                }
            }

            LoadingBar {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                label: "Loading"
                visible: thumb.status !== Image.Ready && thumb.status !== Image.Error && !tile.broken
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
