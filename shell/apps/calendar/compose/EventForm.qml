pragma ComponentBehavior: Bound
// The full event form in the app's right pane (create and edit): the rows, Cancel and Save (Ctrl+Enter), its menus, and the scope or notify sheet on an edit.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.form
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.services.system
import qs.ui.scroll
import "draft.js" as Draft
import "targets.js" as Targets
import "glyphs.js" as G

// view.draft: { id } to edit, a partial draft or null for a new event. The
// picker popover writes view.draft.calendarId; the form follows it.
FocusScope {
    id: form

    required property var view
    property var f: Draft.normalize(view.draft, CalendarStore, Clock.now, view.day, Targets.defaultCalendarId(CalendarStore))
    readonly property var source: f.id ? CalendarStore.find(f.id) : null
    property var orig: null
    readonly property var range: Draft.range(f)
    readonly property var check: f.allDay ? ({
            hit: false,
            text: ""
        }) : CalendarStore.revision >= 0 ? Targets.conflict(CalendarStore, range.start, range.end, source) : ({
            hit: false,
            text: ""
        })
    property string error: ""
    property bool busy: false
    property string timeFor: "start"

    function set(key, value) {
        const next = Object.assign({}, f);
        next[key] = value;
        f = next;
    }
    // A new start keeps the length.
    function setStart(hm) {
        const len = Draft.minOf(f.end) - Draft.minOf(f.start);
        const next = Object.assign({}, f);
        next.start = hm;
        next.end = Draft.hmOf(Math.min(Draft.minOf(hm) + len, 24 * 60 - 15));
        f = next;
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
    // A real edit in a time field.
    function timeEdited() {
        menus.timeEdited();
    }
    function openDate(anchor) {
        menus.datePop.open(anchor);
    }
    function openTimes(which, anchor) {
        timeFor = which;
        menus.timePop.open(anchor);
    }
    function closeTimes() {
        menus.timePop.close();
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
            body.titleInput.forceActiveFocus();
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
    function done(ok, result) {
        busy = false;
        if (ok)
            Targets.selectWhenReady(CalendarStore, view, result.id);
        else
            error = result && result.message ? result.message : "Could not save right now.";
    }
    function save() {
        if (busy)
            return;
        error = "";
        if (!f.id) {
            busy = true;
            CalendarStore.create(Draft.toCreate(f), (ok, result) => form.done(ok, result));
            return;
        }
        const changes = Draft.toUpdate(f, orig);
        if (Object.keys(changes).length === 0)
            return cancel();
        const guests = (source ? source.attendees || [] : []).filter(p => !p.self).length;
        if (source && source.recurring)
            return view.openSheet("scope", {
                event: source,
                changes: changes
            });
        if (guests > 0)
            return view.openSheet("notify", {
                event: source,
                changes: changes
            });
        busy = true;
        CalendarStore.update(f.id, Object.assign(changes, {
            notify: false
        }), "instance", (ok, result) => form.done(ok, result));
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
            Qt.callLater(() => body.titleInput.forceActiveFocus());
    }
    Keys.onPressed: event => handleKey(event)

    Connections {
        target: form.view

        function onDraftChanged() {
            const d = form.view.draft;
            if (d && d.calendarId && d.calendarId !== form.f.calendarId)
                form.set("calendarId", d.calendarId);
        }
    }

    PaneHead {
        id: head

        x: 14
        y: 4
        width: parent.width - 28
        title: form.f.id ? "Edit event" : "New event"
        glyph: form.f.id ? G.pencil : G.calPlus
        onClose: form.cancel()
    }
    Flickable {
        id: flick

        x: 8
        y: head.y + head.height + 6
        width: parent.width - 16
        height: foot.y - y - 4
        contentHeight: body.implicitHeight + 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        FormBody {
            id: body

            x: 6
            y: 2
            width: flick.width - 12
            form: form
        }

        EdgeScroll {}
    }
    Column {
        id: foot

        x: 14
        width: parent.width - 28
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        spacing: 6

        Text {
            visible: form.error !== ""
            width: parent.width
            text: form.error
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.danger
            renderType: Theme.textRendering
        }
        Item {
            width: parent.width
            height: 38

            PillButton {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                ghost: true
                text: "Cancel"
                onClicked: form.cancel()
            }
            PillButton {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                accent: true
                text: "Save"
                keyHint: "Ctrl ↵"
                available: !form.busy
                onClicked: form.save()
            }
        }
    }

    FormMenus {
        id: menus

        anchors.fill: parent
        form: form
    }
    Loader {
        visible: false
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "form";
            item.screen = "";
            item.view = hook;
        }
    }
    // The scenes' handle: set(field, value) as typing would, save(), openPicker().
    QtObject {
        id: hook

        function set(field, value) {
            if (field === "start")
                body.startField.type(value);
            else if (field === "end")
                form.set("end", body.startField.read(value) || form.f.end);
            else if (field === "guests")
                value.forEach(q => body.guestField.typeAndPick(q));
            else
                form.set(field, value);
        }
        function save() {
            form.save();
        }
        function openPicker() {
            form.openPicker(body.pickerButton);
        }
    }
}
