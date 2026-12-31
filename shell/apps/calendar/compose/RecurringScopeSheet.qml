// Saving an edit with guests or a series: "Change recurring event" (scope radios, Notify guests) or the small "Notify guests?" sheet.
import QtQuick
import "../../../services/i18n/fill.js" as Fill
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.sheets
import qs.services.state
import "glyphs.js" as G
import "targets.js" as Targets

// view.sheet "scope" or "notify"; view.sheetData { event, changes } from the form.
SheetCard {
    id: sheet

    required property var view
    readonly property bool series: view.sheet === "scope"
    readonly property var event: view.sheetData ? view.sheetData.event : null
    readonly property var changes: view.sheetData ? view.sheetData.changes : ({})
    readonly property int guests: event ? (event.attendees || []).filter(p => !p.self).length : 0
    property string error: ""
    property bool busy: false

    function choose(value) {
        scope.value = value;
    }
    function apply(notify) {
        if (!event || busy)
            return;
        busy = true;
        const view = sheet.view;
        const draft = Object.assign({}, changes, {
            notify: notify
        });
        CalendarStore.update(event.id, draft, series ? scope.value : "instance", (ok, result) => {
            sheet.busy = false;
            if (!ok) {
                sheet.error = result && result.message ? result.message : qsTrId("calendar.recurringScopeSheet.couldNotSaveRightNow");
                return;
            }
            view.closeSheet();
            Targets.selectWhenReady(CalendarStore, view, result.id);
        });
    }

    glyph: series ? G.repeat : G.email
    title: series ? qsTrId("calendar.recurringScopeSheet.changeRecurringEvent") : qsTrId("calendar.recurringScopeSheet.notifyGuests")
    text: !event ? "" : series ? Fill.fill(qsTrId("calendar.recurringScopeSheet.repeatsWhatDoesThisEdit"), [event.title, event.recurrenceText.toLowerCase()]) : qsTrId("calendar.recurringScopeSheet.sendAGoogleEmailAbout", guests)
    onDismissed: view.closeSheet()
    onAccepted: apply(series ? notifyRow.visible && notifyRow.checked : true)

    ScopeList {
        id: scope

        visible: sheet.series
        width: parent.width
        focus: sheet.series
    }
    NotifyRow {
        id: notifyRow

        visible: sheet.series && sheet.guests > 0
        width: parent.width
        count: sheet.guests
    }
    Text {
        visible: sheet.error !== ""
        width: parent.width
        text: sheet.error
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        color: Theme.danger
        renderType: Theme.textRendering
    }

    actions: [
        PillButton {
            ghost: true
            text: sheet.series ? qsTrId("calendar.recurringScopeSheet.cancel") : qsTrId("calendar.recurringScopeSheet.dontSend")
            onClicked: sheet.series ? sheet.view.closeSheet() : sheet.apply(false)
        },
        PillButton {
            accent: true
            glyph: sheet.series ? "" : G.send
            text: sheet.series ? qsTrId("calendar.recurringScopeSheet.save") : qsTrId("calendar.recurringScopeSheet.send")
            available: !sheet.busy
            onClicked: sheet.apply(sheet.series ? notifyRow.visible && notifyRow.checked : true)
        }
    ]

    Loader {
        visible: false
        active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "scope";
            item.screen = "";
            item.view = sheet;
        }
    }
}
