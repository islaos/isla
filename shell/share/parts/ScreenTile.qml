// One monitor in the share picker: its screencopy thumbnail, the selection ring and check, name and resolution.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services.state
import qs.ui

Item {
    id: tile

    required property ShellScreen modelData
    required property int index
    // Thumbnail pixels per monitor pixel (0.11875 draws 2560 x 1440 at 304 x 171).
    property real factor: 0.11875
    property bool selected: false
    // Capturing at all: only while a request is open.
    property bool active: false
    // A live feed; else one frame grabbed when capturing starts, which the
    // picker's own monitor uses so the thumbnail shows the desktop and not
    // the picker inside itself.
    property bool live: true

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int pixelWidth: monitor ? monitor.width : modelData.width
    readonly property int pixelHeight: monitor ? monitor.height : modelData.height
    readonly property bool hovered: hover.hovered

    signal picked
    signal shared

    implicitWidth: thumb.width
    implicitHeight: thumb.height + 9 + caption.height

    // The ring: 3 px of the sheet, then 2 px of accent when selected, of
    // fill on hover, else a hairline.
    Rectangle {
        readonly property int out: tile.selected || tile.hovered ? 5 : 1

        x: thumb.x - out
        y: thumb.y - out
        width: thumb.width + 2 * out
        height: thumb.height + 2 * out
        radius: thumb.radius + out
        color: "transparent"
        border.width: tile.selected || tile.hovered ? 2 : 1
        border.color: tile.selected ? Theme.accent : tile.hovered ? Theme.fillHover : Theme.line
    }

    ClippingRectangle {
        id: thumb

        y: parent.height - height - 9 - caption.height
        width: Math.round(tile.pixelWidth * tile.factor)
        height: Math.round(tile.pixelHeight * tile.factor)
        radius: 12
        // Until the capture lands: a raised placeholder.
        color: Theme.raised

        ScreencopyView {
            id: copy

            anchors.fill: parent
            captureSource: tile.active ? tile.modelData : null
            live: tile.live
            opacity: hasContent ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            x: parent.width - width - 8
            y: 8
            width: 22
            height: 22
            radius: 11
            color: Theme.accent
            visible: tile.selected

            Glyph {
                anchors.centerIn: parent
                size: 13
                color: Theme.inkOnAccent
                text: Theme.glyph.checkBold
            }
        }
    }

    Row {
        id: caption

        x: 2
        y: tile.height - height
        height: 18.85
        spacing: 8

        Text {
            id: name

            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: tile.modelData.name
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: tile.selected ? Theme.accent : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.baseline: name.baseline
            text: tile.pixelWidth + " x " + tile.pixelHeight // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: tile.picked()
        onDoubleTapped: tile.shared()
    }
}
