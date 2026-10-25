// A video tile's native part: its check (thumbnail, facts, why it cannot play) and its hover preview; one of the two files importing Isla.Wallpaper's video types, loaded by URL in VideoKit.
import QtQuick
import Isla.Wallpaper
import qs.services.state

// VideoCheck asks the sandboxed player once per file (cached), so the
// tile shows "checking", the thumbnail, or why the video cannot play.
// While `previewing` (the pointer rests on a ready tile) VideoPreview
// runs a Preview player: the first 2 s at 320x180, looped from memory,
// faded in over the thumbnail by opacity and out when the pointer leaves.
Item {
    id: media

    property string source
    property bool previewing: false

    readonly property string status: check.status
    readonly property string error: check.error
    readonly property string limit: check.limit
    readonly property string thumb: check.thumb

    VideoCheck {
        id: check

        source: media.source
    }

    VideoPreview {
        id: preview

        anchors.fill: parent
        source: media.source
        active: media.previewing && check.status === "ready"
        opacity: showing && active ? 1 : 0
        visible: opacity > 0.001

        Behavior on opacity {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }
}
