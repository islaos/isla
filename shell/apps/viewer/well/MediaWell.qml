// Isla Viewer's media well: the raised group the picture or the video sits in, its thumbnail while the player decodes, why nothing shows, previous and next on its sides, the minimap and the toasts at its foot.
import QtQuick
import qs.apps.files
import qs.apps.viewer
import qs.apps.viewer.native
import qs.apps.viewer.parts
import qs.apps.viewer.toast
import qs.services.state
import "../media.js" as Media

// The mock's `.well`: `raised`, radius 22 (a sheet ring rounds whatever
// fills it when zoomed), clipped to its rect. Previous and next are 40
// round, 12 in from the sides and centred, shown while the pointer is
// over the well. The minimap sits 12 from the bottom right; the toast
// (Moved to Trash, Copied) and the zoom hint 12 above the foot, centred.
// `footHovered`: the pointer rests on the bottom 80 px, which floats the
// folder strip over that foot; the toast and the minimap then rise above
// it (a translation: nothing in the well changes size).
Rectangle {
    id: well

    required property var frame
    readonly property alias port: pictures.port
    readonly property alias picture: pictures.picture
    readonly property alias video: videos.video
    readonly property bool footHovered: foot.hovered
    // The current item's state and error, a picture's or a video's.
    readonly property var media: Viewer.video ? video : picture
    readonly property string status: media ? media.status : ""
    // How far the foot's overlays rise for the floating strip.
    readonly property real lift: frame.stripFloating ? 92 : 0

    color: Theme.raised
    radius: 22

    HoverHandler {
        id: hover
    }
    Item {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 80

        HoverHandler {
            id: foot
        }
    }
    // Isla Files' large thumbnail while the player decodes: made by the
    // isla-files core, a picture's with the Rust `image` crate in its own
    // process (out of the island, size capped, but not sandboxed; only
    // ffmpeg and pdftoppm run in bubblewrap). The island only draws the
    // core's own PNG.
    Image {
        id: thumb

        anchors.fill: parent
        anchors.margins: 12
        visible: well.status === "" || well.status === "loading"
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        opacity: 0.6
        source: {
            Files.thumbRevision;
            const file = visible && Viewer.entry ? Files.thumbFor(Viewer.entry, "large") : "";
            return file !== "" ? "file://" + file : "";
        }
    }

    PictureStage {
        id: pictures

        anchors.fill: parent
        clip: true
    }

    VideoStage {
        id: videos

        anchors.fill: parent
        anchors.margins: 12
        playback: well.frame.playback
    }

    WellMessage {
        anchors.centerIn: parent
        title: !ViewerKit.ok ? "Isla Viewer's module didn't load." : well.status === "error" ? Media.errorWords(well.media.error, well.media.limit, Viewer.video)[0] : ""
        line: !ViewerKit.ok ? "Isla.Viewer is missing from the shell's QML import path" : well.status === "error" ? Media.errorWords(well.media.error, well.media.limit, Viewer.video)[1] : ""
    }

    CornerRing {
        corner: 22
        band: 12
        ground: Theme.sheet
    }

    NavButton {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        shown: hover.hovered && Viewer.entries.length > 1
        available: Viewer.index > 0
        glyph: Theme.glyph.chevronLeft
        tipTitle: "Previous"
        tipKey: "Left"
        tips: well.frame.tips
        onClicked: Viewer.prev()
    }
    NavButton {
        x: parent.width - width - 12
        anchors.verticalCenter: parent.verticalCenter
        shown: hover.hovered && Viewer.entries.length > 1
        available: Viewer.index < Viewer.entries.length - 1
        glyph: Theme.glyph.chevronRight
        tipTitle: "Next"
        tipKey: "Right"
        tips: well.frame.tips
        onClicked: Viewer.next()
    }

    Minimap {
        x: parent.width - width - 12
        y: parent.height - height - 12
        port: well.port
        source: well.picture
        transform: Lift {
            rise: well.lift
        }
    }

    ViewerToast {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 12
        port: well.port
        transform: Lift {
            rise: well.lift
        }
    }

    component Lift: Translate {
        property real rise: 0

        y: -rise

        Behavior on y {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 180
                easing.type: Easing.OutCubic
            }
        }
    }
}
