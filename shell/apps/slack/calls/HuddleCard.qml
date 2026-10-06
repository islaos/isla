pragma ComponentBehavior: Bound

// The hover panel's huddle card: channel, people count, timer, participants, and Mute, Share, Open Slack, Leave.
import QtQuick
import qs.apps.slack
import qs.services.state
import qs.ui

// The live huddle in the hover panel, in the media card's slot (396 x 182,
// inset radius 22 on the fill, padding 12). Top: the green headphones
// tile, the channel, the workspace and head count, and the timer after a
// green dot. Then the people (you first): 40 round pictures with first
// names under, the speaking ring and the muted badge. Then four equal
// actions that press Slack's own controls; Open Slack opens the view.
Rectangle {
    id: card

    // Output the panel is on: Open Slack opens the view there.
    property string screenName
    // The last huddle, kept while the card fades out after it ends.
    property var h: null
    readonly property var huddle: SlackCalls.huddle
    readonly property var people: h === null ? [] : h.people.filter(p => p.me).concat(h.people.filter(p => !p.me))
    readonly property int shown: people.length > 6 ? 5 : people.length
    // The card's fill as an opaque color, to cut the badges out of.
    readonly property color surface: Qt.tint(Theme.pill, Theme.fill)
    readonly property string team: h === null ? "" : CallStyle.teamName(h.team)
    readonly property string count: people.length === 1 ? "1 person" : people.length + " people"

    implicitHeight: 182
    radius: 22
    color: Theme.fill

    onHuddleChanged: if (huddle !== null) h = huddle
    Component.onCompleted: h = huddle

    // Top row: tile, channel and count, timer.
    Rectangle {
        id: tile

        x: 12
        y: 12
        width: 40
        height: 40
        radius: 20
        color: Qt.alpha(CallStyle.green, 0.18)

        Glyph {
            anchors.centerIn: parent
            size: 19
            color: CallStyle.green
            text: CallStyle.headphones
        }
    }

    Column {
        anchors.verticalCenter: tile.verticalCenter
        x: tile.x + tile.width + 10
        width: time.x - x - 10
        spacing: 1

        Label {
            width: parent.width
            text: card.h === null ? "" : (card.h.channel.startsWith("#") || card.h.channel === "" ? card.h.channel : "#" + card.h.channel)
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
        }
        Label {
            width: parent.width
            text: (card.team !== "" ? "Huddle in " + card.team + ", " : "Huddle, ") + card.count
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
        }
    }

    Row {
        id: time

        anchors.verticalCenter: tile.verticalCenter
        x: card.width - width - 16
        spacing: 7

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 3.5
            color: CallStyle.green
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: card.h === null ? "" : CallStyle.elapsed(card.h.startedAt)
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: Theme.ink
        }
    }

    // People: up to six, or five and "+N".
    Row {
        x: 14
        y: 65
        spacing: 14

        Repeater {
            model: card.people.slice(0, card.shown)

            delegate: Column {
                id: person

                required property var modelData

                width: 48
                spacing: 5

                CallAvatar {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: 40
                    gap: 2
                    person: person.modelData
                    ring: person.modelData.speaking
                    muted: person.modelData.muted
                    cutout: card.surface
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, 60)
                    horizontalAlignment: Text.AlignHCenter
                    text: person.modelData.me ? "You" : CallStyle.firstName(person.modelData.name)
                    font.pixelSize: Theme.fs(12)
                    color: person.modelData.speaking ? Theme.ink : Theme.inkDim
                }
            }
        }

        Rectangle {
            visible: card.people.length > card.shown
            width: 40
            height: 40
            radius: 20
            color: Theme.fill

            Label {
                anchors.centerIn: parent
                text: "+" + (card.people.length - card.shown)
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.inkDim
            }
        }
    }

    Row {
        id: actions

        readonly property real each: (card.width - 24 - 3 * spacing) / 4
        readonly property bool muted: card.h !== null && card.h.muted
        readonly property bool sharing: card.h !== null && card.h.sharing

        x: 12
        y: 140
        spacing: 6

        CallAction {
            width: actions.each
            glyph: actions.muted ? CallStyle.microphoneOff : CallStyle.microphone
            label: actions.muted ? "Unmute" : "Mute"
            tone: actions.muted ? "off" : ""
            onClicked: SlackCalls.action("mute")
        }
        CallAction {
            width: actions.each
            glyph: actions.sharing ? CallStyle.stop : CallStyle.share
            label: actions.sharing ? "Stop" : "Share"
            tone: actions.sharing ? "off" : ""
            onClicked: SlackCalls.action("share")
        }
        CallAction {
            width: actions.each
            glyph: Theme.glyph.slack
            label: "Open Slack"
            onClicked: IslaState.openSlack(card.screenName)
        }
        CallAction {
            width: actions.each
            glyph: CallStyle.hangup
            label: "Leave"
            tone: "danger"
            onClicked: SlackCalls.action("leave")
        }
    }

    component Label: Text {
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Theme.font
        renderType: Theme.textRendering
    }
}
