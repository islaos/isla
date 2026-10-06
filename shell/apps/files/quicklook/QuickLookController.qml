// Quick Look's state for the shown entry: its default app, its text and its meta line.
import QtQuick
import qs.apps.files
import qs.services.demo
import "preview-labels.js" as Labels

QtObject {
    id: controller

    // The entry the body shows; set when it loads, so a body never sees the
    // next file before it is replaced.
    property var current: null
    // Extra meta the body learns (pages, duration).
    property string detail: ""
    // The default app's name for the Open button.
    property string appName: ""
    // readText's answer for `current`.
    property var text: Labels.textAnswer("", "")
    // Demo mode: `current` lives outside ~/Demo, so its name and preview blur.
    readonly property bool veiled: current !== null && !Demo.reveals(current.origin || current.path)

    // Starts over for `entry`: fresh meta, its default app and, for text,
    // its contents.
    function reload(entry) {
        current = entry;
        detail = "";
        appName = "";
        if (current === null)
            return;
        if (!current.dir)
            fetchApp(current.path);
        if (Labels.viewKind(current) === "text")
            fetchText(current.path);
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
            }, result) : Labels.textAnswer(path, String(result));
        });
    }

    function openDefault() {
        if (current)
            Files.request("open", {
                "paths": [current.path]
            });
    }

    // The body that previews `e`: folder, image, pdf, media, text or other.
    function viewKind(e) {
        return Labels.viewKind(e);
    }

    function meta(e) {
        return e ? Labels.meta(e, detail, e.dir ? "" : Files.formatSize(e.size), Files.formatDate(e.mtime)) : "";
    }

    function showDuration(ms) {
        detail = Labels.duration(ms);
    }
}
