// Slack activity: the island grows into a zoomable window hosting the shared Slack page, with its workspace rail.
import QtQuick
import qs.apps.web
import qs.services.state

// Slack inside the island, opened from IPC (toggleSlack, Super+A). Larger
// than the WhatsApp view, since it is a work tool read for long stretches:
// 1160x766 (1208x766 with the rail) on a 1440p monitor, scaled with the monitor's logical height,
// and zoomed with Ctrl+= / Ctrl+- / Ctrl+0 (see WebAppView). Slack drops
// the conversation under 960 CSS pixels with a side view open (measured on
// the logged-in client); 1160 leaves room for a thread beside it.
//
// Signed in to several workspaces, a rail of their icons runs down the
// left (TeamRail): mention badges and unread dots, a click switches (so do
// Ctrl+1..9 and Ctrl+Shift+[ / ] in the page). The panel widens by the
// rail; the page keeps its width.
WebAppView {
    id: view

    // The workspace rail, while there are several (Slack.teams); Slack as
    // it ships draws its own.
    readonly property bool hasRail: IslaState.slackRestyle && Slack.teams.length > 1
    readonly property int iconSize: Math.round(34 * factor)

    app: Slack
    name: "slack"
    baseWidth: 1180
    baseHeight: 766
    minWidth: 860
    railWidth: hasRail ? iconSize + Math.round(14 * factor) : 0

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
