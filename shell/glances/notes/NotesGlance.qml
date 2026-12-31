// The Scratchpad glance: one plain text note, its card with the text area (Super+N, the launcher), and once put in the pill its first line there and a tile on Home's hub.
import QtQuick
import qs.glances.kit
import qs.services.clipboard
import qs.services.notes
import qs.services.state

// An optional glance (IslaState.glanceOptional): shown nowhere until the
// user puts it in the pill in edit mode (the concept's "a glance tile on
// the hub if pinned"); its card opens from Super+N, the launcher and
// `isla-notes` either way. Its views hold the note open only while they
// show (NotesWatch), so a closed card and panel cost nothing.
GlanceDef {
    name: "notes" // i18n: not text
    label: qsTrId("glances.notesGlance.scratchpad")
    glyph: Theme.glyph.noteText
    row: Component {
        NotesRow {}
    }
    mini: Component {
        NotesMini {}
    }
    card: Component {
        NotesCard {}
    }
    sizes: ["S", "Wide", "Large"] // i18n: not text
    widget: Component {
        NotesWidget {}
    }

    function hubText(entry) {
        return Notes.firstLine;
    }

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.noteText,
            text: "",
            bold: label
        };
    }

    function actions(entry) {
        return [
            {
                label: qsTrId("glances.notesGlance.copyAll"),
                glyph: Theme.glyph.copy,
                run: () => Clipboard.copyText(Notes.text)
            }
        ];
    }
}
