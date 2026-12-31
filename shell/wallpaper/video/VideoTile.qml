// One video in the picker's grid: checking, its thumbnail with the Video badge and the name, the hover preview from the sandboxed player, or why it cannot play.
import QtQuick
import Quickshell.Widgets
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui.motion
import qs.wallpaper.picker.tile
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

    // {path, name} from the folder, or a Workshop item's path and title.
    required property var video
    property bool workshop: false
    property bool selected: false
    property bool focused: false
    property bool available: true

    signal picked

    // The NativeTile, untyped: it comes by URL. VideoKit.makeTile makes
    // it on a later turn, one tile a turn (createObject, never a Loader: a
    // Loader in a delegate the grid adds after its first layout is
    // incubated asynchronously, and nothing drives that incubation here,
    // so it stayed empty and the tile on "Checking" for good).
    property var media: null
    readonly property string phase: !media || media.status === "" || media.status === "checking" ? "checking" : media.status
    readonly property var why: phase === "failed" ? Words.failure(media.error, media.limit) : ["", ""]
    readonly property bool pickable: available && phase !== "failed"

    opacity: available ? 1 : 0.34

    Accessible.role: Accessible.RadioButton
    Accessible.name: video.name + (phase === "failed" ? ", " + why[0] : phase === "checking" ? ", " + qsTrId("wallpaper.videoTile.checking") : "")
    Accessible.checkable: true
    Accessible.checked: selected
    Accessible.onPressAction: if (pickable)
        picked()

    Component.onCompleted: VideoKit.makeTile(tile, native, {
        width: Qt.binding(() => native.width),
        height: Qt.binding(() => native.height),
        source: Qt.binding(() => tile.video.path),
        previewing: Qt.binding(() => mouse.hot && tile.pickable && tile.phase === "ready" && !Theme.reducedMotion)
    }, item => tile.media = item)
    Component.onDestruction: VideoKit.cancel(tile)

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

            // Where the NativeTile goes: over the thumbnail, under the fade,
            // the badge and the name.
            Item {
                id: native

                anchors.fill: parent
            }

            TileFade {
                visible: tile.phase === "ready"
            }

            LoadingBar {
                x: 12
                width: parent.width - 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                visible: tile.phase === "checking"
                label: qsTrId("wallpaper.videoTile.checking2")
            }

            FailedNote {
                visible: tile.phase === "failed"
                why: tile.why
            }

            VideoBadge {
                x: 8
                y: 8
                visible: tile.phase !== "failed"
                onImage: tile.phase === "ready"
                workshop: tile.workshop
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

        TileRings {
            selected: tile.selected
            hot: mouse.hot && tile.pickable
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
}
