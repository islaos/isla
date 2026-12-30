pragma Singleton

// The clipboard history for the launcher's clipboard mode: cliphist's items under Isla's pins, copy, paste, delete, pin and Clear history, and image previews.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.i18n
import qs.services.state
import "clip.js" as Clip

// cliphist keeps the history (user services run `wl-paste --watch
// isla-clip-store`, modules/clipboard.nix: 200 items, copies apps mark as
// passwords skipped, the copy time of each id in `times`). Nothing here
// runs until the clipboard mode opens: refresh() reads the list then,
// once per open. Pins live in Isla's state (ClipPins) and come first.
ClipboardBase {
    id: root

    // The history, then the preview files of items it no longer has (past
    // the 200 cap, or deleted elsewhere) leave the runtime dir.
    function refresh() {
        cmd.run("cliphist -preview-width 300 list 2>/dev/null; printf '\\036\\n'; cat \"$1\" 2>/dev/null", [times], (code, out) => { // i18n: not text
            loaded = true;
            if (out === raw)
                return;
            raw = out;
            history = Clip.parse(out);
            prune();
        });
    }

    function prune() {
        const ids = history.map(h => h.id);
        const kept = {};
        for (const id of ids)
            if (previews[id])
                kept[id] = previews[id];
        previews = kept;
        cmd.run("dir=$1; shift; for f in \"$dir\"/*; do [ -e \"$f\" ] || continue; n=${f##*/}; case \" $* \" in *\" ${n%%.*} \"*) ;; *) rm -f \"$f\" ;; esac; done", [previewDir].concat(ids)); // i18n: not text
    }

    // The row's line, "Pinned, 2 min ago", against `now` (ms).
    function line(item, now) {
        return Clip.line(item, now, I18n.locale);
    }

    function title(item) {
        return Clip.title(item);
    }

    // The item matches every word of the query.
    function matches(item, query) {
        return Clip.matches(item, query);
    }

    // Copies it, closes the launcher and pastes into the window under it.
    function paste(item) {
        Paste.arm();
        IslaState.closeLauncher();
        copy(item, () => Paste.send());
    }

    function pasteText(text) {
        Paste.arm();
        IslaState.closeLauncher();
        copyText(text, () => Paste.send());
    }

    // Delete: a pin is unpinned, a history item leaves cliphist.
    function remove(item) {
        if (item.pinned) {
            unpin(item);
            return;
        }
        history = history.filter(h => h.key !== item.key);
        cmd.run("printf '%s\\n' \"$1\" | cliphist delete; rm -f \"$2\"/\"$1\".*", [item.id, previewDir]); // i18n: not text
    }

    // Clear history: every unpinned item; pins stay.
    function clear() {
        history = [];
        previews = {};
        cmd.run("cliphist wipe; rm -rf \"$1\"", [previewDir]); // i18n: not text
    }

    // The Settings app's Clear history (Clipboard and privacy): the
    // history and every pin with its bytes.
    function clearAll() {
        clear();
        pins.clear();
        cmd.run("rm -rf \"$1\"", [pins.blobs]); // i18n: not text
    }

    function togglePin(item) {
        if (item.pinned) {
            unpin(item);
            return;
        }
        const key = String(Date.now());
        cmd.run("umask 077; mkdir -p \"$2\" && cliphist decode \"$1\" > \"$2/$3\"", [item.id, pins.blobs, key], code => { // i18n: not text
            if (code === 0)
                pins.add({
                    key: key,
                    kind: item.kind,
                    title: item.title,
                    ext: item.ext,
                    swatch: item.swatch || "",
                    preview: item.preview,
                    at: item.at || Date.now(),
                    pinnedAt: Date.now()
                });
        });
    }

    function unpin(item) {
        pins.remove(item.pin);
        cmd.run("rm -f \"$1\"", [pins.blob(item.pin)]); // i18n: not text
    }

    // The image's preview file for its row, "" until it is decoded (a pin's
    // bytes are its preview). Bindings read this; the row asks decode().
    function previewUrl(item) {
        if (item.kind !== "image")
            return "";
        return item.pinned ? "file://" + pins.blob(item.pin) : previews[item.id] || "";
    }

    // Decodes a history image once, in the queue's turn, for its row.
    function decode(item) {
        if (item.kind !== "image" || item.pinned || previews[item.id] || decoding[item.id])
            return;
        decoding[item.id] = true;
        const path = previewDir + "/" + item.id + "." + item.ext;
        cmd.run("umask 077; mkdir -p \"$2\" && cliphist decode \"$1\" > \"$3.part\" && mv \"$3.part\" \"$3\"", [item.id, previewDir, path], code => { // i18n: not text
            delete decoding[item.id];
            if (code === 0)
                previews = Object.assign({}, previews, {
                    [item.id]: "file://" + path
                });
        });
    }
}
