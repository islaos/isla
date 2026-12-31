// Quick Look's state for the shown entry: where its body reads it, its default app, its text and its meta line.
import QtQuick
import qs.apps.files
import qs.apps.viewer
import qs.services.state
import qs.services.demo
import "preview-labels.js" as Labels
import "../cloud/drive-paths.js" as DrivePaths

QtObject {
    id: controller

    // The entry the body shows; set when it loads, so a body never sees the
    // next file before it is replaced.
    property var current: null
    // Extra meta the body learns (pages, duration).
    property var detail: "" // the meta line's words, or a PDF's page count
    // The default app's name for the Open button.
    property string appName: ""
    // readText's answer for `current`.
    property var text: Labels.textAnswer("", "")
    // The file the sandboxed player reads, as a path ("" while there is none).
    readonly property string mediaPath: source.startsWith("file://") ? decodeURIComponent(source.slice(7)) : ""
    // Where the body reads `current`: its file:// URL; in Drive the file://
    // URL of its copy in memory (pictures, video and PDFs). "" while asked,
    // or for a Drive file read otherwise.
    property string source: ""
    // Asking the core for a Drive file's `source`.
    property bool waiting: false
    // Why a Drive file's `source` could not be had, in words.
    property string failure: ""
    // A Drive file: it streams or is copied, and no app opens it.
    readonly property bool onDrive: current !== null && DrivePaths.isDrive(current.path)
    // Demo mode: `current` lives outside ~/Demo, so its name and preview blur.
    readonly property bool veiled: current !== null && !Demo.reveals(current.origin || current.path)

    // `source` arrived for a Drive file, or `failure` did.
    signal resolved

    // Starts over for `entry`: fresh meta, its source, its default app and,
    // for text, its contents.
    function reload(entry) {
        current = entry;
        detail = "";
        appName = "";
        source = "";
        failure = "";
        waiting = false;
        if (current === null)
            return;
        const kind = Labels.viewKind(current);
        if (onDrive)
            fetchSource(current.path, kind);
        else
            source = Files.fileUrl(current.path);
        if (!current.dir && !onDrive)
            fetchApp(current.path);
        if (kind === "text")
            fetchText(current.path);
    }

    // The sandboxed player and the PDF view read files, never a stream: a
    // Drive picture, video or PDF is copied into memory first (driveFetch,
    // at most 64 MB).
    function fetchSource(path, kind) {
        if (kind !== "pdf" && kind !== "image" && kind !== "media")
            return;
        const cmd = "driveFetch";
        waiting = true;
        Files.request(cmd, {
            "path": path
        }, (ok, result) => {
            if (!controller.current || controller.current.path !== path)
                return;
            controller.waiting = false;
            if (!ok)
                controller.failure = controller.driveWords(result);
            else
                controller.source = Files.fileUrl(result.path);
            controller.resolved();
        });
    }

    function driveWords(error) {
        return Labels.driveFailure(String(error), Files.drive.labelOf(DrivePaths.remoteOf(current.path)));
    }

    function fetchApp(path) {
        Files.request("apps", {
            "path": path
        }, (ok, result) => {
            if (!ok || !controller.current || controller.current.path !== path)
                return;
            const app = result.apps.find(a => a.default);
            controller.appName = app ? app.name : "";
        });
    }

    function fetchText(path) {
        text = Labels.textAnswer("", "");
        Files.request("readText", {
            "path": path,
            "max": 262144
        }, (ok, result) => {
            if (!controller.current || controller.current.path !== path)
                return;
            controller.text = ok ? Object.assign({
                "path": path,
                "error": ""
            }, result) : Labels.textAnswer(path, controller.onDrive ? controller.driveWords(result) : String(result));
        });
    }

    // No app opens a Drive file.
    function openDefault() {
        if (current && !onDrive && Viewer.open(current.path, IslaState.filesScreen, true) !== "opened")
            Files.request("open", {
                "paths": [current.path]
            });
    }

    // The body that previews `e`: folder, image, pdf, media, text or other.
    function viewKind(e) {
        return Labels.viewKind(e);
    }

    // The glyph card's note: why a Drive file has no source, else that its
    // kind has no preview (folders say nothing).
    function cardNote() {
        if (failure !== "")
            return failure;
        return current && !current.dir ? qsTrId("files.quickLookController.noPreviewForThisKind") : "";
    }

    // Google's own documents have no size to show.
    function meta(e) {
        return e ? Labels.meta(e, detail, e.dir || Labels.isGoogleDocument(e) ? "" : Files.formatSize(e.size), Files.formatDate(e.mtime)) : "";
    }

    function showDuration(ms) {
        detail = Labels.duration(ms);
    }
}
