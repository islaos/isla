// Saving an edit with guests or a series: "Change recurring event" (scope radios, Notify guests) or the small "Notify guests?" sheet.
import QtQuick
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
                sheet.error = result && result.message ? result.message : "Could not save right now.";
                return;
            }
            view.closeSheet();
            Targets.selectWhenReady(CalendarStore, view, result.id);
        });
    }

    glyph: series ? G.repeat : G.email
    title: series ? "Change recurring event" : "Notify guests?"
    text: !event ? "" : series ? event.title + " repeats (" + event.recurrenceText.toLowerCase() + "). What does this edit change?" : "Send a Google email about the change to " + guests + (guests === 1 ? " guest?" : " guests?")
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
            text: sheet.series ? "Cancel" : "Don't send"
            onClicked: sheet.series ? sheet.view.closeSheet() : sheet.apply(false)
        },
        PillButton {
            accent: true
            glyph: sheet.series ? "" : G.send
            text: sheet.series ? "Save" : "Send"
            available: !sheet.busy
            onClicked: sheet.apply(sheet.series ? notifyRow.visible && notifyRow.checked : true)
        }
    ]

    Loader {
        visible: false
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "scope";
            item.screen = "";
            item.view = sheet;
        }
    }
}
