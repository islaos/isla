// One workspace on the Slack view's rail: its icon or initials, a ring when open, a mention badge or unread dot.
import QtQuick
import Quickshell.Widgets
import qs.services.demo
import qs.services.state

Item {
    id: team

    // One of Slack.teams.
    required property var modelData
    property int iconSize: 34
    // Ringed as the open workspace: Slack's own flag, unless the rail
    // says a switch is pending (TeamRail.pendingTeam).
    property bool active: modelData.active

    signal activated

    height: iconSize + 6
    Accessible.role: Accessible.Button
    Accessible.name: {
        const who = Demo.active ? qsTrId("slack.teamButton.workspace") : modelData.name;
        if (modelData.mentions > 0)
            return qsTrId("slack.teamButton.nMentions", modelData.mentions).arg(who);
        return modelData.unread ? qsTrId("slack.teamButton.unread").arg(who) : who;
    }

    // The open workspace: a ring around its icon.
    Rectangle {
        anchors.centerIn: icon
        width: icon.width + 6
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: team.active ? Theme.ink : teamMouse.containsMouse ? Theme.inkFaint : "transparent"
    }

    ClippingRectangle {
        id: icon

        anchors.centerIn: parent
        width: team.iconSize
        height: width
        radius: width / 2
        color: Theme.fillHover
        opacity: team.active || teamMouse.containsMouse ? 1 : 0.82
        scale: teamMouse.pressed ? 0.94 : 1

        Text {
            anchors.centerIn: parent
            visible: picture.status !== Image.Ready
            // Demo mode: invented initials for the workspace, no picture.
            text: Demo.active ? Demo.pick(["Ax", "Bo", "Ky", "Lu", "No", "Ve"], team.modelData.id) : team.modelData.initials || team.modelData.name.slice(0, 1) // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(team.iconSize * 0.38))
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Image {
            id: picture

            anchors.fill: parent
            source: Demo.active ? "" : team.modelData.icon
            sourceSize.width: team.iconSize * 2
            sourceSize.height: team.iconSize * 2
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            mipmap: true
        }

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    // Mentions as a count, other unreads as a dot, a signed-out workspace
    // as a warning mark.
    Rectangle {
        id: badge

        readonly property string label: team.modelData.signedOut ? "!" : team.modelData.mentions > 99 ? "99+" : team.modelData.mentions > 0 ? String(team.modelData.mentions) : ""

        visible: label !== "" || (team.modelData.unread && !team.active)
        anchors.right: icon.right
        anchors.top: icon.top
        anchors.rightMargin: label !== "" ? -5 : -1
        anchors.topMargin: label !== "" ? -4 : -1
        width: label !== "" ? Math.max(height, badgeText.implicitWidth + 8) : 10
        height: label !== "" ? 17 : 10
        radius: height / 2
        color: label !== "" ? Theme.danger : Theme.ink
        border.width: 2
        border.color: Theme.sheet

        Text {
            id: badgeText

            anchors.centerIn: parent
            text: badge.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: Theme.inkOnDanger
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: teamMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: team.activated()
    }
}
