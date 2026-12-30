// One wallpaper in the picker's grid: its thumbnail at 16:9 with the name over its foot, the selected ring and the hover ring.
import QtQuick
import Quickshell.Widgets
import qs.apps.files
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui.motion
import qs.wallpaper.picker.tile

// HANDOFF "Slice 9": radius 14; the name 12 bold in white over the image,
// 12 in and 8 up, on a soft dark fade; selected, a 3 px `accent` ring;
// hover, a 2 px `fillHover` ring that fades in by opacity (no scale). The
// thumbnail is Isla Files' (the freedesktop cache, made by isla-files'
// low priority workers); while it is on its way, a `raised` box with the
// loading bar at its foot; when none can be made, the image itself,
// decoded small off the GUI thread. Pressed, the face (never the hit area)
// scales to 0.97; off `available` the tile fades to 0.34.
Item {
    id: tile

    required property var image
    property bool selected: false
    property bool focused: false
    property bool available: true

    signal picked

    readonly property var entry: ({
            kind: "image",
            path: image.path,
            mtime: image.mtime,
            mime: ""
        })
    // Read with `Files.thumbRevision`, so both follow an arrival.
    readonly property string thumb: {
        Files.thumbRevision;
        return Files.thumbFor(entry, "large"); // i18n: not text
    }
    readonly property bool none: {
        Files.thumbRevision;
        return thumb === "" && Files.thumbSettled(entry);
    }

    opacity: available ? 1 : 0.34

    Accessible.role: Accessible.RadioButton
    Accessible.name: image.name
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
                anchors.fill: parent
                source: tile.thumb !== "" ? Files.fileUrl(tile.thumb) : tile.none ? Files.fileUrl(tile.image.path) : ""
                sourceSize.width: tile.none ? 400 : 0
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }

            LoadingBar {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                visible: tile.thumb === "" && !tile.none
            }

            TileFade {
                visible: tile.thumb !== "" || tile.none
            }

            Text {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                elide: Text.ElideRight
                text: tile.image.name
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: "white"
                renderType: Theme.textRendering
            }
        }

        TileRings {
            selected: tile.selected
            hot: mouse.hot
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
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.picked()
    }
}
