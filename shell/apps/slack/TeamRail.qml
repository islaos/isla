pragma ComponentBehavior: Bound

// The Slack view's workspace rail: one button per signed-in workspace (Slack.teams), a click switches.
import QtQuick
import qs.ui
import qs.ui.scroll

Reveal {
    id: rail

    property int iconSize: 34
    property real factor: 1
    // The workspace a click went to while the page cannot say so: a
    // signed-out one (Slack leaves for its sign-in page, which has no
    // rail) or any one picked from that page. It is ringed until the
    // client reports its workspaces again.
    property string pendingTeam: ""
    // What the last report said, so a page without a rail (which keeps
    // the list as it was) does not count as one.
    readonly property string reported: JSON.stringify(Slack.teams)

    onReportedChanged: pendingTeam = ""

    delay: 60
    inDuration: 340
    fromScale: 0.97
    transformOrigin: Item.Top

    ListView {
        id: teamList

        anchors.fill: parent
        spacing: Math.round(8 * rail.factor)
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: Slack.teams

        delegate: TeamButton {
            id: button

            width: teamList.width
            iconSize: rail.iconSize
            active: rail.pendingTeam !== "" ? button.modelData.id === rail.pendingTeam : button.modelData.active
            onActivated: {
                if (button.modelData.signedOut || rail.pendingTeam !== "")
                    rail.pendingTeam = button.modelData.id;
                Slack.switchTeam(button.modelData.id);
                if (Slack.view !== null)
                    Slack.view.forceActiveFocus();
            }
        }

        EdgeScroll {}
    }
}
