// Slack activity: the island grows into a zoomable window hosting the shared Slack page, with its workspace rail.
import QtQuick
import qs.apps.web
import qs.services.state

// Slack inside the island, opened from IPC (toggleSlack, Super+A). Larger
// than the WhatsApp view, since it is a work tool read for long stretches:
// 1180x780 on a 1440p monitor, scaled with the monitor's logical height.
// The page zoom is that scale times IslaState.slackZoom (Ctrl+= / Ctrl+- /
// Ctrl+0 in the view). Zoom only makes things bigger: the view grows with
// it so the page keeps the same layout width, never a narrower page with
// scroll bars.
//
// Signed in to several workspaces, a rail of their icons runs down the
// left (TeamRail): mention badges and unread dots, a click switches (so do
// Ctrl+1..9 and Ctrl+Shift+[ / ] in the page). The panel widens by the
// rail; the page keeps its width.
WebAppView {
    id: view

    // The page's layout width in CSS pixels, the same at every zoom. Slack
    // drops the conversation under 960 with a side view open (measured on
    // the logged-in client); 1160 leaves room for a thread beside it.
    readonly property int pageWidth: baseWidth - 2 * inset
    readonly property int maxWidth: Math.round(output.width * 0.9)
    // The window under the view also holds the picker tray; both fit.
    readonly property int maxHeight: Math.round(output.height * 0.8)
    // The workspace rail, while there are several (Slack.teams).
    readonly property bool hasRail: Slack.teams.length > 1
    readonly property int iconSize: Math.round(34 * factor)
    readonly property int fitWidth: Math.ceil(pageWidth * zoom) + 2 * inset

    app: Slack
    name: "slack"
    baseWidth: 1180
    baseHeight: 780
    minWidth: 860
    railWidth: hasRail ? iconSize + Math.round(14 * factor) : 0
    // Past the widest view the monitor allows, the zoom stops growing.
    zoom: Math.min(factor * IslaState.slackZoom, (maxWidth - 2 * inset - railWidth) / pageWidth)
    implicitWidth: fitWidth + railWidth
    // Taller in step; past the monitor's limit the page scrolls vertically
    // inside Slack, as it always does.
    implicitHeight: Math.min(maxHeight, Math.round(fitWidth * baseHeight / baseWidth))

    TeamRail {
        shown: view.shown && view.hasRail
        iconSize: view.iconSize
        factor: view.factor
        x: view.inset
        y: view.frame.y + Math.round(10 * view.factor)
        width: view.railWidth
        height: view.frame.height - Math.round(10 * view.factor)
    }
}
