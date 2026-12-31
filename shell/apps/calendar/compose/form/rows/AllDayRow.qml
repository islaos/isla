// The form's all day switch, with the length of the event beside it.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.form
import qs.services.state
import qs.ui
import "../../../core/dates.js" as Dates
import "../../draft/draft.js" as Draft

FormRow {
    id: row

    required property var form
    readonly property var f: form.f
    height: Math.max(30, allDayLabel.implicitHeight + 8)

    Text {
        id: allDayLabel

        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("calendar.allDayRow.allDay")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        anchors.right: allDay.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: row.f.allDay ? "" : Dates.dur(Draft.minOf(row.f.end) - Draft.minOf(row.f.start))
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    Switch {
        id: allDay

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        checked: row.f.allDay
        label: qsTrId("calendar.allDayRow.allDay")
        onToggled: value => row.form.set("allDay", value)
    }
}
