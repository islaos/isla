// Isla Viewer's Edit in Annotate: the picture goes to Annotate as the sandboxed player's full-size PNG of it (alpha kept, never shrunk), with Done saving over a screenshot Annotate itself saved this session.
import QtQuick
import qs.services.annotate
import "../media.js" as Media

// Annotate's file mode reads the picture with Qt's Image in the island,
// so it is never handed a file Isla did not write: ViewerExport has the
// player decode it again at its own size into
// $XDG_RUNTIME_DIR/isla/viewer/edit.png, and Annotate opens that. A
// picture over the export caps is refused, never shrunk: `refused(words)`
// says why for the toast, as for any other export failure. Done saves a
// new shot, unless the file shown is one Annotate saved this session (its
// exact path): Done then saves over it, as the notification's Edit does,
// and only while it is still the file Annotate saved (Annotate checks its
// identity). `leave()` closes the viewer just before Annotate opens;
// `cancel()` drops an export still on its way.
QtObject {
    id: edit

    readonly property ViewerExport job: ViewerExport {}

    signal leave
    signal refused(string words)

    function start(picture, source, screen) {
        if (screen === "" || Annotate.active)
            return;
        const error = job.start(picture, "edit.png", (path, failed) => edit.exported(path, failed, source, screen));
        if (error !== "" && error !== "busy")
            refused(Media.exportWords(error, "edit"));
    }

    function cancel() {
        job.cancel();
    }

    function exported(path, error, source, screen) {
        if (error !== "") {
            refused(Media.exportWords(error, "edit"));
            return;
        }
        leave();
        const own = Annotate.savedHere(source);
        Qt.callLater(() => Annotate.open(screen, path, "", own, own ? source : ""));
    }
}
