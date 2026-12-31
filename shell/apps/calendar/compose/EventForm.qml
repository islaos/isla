pragma ComponentBehavior: Bound
// The full event form in the app's right pane (create and edit): the rows, Cancel and Save (Ctrl+Enter), its menus, and the scope or notify sheet on an edit.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.form
import qs.apps.calendar.compose.form.frame
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.services.system
import "draft/draft.js" as Draft
import "draft/draft-out.js" as DraftOut
import "targets.js" as Targets
import "form/frame/saving.js" as Saving
import "glyphs.js" as G

// view.draft: { id } to edit, a partial draft or null for a new event. The
// picker popover writes view.draft.calendarId; the form follows it.
FocusScope {
    id: form

    required property var view
    property var f: Draft.normalize(view.draft, CalendarStore, Clock.now, view.day, Targets.defaultCalendarId(CalendarStore))
    readonly property var source: f.id ? CalendarStore.find(f.id) : null
    property var orig: null
    readonly property var range: DraftOut.range(f)
    readonly property var check: f.allDay || CalendarStore.revision < 0 ? Targets.none : Targets.conflict(CalendarStore, range.start, range.end, source)
    property string error: ""
    // Save was tried with no title: the title row says so.
    property bool tried: false
    property bool busy: false
    property string timeFor: "start"
    readonly property alias menus: menus

    function set(key, value) {
        f = Draft.assign(f, key, value);
    }
    function setStart(hm) {
        f = Draft.restart(f, hm);
    }
    // Ctrl+Enter saves, but does nothing while a menu holding the keyboard is
    // open (date, reminder, repeat); the time list leaves it to its field.
    function handleKey(event) {
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
            event.accepted = true;
            if (view.popover === "" || view.popover === "time")
                save();
        } else if (menus.timeKey(event)) {
            event.accepted = true;
        }
    }
    function openDate(anchor) {
        menus.datePop.open(anchor);
    }
    function openTimes(which, anchor) {
        timeFor = which;
        menus.timePop.open(anchor);
    }
    function openMenu(name, anchor) {
        (name === "reminder" ? menus.reminderPop : menus.repeatPop).open(anchor);
    }
    // The picker takes the keyboard while open and gives it back on close to
    // the field that had it, except a time field (its focus would reopen its
    // list): that one hands it to the title, a text field, so the view's
    // one-letter shortcuts stay off.
    function openPicker(anchor) {
        const typing = form.Window.activeFocusItem;
        if (typing && typing.parent as TimeField)
            flick.body.titleInput.forceActiveFocus();
        view.draft = Object.assign({}, view.draft || {}, {
            calendarId: f.calendarId
        });
        view.openPopover("picker", anchor, "left");
    }
    function cancel() {
        if (f.id)
            view.select(f.id);
        else
            view.closePane();
    }
    function focusTitle() {
        flick.body.titleInput.forceActiveFocus();
    }
    function save() {
        Saving.run(form, CalendarStore);
    }

    Component.onCompleted: {
        // Freeze the state: from now on the form edits it (the binding only seeded it).
        f = f;
        orig = f;
        if (!view.draft || view.draft.calendarId !== f.calendarId)
            view.draft = Object.assign({}, view.draft || {}, {
                calendarId: f.calendarId
            });
        if (!f.id)
            Qt.callLater(() => flick.body.titleInput.forceActiveFocus());
    }
    Keys.onPressed: event => handleKey(event)

    PaneHead {
        id: head

        x: 14
        y: 4
        width: parent.width - 28
        title: form.f.id ? qsTrId("calendar.eventForm.editEvent") : qsTrId("calendar.eventForm.newEvent")
        glyph: form.f.id ? G.pencil : G.calPlus
        onClose: form.cancel()
    }
    FormScroll {
        id: flick

        form: form
        y: head.y + head.height + 6
        limit: foot.y - 4
    }
    FormFoot {
        id: foot

        x: 14
        width: parent.width - 28
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        error: form.error
        busy: form.busy
        onCancel: form.cancel()
        onSave: form.save()
    }

    FormMenus {
        id: menus

        anchors.fill: parent
        form: form
    }
    FormHook {
        form: form
        body: flick.body
    }
}
