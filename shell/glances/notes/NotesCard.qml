pragma ComponentBehavior: Bound

// The Scratchpad card: the head with where the note is saved and Copy all, and the note's text area, which takes the keyboard as the card opens.
import QtQuick
import Quickshell
import qs.control
import qs.control.parts as Control
import qs.control.states
import qs.glances.kit
import qs.glances.parts
import qs.services.clipboard
import qs.services.notes
import qs.services.state

// HANDOFF "Beyond Noctalia", Scratchpad: card 440, padding 16 top, 12
// sides and bottom, 12 between the head and the text area (236 tall:
// its padding and about eleven lines). The head icon is `noteText`, or back when
// the panel opened it; Copy all copies the whole note and says so in the
// card's toast. Esc closes the card (GlanceCardView); the note is saved
// as it is typed and once more as the card closes (Notes).
GlanceCard {
    id: card

    readonly property string home: Quickshell.env("HOME") || "" // i18n: not text
    readonly property string where: home !== "" && Notes.file.startsWith(home + "/") ? "~" + Notes.file.slice(home.length) : Notes.file
    // "Saved as you type" only while that is true: a failed save says it
    // is not saved, an unreadable file that it could not be read.
    readonly property string headLine: Notes.error === "" ? qsTrId("glances.notesCard.savedAsYouType") : Notes.dirty ? qsTrId("glances.notesCard.notSaved") : qsTrId("glances.notesCard.couldNotReadTheNote")

    implicitWidth: 440
    implicitHeight: column.implicitHeight + 16 + 12
    onShownChanged: {
        if (shown)
            editor.focusEnd();
    }

    NotesWatch {
        active: card.shown
    }

    Column {
        id: column

        x: 12
        y: 16
        width: card.width - 24
        spacing: 12

        Section {
            shown: card.shown
            delay: 60

            ControlHead {
                width: parent.width
                glyph: Theme.glyph.noteText
                title: qsTrId("glances.notesCard.scratchpad")
                sub: card.headLine + ", " + card.where
                back: card.fromPanel
                backLabel: card.backLabel
                trailing: copyButton
                onBackRequested: card.closeRequested()
            }
        }
        Section {
            shown: card.shown
            delay: 100

            NoteEditor {
                id: editor

                width: parent.width
                height: 236
            }
        }
        Section {
            visible: Notes.error !== ""
            shown: card.shown
            delay: 120

            ErrorLine {
                text: Notes.error
            }
        }
    }

    Control.CardToast {
        id: toast

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
    }

    Component {
        id: copyButton

        Control.RoundButton {
            glyph: Theme.glyph.copy
            label: qsTrId("glances.notesCard.copyAll")
            onClicked: {
                Notes.flush();
                Clipboard.copyText(Notes.text, () => toast.show(qsTrId("glances.notesCard.copied")));
            }
        }
    }
}
