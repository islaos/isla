pragma ComponentBehavior: Bound

// The Slack view's workspace rail: one button per signed-in workspace (Slack.teams), a click switches.
import QtQuick
import qs.ui

Reveal {
    id: rail

    property int iconSize: 34
    property real factor: 1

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
            onActivated: {
                Slack.switchTeam(button.modelData.id);
                if (Slack.view !== null)
                    Slack.view.forceActiveFocus();
            }
        }
    }
}
