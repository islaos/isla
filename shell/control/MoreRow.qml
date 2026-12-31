// A Control center page's "More settings" row: the app cog, what the Settings app adds, and a click that opens the app at that section; absent inside the app.
import QtQuick
import qs.control.parts
import qs.services.state

// HANDOFF "More settings row": a Row with `appCog` in `inkDim`, last in
// its page. The page's host opens the app (ControlView.openSettings,
// which closes the screen under it). Hosted by the Settings app itself
// (`view.embedded`) the row is gone, and so is its keyboard stop: a page
// counts `stops` (1 or 0).
ListRow {
    id: row

    required property var view
    // The Settings app's section this row opens (apps/settings/sections.js).
    required property string section

    // Not `visible`: inside a group still revealing (invisible at 0) that
    // would read 0 and keep the group from ever showing.
    readonly property bool present: view.embedded !== true
    readonly property int stops: present ? 1 : 0

    visible: present
    glyph: Theme.glyph.appCog
    glyphColor: Theme.inkDim
    title: qsTrId("control.moreRow.moreSettings")
    trail: Theme.glyph.chevronRight
    onClicked: view.openSettings(section)
}
