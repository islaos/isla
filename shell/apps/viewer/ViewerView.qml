pragma ComponentBehavior: Bound

// Isla Viewer in the island: the Activity the pill grows into, the monitor less room for a notification's ear on the left and right and 48 at the bottom, flush with the top, radius 34, holding the frame only while open.
import QtQuick
import Quickshell
import qs.pill
import qs.services.state

// Direction A: the screenshot's notification keeps growing, in one
// spring, into the viewer (an app view at priority 95, like Settings;
// never kept open: it covers the monitor). Sized in the island's 100%
// pixels, so it fits the monitor under the interface size (Theme.ui).
// Its frame (ViewerFrame) exists only while the viewer is open and for
// its reveal out: closed, nothing of it exists, no player runs. The
// island window makes room for it through Viewer.holds. Notifications
// wait as ears while it is open: an ear hangs 8 past the pill's edge and
// is up to 212 wide (each times Theme.notice), so each side keeps 232
// (an ear plus 12 to the monitor's edge), at least 48, always: a
// notification never resizes the media (a resize restarts a video's
// player), and the ear keeps its own motion, hover and click.
Activity {
    id: activity

    required property ShellScreen output
    // The monitor's name and size, kept as they were once it goes away
    // (each reads itself), until the island under this view goes too.
    readonly property string outputName: output ? output.name : outputName
    readonly property int outputWidth: output ? output.width : outputWidth
    readonly property int outputHeight: output ? output.height : outputHeight
    readonly property var frame: body.item

    name: "viewer" // i18n: not text
    priority: 95
    keyboard: true
    radius: 34
    wanted: Viewer.screen === outputName
    implicitWidth: Math.max(480, Math.floor(outputWidth / Theme.ui) - 2 * Math.max(48, Math.ceil(232 * Theme.notice)))
    implicitHeight: Math.max(360, Math.floor(outputHeight / Theme.ui) - 48)
    onDismissRequested: Viewer.close()
    onShownChanged: frame?.shownChanged(shown)
    onWantedChanged: if (!wanted)
        linger.restart()

    Loader {
        id: body

        anchors.fill: parent
        active: activity.wanted || linger.running
        focus: true
        sourceComponent: ViewerFrame {
            app: activity
        }
        onLoaded: activity.frame.shownChanged(activity.shown)
    }

    // The frame's reveal out (130 ms) plays before it goes.
    Timer {
        id: linger

        interval: 400
    }
}
