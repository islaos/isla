// Isla Viewer's export of the picture shown, for Copy and Edit: the sandboxed player decodes it again at its own size with its alpha into a PNG in Isla's runtime folder, never the file's own bytes.
import QtQuick
import Quickshell

// `start(picture, name, done)` runs ViewImage.exportPng once into
// $XDG_RUNTIME_DIR/isla/viewer/<name> (one file, written over each time)
// and returns "" once it runs, else why not: the picture's own error when
// the player refused it (`too-large`, `damaged`, `not-image`, ...: the
// well shows the same), `not-ready` (still loading), `too-large` (over the
// export caps: never shrunk), `no-runtime` (no XDG_RUNTIME_DIR), `busy` or
// `failed`. Started, it calls done(path, error) once, `error` "" on
// success or ViewImage's (`too-large`, `damaged`, `crashed`, `timeout`,
// `unavailable`, `write`).
// `cancel()` drops an export still on its way; done is then never called.
QtObject {
    id: job

    // The export on its way: {picture, path, handler, done}.
    property var pending: null

    function start(picture, name, done) {
        if (pending !== null)
            return "busy"; // i18n: not text
        if (!picture)
            return "not-ready";
        if (picture.status === "error")
            return picture.error || "failed"; // i18n: not text
        if (picture.status !== "ready")
            return "not-ready";
        if (!picture.exportable)
            return "too-large";
        const dir = Quickshell.env("XDG_RUNTIME_DIR"); // i18n: not text
        if (!dir)
            return "no-runtime";
        const handler = (path, ok, error) => job.exported(path, ok, error);
        pending = {
            "picture": picture,
            "path": dir + "/isla/viewer/" + name,
            "handler": handler,
            "done": done
        };
        picture.exported.connect(handler);
        if (picture.exportPng(pending.path))
            return "";
        cancel();
        return picture.exportable ? "failed" : "too-large"; // i18n: not text
    }

    function cancel() {
        const p = pending;
        if (p === null)
            return;
        pending = null;
        if (p.picture)
            p.picture.exported.disconnect(p.handler);
    }

    function exported(path, ok, error) {
        const p = pending;
        if (p === null || path !== p.path)
            return;
        cancel();
        p.done(path, ok ? "" : (error || "failed"));
    }
}
