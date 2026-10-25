pragma Singleton

// The clipboard history for the launcher's clipboard mode: cliphist's items under Isla's pins, copy, paste, delete, pin and Clear history, and image previews.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.state
import "clip.js" as Clip

// cliphist keeps the history (user services run `wl-paste --watch
// isla-clip-store`, modules/clipboard.nix: 200 items, copies apps mark as
// passwords skipped, the copy time of each id in `times`). Nothing here
// runs until the clipboard mode opens: refresh() reads the list then,
// once per open. Pins live in Isla's state (ClipPins) and come first.
Singleton {
    id: root

    // The history, newest first, as clip.js parses it; pinned items that
    // were copied again show once, as the pin.
    property var history: []
    property bool loaded: false
    // Image previews decoded so far: history id to file URL.
    property var previews: ({})
    property var decoding: ({})
    // The last `cliphist list` output refresh() parsed: the same again
    // leaves `history` (and the rows built on it) alone.
    property string raw: ""

    readonly property int cap: 200
    readonly property string times: IslaState.stateDir + "/clipboard-times"
    readonly property string previewDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla-clip"

    readonly property var pinned: pins.list.map(p => Object.assign({}, p, {
            key: "p" + p.key,
            pin: p.key,
            id: "",
            pinned: true
        }))
    readonly property var items: {
        const kept = new Set(pins.list.map(p => p.preview));
        return pinned.concat(history.filter(h => !kept.has(h.preview)));
    }

    // The history, then the preview files of items it no longer has (past
    // the 200 cap, or deleted elsewhere) leave the runtime dir.
    function refresh() {
        cmd.run("cliphist -preview-width 300 list 2>/dev/null; printf '\\036\\n'; cat \"$1\" 2>/dev/null", [times], (code, out) => {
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
        cmd.run("dir=$1; shift; for f in \"$dir\"/*; do [ -e \"$f\" ] || continue; n=${f##*/}; case \" $* \" in *\" ${n%%.*} \"*) ;; *) rm -f \"$f\" ;; esac; done", [previewDir].concat(ids));
    }

    // The row's line, "Pinned, 2 min ago", against `now` (ms).
    function line(item, now) {
        return Clip.line(item, now);
    }

    // The item matches every word of the query.
    function matches(item, query) {
        return Clip.matches(item, query);
    }

    // The item's bytes into the clipboard; `then` once wl-copy holds them.
    // A history item is decoded to a file first, so an id cliphist no
    // longer has fails here instead of copying nothing; wl-copy reads it
    // all before it stays behind to serve the selection (its output to
    // /dev/null, or the pipe it holds would keep the command from ending).
    function copy(item, then) {
        const type = item.kind === "image" ? ["--type", "image/" + item.ext] : [];
        if (item.pinned) {
            copyFile(pins.blob(item.pin), type, then);
            return;
        }
        const script = "id=$1; dir=$2; shift 2; umask 077; t=''; mkdir -p \"$dir\" && t=$(mktemp \"$dir/copy.XXXXXX\") && cliphist decode \"$id\" >\"$t\" && wl-copy \"$@\" <\"$t\" >/dev/null 2>&1; r=$?; rm -f \"$t\"; [ $r -eq 0 ]";
        cmd.run(script, [item.id, previewDir].concat(type).map(String), code => {
            if (code === 0 && then)
                then();
        });
    }

    // A file's bytes into the clipboard (a pin, Annotate's PNG), on
    // wl-copy's stdin from the file, in the same queue as every copy;
    // `flags` are wl-copy's (["--type", "image/png"]).
    function copyFile(path, flags, then) {
        cmd.run("f=$1; shift; [ -f \"$f\" ] && wl-copy \"$@\" <\"$f\" >/dev/null 2>&1", [path].concat(flags).map(String), code => {
            if (code === 0 && then)
                then();
        });
    }

    // Copies it, closes the launcher and pastes into the window under it.
    function paste(item) {
        Paste.arm();
        IslaState.closeLauncher();
        copy(item, () => Paste.send());
    }

    // The text goes to wl-copy on stdin, written by the process itself:
    // never in an argv (wl-copy serves an argument from its own argv,
    // which `ps` shows while it holds the clipboard), and of any size.
    // `sensitive` marks it as a secret (x-kde-passwordManagerHint), so the
    // history watcher skips it.
    function copyText(text, then, sensitive) {
        const flags = sensitive ? ["--sensitive"] : [];
        cmd.run("wl-copy --type 'text/plain;charset=utf-8' \"$@\" >/dev/null 2>&1", flags, code => {
            if (code === 0 && then)
                then();
        }, String(text));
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
        cmd.run("printf '%s\\n' \"$1\" | cliphist delete; rm -f \"$2\"/\"$1\".*", [item.id, previewDir]);
    }

    // Clear history: every unpinned item; pins stay.
    function clear() {
        history = [];
        previews = {};
        cmd.run("cliphist wipe; rm -rf \"$1\"", [previewDir]);
    }

    // The Settings app's Clear history (Clipboard and privacy): the
    // history and every pin with its bytes.
    function clearAll() {
        clear();
        pins.clear();
        cmd.run("rm -rf \"$1\"", [pins.blobs]);
    }

    function togglePin(item) {
        if (item.pinned) {
            unpin(item);
            return;
        }
        const key = String(Date.now());
        cmd.run("umask 077; mkdir -p \"$2\" && cliphist decode \"$1\" > \"$2/$3\"", [item.id, pins.blobs, key], code => {
            if (code === 0)
                pins.add({ key: key, kind: item.kind, title: item.title, ext: item.ext, swatch: item.swatch || "", preview: item.preview, at: item.at || Date.now(), pinnedAt: Date.now() });
        });
    }

    function unpin(item) {
        pins.remove(item.pin);
        cmd.run("rm -f \"$1\"", [pins.blob(item.pin)]);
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
        cmd.run("umask 077; mkdir -p \"$2\" && cliphist decode \"$1\" > \"$3.part\" && mv \"$3.part\" \"$3\"", [item.id, previewDir, path], code => {
            delete decoding[item.id];
            if (code === 0)
                previews = Object.assign({}, previews, {
                    [item.id]: "file://" + path
                });
        });
    }

    CommandQueue {
        id: cmd
    }

    ClipPins {
        id: pins

        dir: IslaState.stateDir
    }
}
