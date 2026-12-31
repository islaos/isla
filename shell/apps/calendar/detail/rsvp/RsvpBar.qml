pragma ComponentBehavior: Bound
// The detail's RSVP footer: "Going?" or "Your answer", Yes/Maybe/No, who answers (the invited account), a note, and the read-only reason.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../../core/dates.js" as Dates
import "../../compose/glyphs.js" as G

Column {
    id: bar

    required property var view
    required property var event
    readonly property string eventId: event.id
    readonly property bool ask: event.response === "needsAction"
    readonly property var invited: CalendarStore.revision >= 0 ? CalendarStore.connected.filter(a => (event.attendees || []).some(p => p.email === a.email)) : []
    property string chosenId: ""
    readonly property var account: invited.find(a => a.id === chosenId) || invited.find(a => a.id === event.accountId) || invited[0] || null
    readonly property var me: (event.attendees || []).find(p => account && p.email === account.email) || (event.attendees || []).find(p => p.self) || null
    readonly property string sentNote: me && me.comment ? me.comment : (sent[event.id] || "")
    property bool noteOpen: false
    property string pending: ""
    // Notes I sent this session, by event id, until the helper echoes them.
    property var sent: ({})

    signal menu(Item anchor)

    function openNote() {
        noteOpen = true;
        if (note.text === "")
            note.text = sentNote;
        Qt.callLater(() => note.input.forceActiveFocus());
    }
    function setNote(text) {
        if (!noteOpen)
            openNote();
        note.text = text;
    }
    function answer(response) {
        const comment = noteOpen ? note.text.trim() : sentNote;
        const id = event.id;
        pending = response;
        if (comment !== "") {
            const copy = Object.assign({}, sent);
            copy[id] = comment;
            sent = copy;
        }
        noteOpen = false;
        CalendarStore.rsvp(id, response, comment, account ? account.id : "", ok => {
            bar.pending = "";
            if (ok)
                bar.view.select(id);
        });
    }

    spacing: 6
    onEventIdChanged: {
        noteOpen = false;
        note.text = "";
        chosenId = "";
        pending = "";
    }

    RsvpBlocked {
        host: bar
    }

    RsvpHead {
        host: bar
    }

    RsvpAs {
        host: bar
    }

    Field {
        id: note

        visible: bar.noteOpen
        width: parent.width
        height: 34
        glyph: G.text
        placeholder: qsTrId("calendar.rsvpBar.noteFor").arg(Dates.first(bar.event.organizer && bar.event.organizer.name ? bar.event.organizer.name : qsTrId("calendar.rsvpBar.theOrganizer")))
        onKeyPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                event.accepted = true;
                if (!bar.ask)
                    bar.answer(bar.event.response);
            } else if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                bar.noteOpen = false;
            }
        }
    }

    RsvpSent {
        host: bar
    }

    Loader {
        visible: false
        active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "rsvp";
            item.screen = "";
            item.view = bar;
        }
    }
}
