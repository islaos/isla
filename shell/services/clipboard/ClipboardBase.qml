// ClipboardBase: the clipboard's data (history, previews, pins, the cliphist command queue) and its three ways into the system clipboard (an item, a file, a text).
import QtQuick
import Quickshell
import qs.services.core
import qs.services.state

Singleton {
    id: root

    // The queue every cliphist and wl-copy command runs in, and the pins.
    readonly property alias cmd: queue
    readonly property alias pins: pinStore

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
    readonly property string previewDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla-clip" // i18n: not text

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
        const script = "id=$1; dir=$2; shift 2; umask 077; t=''; mkdir -p \"$dir\" && t=$(mktemp \"$dir/copy.XXXXXX\") && cliphist decode \"$id\" >\"$t\" && wl-copy \"$@\" <\"$t\" >/dev/null 2>&1; r=$?; rm -f \"$t\"; [ $r -eq 0 ]"; // i18n: not text
        cmd.run(script, [item.id, previewDir].concat(type).map(String), code => {
            if (code === 0 && then)
                then();
        });
    }

    // A file's bytes into the clipboard (a pin, Annotate's PNG), on
    // wl-copy's stdin from the file, in the same queue as every copy;
    // `flags` are wl-copy's (["--type", "image/png"]).
    function copyFile(path, flags, then) {
        cmd.run("f=$1; shift; [ -f \"$f\" ] && wl-copy \"$@\" <\"$f\" >/dev/null 2>&1", [path].concat(flags).map(String), code => { // i18n: not text
            if (code === 0 && then)
                then();
        });
    }

    // The text goes to wl-copy on stdin, written by the process itself:
    // never in an argv (wl-copy serves an argument from its own argv,
    // which `ps` shows while it holds the clipboard), and of any size.
    // `sensitive` marks it as a secret (x-kde-passwordManagerHint), so the
    // history watcher skips it.
    function copyText(text, then, sensitive) {
        const flags = sensitive ? ["--sensitive"] : [];
        cmd.run("wl-copy --type 'text/plain;charset=utf-8' \"$@\" >/dev/null 2>&1", flags, code => { // i18n: not text
            if (code === 0 && then)
                then();
        }, String(text));
    }

    CommandQueue {
        id: queue
    }

    ClipPins {
        id: pinStore

        dir: IslaState.stateDir
    }
}
