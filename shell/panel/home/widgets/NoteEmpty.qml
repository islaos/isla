// The notifications widget with nothing to show: a quiet line.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

Row {
    spacing: 10

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkFaint
        text: IslaState.dnd ? Theme.glyph.bellOff : Theme.glyph.check
    }

    Label {
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Theme.inkFaint
        text: IslaState.dnd ? qsTrId("panel.noteEmpty.newNotificationsWaitHereQuietly") : qsTrId("panel.noteEmpty.youAreAllCaughtUp")
    }
}
