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

    // Accounts that cannot answer now say why instead of the chips.
    Row {
        visible: bar.account !== null && bar.account.state !== "ok"
        width: parent.width
        height: 30
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: bar.account && bar.account.state === "reauth" ? G.accountKey : G.lock
            size: 16
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 24 - (fix.visible ? fix.width + 8 : 0)
            text: !bar.account ? "" : bar.account.state === "reauth" ? "Reconnect " + bar.account.label + " to reply." : "Read only (ICS): replying needs full access to " + bar.account.label + "."
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        PillButton {
            id: fix

            anchors.verticalCenter: parent.verticalCenter
            visible: bar.account !== null && bar.account.state === "reauth"
            small: true
            text: "Reconnect"
            onClicked: CalendarStore.openPanel(bar.account.id)
        }
    }

    Item {
        id: head

        // Too narrow for the label and the chips side by side (large text): chips go under it.
        readonly property bool stacked: question.implicitWidth + 6 + chips.width + (headMore.visible ? headMore.width + 6 : 0) > width

        visible: bar.account !== null && bar.account.state === "ok"
        width: parent.width
        height: stacked ? question.implicitHeight + 6 + chips.height : 34

        Text {
            id: question

            y: head.stacked ? 0 : (34 - height) / 2
            width: head.stacked ? parent.width - 34 : chips.x - 6
            text: bar.ask ? "Going?" : "Your answer"
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(13.5)
            font.weight: Font.Bold
            color: bar.ask ? Theme.accent : Theme.ink
            renderType: Theme.textRendering
        }
        AnswerChips {
            id: chips

            x: head.stacked ? 0 : (headMore.visible ? headMore.x - 6 : head.width) - width
            y: head.stacked ? question.implicitHeight + 6 : 3
            response: bar.event.response
            pending: bar.pending
            onAnswer: response => bar.answer(response)
        }
        CircleButton {
            id: headMore

            anchors.right: parent.right
            y: 3
            visible: !bar.ask
            diameter: 28
            dim: true
            glyph: G.dots
            glyphSize: 15
            label: "More reply options"
            onClicked: bar.menu(headMore)
        }
    }

    // Who answers: the invited account; a switch when both of mine were invited.
    Item {
        visible: bar.account !== null && bar.account.state === "ok" && (bar.ask || bar.invited.length > 1)
        width: parent.width
        height: 28

        Glyph {
            id: mark

            anchors.verticalCenter: parent.verticalCenter
            text: bar.account ? bar.account.glyph : ""
            size: 13
            color: Theme.inkFaint
        }
        Text {
            anchors.left: mark.right
            anchors.leftMargin: 6
            anchors.right: trail.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: (bar.ask ? "Reply as " : "Replied as ") + "<font color=\"" + Theme.inkDim + "\">" + (bar.account ? bar.account.email : "") + "</font>"
            textFormat: Text.StyledText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Row {
            id: trail

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            AccountSwitch {
                anchors.verticalCenter: parent.verticalCenter
                visible: bar.invited.length > 1
                options: bar.invited.map(a => ({
                            id: a.id,
                            label: a.label
                        }))
                value: bar.account ? bar.account.id : ""
                onPicked: id => bar.chosenId = id
            }
            CircleButton {
                id: asMore

                anchors.verticalCenter: parent.verticalCenter
                visible: bar.ask
                diameter: 28
                dim: true
                glyph: G.dots
                glyphSize: 15
                label: "More reply options"
                onClicked: bar.menu(asMore)
            }
        }
    }

    Field {
        id: note

        visible: bar.noteOpen
        width: parent.width
        height: 34
        glyph: G.text
        placeholder: "Note for " + Dates.first(bar.event.organizer && bar.event.organizer.name ? bar.event.organizer.name : "the organizer")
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

    Row {
        visible: !bar.noteOpen && bar.sentNote !== ""
        width: parent.width
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: G.text
            size: 13
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 20
            text: "\"" + bar.sentNote + "\""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            font.italic: true
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Loader {
        visible: false
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "rsvp";
            item.screen = "";
            item.view = bar;
        }
    }
}
