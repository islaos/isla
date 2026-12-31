// The two When chips of SetupSheet: every day at a time, or only when asked.
import QtQuick
import qs.apps.files
import qs.apps.files.drive.setup

Row {
    id: row

    // "HH:MM", or "" for only when asked.
    property string daily: "03:00"

    // A chip was clicked: the new time, or "".
    signal chosen(string daily)

    spacing: 8

    WhenChip {
        glyph: FileIcons.calendarClock
        text: qsTrId("files.whenRow.everyDayAt").arg(row.daily || "03:00")
        selected: row.daily !== ""
        onClicked: row.chosen(row.daily || "03:00")
    }
    WhenChip {
        text: qsTrId("files.whenRow.onlyWhenIAsk")
        selected: row.daily === ""
        onClicked: row.chosen("")
    }
}
