pragma Singleton

// Text from a region: the screenshot's region selection on a frozen screen (or a region Capture already cut), tesseract (modules.isla.ocr.languages, Portuguese then English by default) at low priority, the text to the clipboard and "12 lines copied" on the island.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.clipboard
import "text.js" as Ocr

// grab() runs ocr.sh once through ToolRun (one tool at a time, after the
// launcher has left the screen), off the GUI thread: grimblast's `area`,
// a frozen screen as Capture's (drag a region or click a
// window), into a private file under $XDG_RUNTIME_DIR, then tesseract
// under nice 19 with one thread; the file is deleted however it ends.
// `por+eng` keeps Portuguese accents that `eng+por` drops at UI sizes,
// and reads English the same. Cancelled (10) or terminated (143): no
// result. The text is copied as sensitive, so the clipboard history
// skips it: screen text can hold tokens and codes. read(file) skips the
// selection: Capture hands over its region of the frozen copy, written
// into the same private folder, and ocr.sh deletes it the same way.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla-ocr" // i18n: not text
    readonly property string script: Qt.resolvedUrl("ocr.sh").toString().replace(/^file:\/\//, "")
    property int code: -1
    property string file: ""

    function grab() {
        read("");
    }

    function read(path) {
        ToolRun.start("text", () => {
            code = -1;
            file = path;
            out.done = false;
            proc.running = true;
        });
    }

    // The exit code and the output both arrive; whichever is last ends it.
    function settle() {
        if (code < 0 || proc.running || !out.done)
            return;
        ToolRun.finish();
        done(code, out.text);
        code = -1;
    }

    function done(c, text) {
        if (c === 10 || c === 143)
            return;
        if (c !== 0) {
            ToolNotes.show({
                kind: "text",
                failed: true,
                lines: 0
            }, qsTrId("tools.screenText.couldNotReadText"));
            return;
        }
        const t = Ocr.clean(text);
        const note = {
            kind: "text",
            failed: false,
            lines: t.lines
        };
        if (t.lines === 0)
            ToolNotes.show(note, qsTrId("tools.screenText.noTextFound"));
        else
            Clipboard.copyText(t.text, () => ToolNotes.show(note, qsTrId("tools.screenText.nLineSCopied", t.lines)), true);
    }

    Process {
        id: proc

        command: ["bash", root.script, root.dir].concat(root.file !== "" ? [root.file] : [])
        stdout: StdioCollector {
            id: out

            property bool done: false

            onStreamFinished: {
                done = true;
                Qt.callLater(root.settle);
            }
        }
        // Killed by a signal (not through its own trap): no result either.
        onExited: (c, status) => {
            root.code = status === 0 ? c : 143;
            Qt.callLater(root.settle);
        }
    }
}
