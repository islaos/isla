// The first sync: the "Today" head over a skeleton of rows.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import "../calendar-days.js" as Days

Column {
    Text {
        height: 32
        leftPadding: 10
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.StyledText
        text: "<b><font color=\"" + Theme.ink + "\">" + qsTrId("calendar.agendaLoading.today") + "</font></b>&nbsp;" + Days.dayHead(Clock.now, Clock.now).rest // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Skeleton {
        width: parent.width
        rows: 8
    }
}
