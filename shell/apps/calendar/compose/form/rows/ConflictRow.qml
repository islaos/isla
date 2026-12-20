// The form's conflict line: a green check when the time is free, a red alert naming what it overlaps.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.form
import qs.services.state
import qs.ui
import "../../glyphs.js" as G

FormRow {
    id: row

    required property var form
    readonly property var f: form.f
    visible: !row.f.allDay
    height: Math.max(22, check.implicitHeight)

    Row {
        id: check

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: row.form.check.hit ? G.calAlert : G.checkCircle
            size: 13
            color: row.form.check.hit ? Theme.danger : Theme.success
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.form.check.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.form.check.hit ? Theme.danger : Theme.success
            renderType: Theme.textRendering
        }
    }
}
