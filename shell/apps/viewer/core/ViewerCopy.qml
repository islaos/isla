// Isla Viewer's Copy: a picture as the sandboxed player's PNG of it, never the file's own bytes; a video as the file, so it pastes as an attachment.
import QtQuick
import qs.apps.files
import qs.services.clipboard
import "../media.js" as Media

// The clipboard history decodes what it stores in the island, so a
// picture goes there only as pixels the player decoded and Isla encoded:
// ViewerExport writes $XDG_RUNTIME_DIR/isla/viewer/copy.png, and that file
// is copied as image/png. A picture not shown yet, over the export caps
// or with no runtime folder copies nothing: `done(words)` carries why for
// the toast, or "Copied". A video goes as a URI list through Isla Files.
// `cancel()` drops an export still on its way.
QtObject {
    id: copier

    readonly property ViewerExport job: ViewerExport {}

    signal done(string words)

    function copy(picture, path, video) {
        if (video) {
            Files.request("clipboard", {
                "paths": [path],
                "cut": false
            }, ok => {
                if (ok)
                    copier.done(qsTrId("viewer.viewerCopy.copied"));
            });
            return;
        }
        const error = job.start(picture, "copy.png", (png, failed) => {
            if (failed !== "")
                copier.done(Media.exportWords(failed, "copy"));
            else
                Clipboard.copyFile(png, ["--type", "image/png"], () => copier.done(qsTrId("viewer.viewerCopy.copied")));
        });
        if (error !== "" && error !== "busy")
            done(Media.exportWords(error, "copy"));
    }

    function cancel() {
        job.cancel();
    }
}
