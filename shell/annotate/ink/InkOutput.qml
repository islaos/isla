// The PNG out of the layer: the sheet (backdrop, pixelated areas and strokes) flattened once by grabToImage at the backdrop's own resolution, then cropped, encoded and written off the GUI thread (InkExport) and handed to Annotate.
import QtQuick
import Isla.Ink
import qs.services.annotate

// Unfrozen, the screen is copied first (InkSnap), the way Freeze would,
// and let go again after a Copy. `kind`: "copy" replaces one file in
// Isla's runtime folder; "done" and "shot" (Capture's) go to the folder
// with a fresh name (a "done" over an image the notification's Edit
// opened replaces that image, atomically: InkExport's temporary file
// renamed into place, and only while it is still the file Annotate
// saved, by its identity), "text" to the OCR's private folder, and for
// those three the island closes as soon as the grab has the image.
// `area` is in layer coordinates (empty: the image, or the whole screen).
Item {
    id: output

    required property Item sheet
    required property InkSnap snap
    // The image annotated, or null for the screen.
    property Image picture: null

    function run(kind, area) {
        if (picture !== null || Annotate.frozen)
            grab(kind, area);
        else
            snap.take(ok => ok ? grab(kind, area) : Annotate.failed("the screen could not be copied", qsTrId("annotate.inkOutput.theScreenCouldNotBe"))); // i18n: not text
    }

    // Pixels per layer unit: the image's, or the copy's from its area,
    // which a rotated monitor's swapped sides leave the same.
    function pixelScale() {
        if (picture !== null)
            return picture.width > 0 ? picture.sourceSize.width / picture.width : 1;
        const area = snap.sourceSize.width * snap.sourceSize.height;
        return area > 0 && sheet.width > 0 ? Math.sqrt(area / (sheet.width * sheet.height)) : 1;
    }

    // The pixels cut out: `area` within the image (or the screen); the
    // whole image keeps its exact size.
    function cut(k, area) {
        const whole = picture !== null ? Qt.rect(picture.x, picture.y, picture.width, picture.height) : Qt.rect(0, 0, sheet.width, sheet.height);
        if (area.width <= 0 || area.height <= 0) {
            if (picture === null)
                return Qt.rect(0, 0, 0, 0);
            return Qt.rect(Math.round(picture.x * k), Math.round(picture.y * k), picture.sourceSize.width, picture.sourceSize.height);
        }
        const x = Math.max(area.x, whole.x), y = Math.max(area.y, whole.y);
        const r = Math.min(area.x + area.width, whole.x + whole.width), b = Math.min(area.y + area.height, whole.y + whole.height);
        return Qt.rect(Math.round(x * k), Math.round(y * k), Math.max(1, Math.round((r - x) * k)), Math.max(1, Math.round((b - y) * k)));
    }

    function pathFor(kind) {
        return kind === "copy" ? Annotate.copyPath() : kind === "text" ? Annotate.textPath() : kind === "done" ? Annotate.donePath() : Annotate.savePath();
    }

    function grab(kind, area) {
        const k = pixelScale();
        const crop = cut(k, area);
        const size = Qt.size(Math.round(sheet.width * k), Math.round(sheet.height * k));
        const replace = kind === "done" && Annotate.replace;
        const expect = replace ? Annotate.identityOf(Annotate.target) : "";
        const ok = sheet.grabToImage(result => {
            if (kind !== "copy")
                Annotate.closing();
            else if (picture === null && !Annotate.frozen)
                snap.drop();
            exporter.kind = kind;
            if (!exporter.write(result.image, crop, [pathFor(kind)], kind === "shot" || (kind === "done" && !replace), expect))
                Qt.callLater(Annotate.failed, "the image was empty", qsTrId("annotate.inkOutput.theImageWasEmpty")); // i18n: not text
        }, size);
        if (!ok)
            Annotate.failed("the drawing could not be grabbed", qsTrId("annotate.inkOutput.theDrawingCouldNotBe")); // i18n: not text
    }

    // Ending the session destroys this layer: never inside the exporter's
    // own signal.
    InkExport {
        id: exporter

        property string kind

        onWritten: (ok, paths, error) => {
            if (!ok)
                Qt.callLater(Annotate.failed, error);
            else if (kind === "copy")
                Annotate.copiedFrom(paths[0]);
            else if (kind === "text")
                Qt.callLater(Annotate.readText, paths[0]);
            else
                Qt.callLater(Annotate.savedTo, paths[0], kind, exporter.identityOf(paths[0]));
        }
    }
}
