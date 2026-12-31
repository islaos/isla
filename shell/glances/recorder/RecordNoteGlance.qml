// How a recording ended, as a short temporary glance ("recordnote"): the saved file with Show in Files and Copy path, or why it could not record.
import QtQuick
import qs.apps.files
import qs.glances.kit
import qs.services.clipboard
import qs.services.state

// RecordNotes (services/recorder) pushes { key: "recordnote:<n>", id:
// "recordnote", kind: "temp", data, dwell } on the focused island: 8 s for
// a saved file, 5 s for a failure. The row's buttons act at once; a click
// elsewhere on a saved one opens the same two as quick actions, on a
// failure it dismisses it.
GlanceDef {
    name: "recordnote" // i18n: not text
    label: qsTrId("glances.recordNoteGlance.screenRecorder")
    glyph: Theme.glyph.recordCircle
    bubbleable: false
    hideable: false
    available: false
    row: Component {
        RecordNoteRow {}
    }

    function file(entry) {
        const d = entry && entry.data ? entry.data : null;
        return d && d.saved ? d.file : "";
    }

    function menuHead(entry) {
        return {
            glyph: Theme.glyph.recordCircle,
            text: "",
            bold: file(entry) !== "" ? (entry.data.early ? qsTrId("glances.recordNoteGlance.recordingStoppedEarly") : qsTrId("glances.recordNoteGlance.recordingSaved")) : label
        };
    }

    function actions(entry) {
        const f = file(entry);
        if (f === "")
            return [];
        return [
            {
                label: Files.appOff ? qsTrId("glances.recordNoteGlance.showInFolder") : qsTrId("glances.recordNoteGlance.showInFiles"),
                glyph: Theme.glyph.folder,
                run: () => Files.show("items", [f])
            },
            {
                label: qsTrId("glances.recordNoteGlance.copyPath"),
                glyph: Theme.glyph.copy,
                run: () => Clipboard.copyText(f)
            }
        ];
    }

    function activate(deck, entry) {
        if (file(entry) !== "")
            deck.menu.show(entry.key, "pill", "pointer");
        else
            deck.temps.dismiss(entry.key);
        return true;
    }
}
