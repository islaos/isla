// The folded waiting room (T-2, T0) and the late meeting: tile, title and countdown or lateness, who accepted, Entrar.
import QtQuick
import qs.glances.call.parts
import qs.glances.meeting.live
import qs.services.calendar
import qs.services.state

// Mock .f-meet-wait (56 tall, radius 26): padding 0 8 0 10, gap 12; the
// tile 36, the title over "começa em 1:48, 4 confirmaram" ("Começou há
// 0:42" at T0; late: "Começou há 3 min" in danger), up to three 22 px
// pictures of who accepted (4 px further), and Entrar 40 tall (4 px
// further), pulsing at T0.
Item {
    id: wait

    readonly property string phase: LiveMeeting.phase
    readonly property string going: LiveMeeting.going.length + " confirmaram"
    readonly property string line: {
        const lead = LiveMeeting.lead;
        if (phase === "late")
            return "<font color=\"" + Theme.danger + "\">Começou há " + Math.max(1, Math.floor(-lead / 60)) + " min</font>, " + going;
        if (phase === "start" || lead <= 0)
            return "Começou há " + LiveStyle.clockText(-lead) + ", " + going;
        return "começa em " + LiveStyle.clockText(lead) + ", " + going;
    }

    // The pictures' 2 px rings overhang their slot (mock box-shadow).
    implicitWidth: 10 + tile.width + 12 + lines.implicitWidth + 12 + 4 + (faces.width - 4) + 12 + 4 + join.width + 8
    implicitHeight: 56

    AppTile {
        id: tile

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        glyph: LiveStyle.video
        tone: LiveMeeting.tone
    }

    MeetLines {
        id: lines

        x: tile.x + tile.width + 12
        anchors.verticalCenter: parent.verticalCenter
        title: LiveMeeting.event ? LiveMeeting.event.title : ""
        sub: wait.line
    }

    Avatars {
        id: faces

        x: lines.x + lines.implicitWidth + 16 - 2
        anchors.verticalCenter: parent.verticalCenter
        people: LiveMeeting.going
        ring: Theme.rest
    }

    JoinButton {
        id: join

        x: parent.width - 8 - width
        anchors.verticalCenter: parent.verticalCenter
        pulsing: wait.phase === "start"
        onClicked: Calendar.join(LiveMeeting.event.id)
    }
}
