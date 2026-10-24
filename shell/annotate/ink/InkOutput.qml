// Copy and Done: the sheet (backdrop and strokes) flattened once by grabToImage at the backdrop's own resolution, then cropped, encoded and written off the GUI thread (InkExport) and handed to Annotate.
import QtQuick
import Isla.Ink
import qs.services.annotate

// Unfrozen, the screen is copied first (InkSnap), the way Freeze would,
// and let go again after a Copy. Done's image goes to Pictures/Screenshots
// with a fresh name and the island closes as soon as the grab has it;
// Copy's replaces one file in Isla's runtime folder.
Item {
    id: output

    required property Item sheet
    required property InkSnap snap
    // The image annotated, or null for the screen.
    property Image picture: null

    function run(done) {
        if (picture !== null || Annotate.frozen)
            grab(done);
        else
            snap.take(ok => ok ? grab(done) : Annotate.failed("the screen could not be copied"));
    }

    // Pixels per layer unit: the image's, or the copy's from its area,
    // which a rotated monitor's swapped sides leave the same.
    function pixelScale() {
        if (picture !== null)
            return picture.width > 0 ? picture.sourceSize.width / picture.width : 1;
        const area = snap.sourceSize.width * snap.sourceSize.height;
        return area > 0 && sheet.width > 0 ? Math.sqrt(area / (sheet.width * sheet.height)) : 1;
    }

    function crop(k) {
        if (picture === null)
            return Qt.rect(0, 0, 0, 0);
        return Qt.rect(Math.round(picture.x * k), Math.round(picture.y * k), picture.sourceSize.width, picture.sourceSize.height);
    }

    function grab(done) {
        const k = pixelScale();
        const area = crop(k);
        const size = Qt.size(Math.round(sheet.width * k), Math.round(sheet.height * k));
        const ok = sheet.grabToImage(result => {
            if (done)
                Annotate.closing();
            else if (picture === null && !Annotate.frozen)
                snap.drop();
            const path = done ? Annotate.savePath() : Annotate.copyPath();
            if (!exporter.write(result.image, area, [path], done))
                Qt.callLater(Annotate.failed, "the image was empty");
        }, size);
        if (!ok)
            Annotate.failed("the drawing could not be grabbed");
    }

    // Ending the session destroys this layer: never inside the exporter's
    // own signal.
    InkExport {
        id: exporter

        onWritten: (ok, paths, error) => {
            if (!ok)
                Qt.callLater(Annotate.failed, error);
            else if (Annotate.phase === "closing")
                Qt.callLater(Annotate.savedTo, paths[0]);
            else
                Annotate.copiedFrom(paths[0]);
        }
    }
}
