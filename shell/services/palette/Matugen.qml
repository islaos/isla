// Runs matugen on an image for a Material You scheme: both modes' colors and its base16 set, as parsed JSON.
import QtQuick
import Quickshell
import Quickshell.Io

// One run per image and scheme (about 0.2 s): both modes come out of it,
// so a light and dark switch never runs it again. Only while `active`.
Scope {
    id: gen

    property bool active: false
    // The image's path, "" for none.
    property string image
    // "tonal-spot", "vibrant" or "monochrome".
    property string scheme: "tonal-spot"
    // matugen's JSON for the last run, null while there is none or it
    // failed.
    property var json: null
    // "" or why the last run failed.
    property string problem: ""
    readonly property bool loading: run.running
    // matugen from PATH (the Home Manager option puts it there), or
    // ISLA_MATUGEN (the sandbox, which runs with the service's PATH).
    readonly property string bin: Quickshell.env("ISLA_MATUGEN") || "matugen" // i18n: not text

    readonly property string key: active && image !== "" ? image + "\n" + scheme : ""
    // The key the last finished run was for, and the running one's.
    property string done: ""
    property string pending: ""

    onKeyChanged: start()

    // A change during a run waits for it: its exit starts the next.
    function start() {
        if (key === "" || key === done || run.running)
            return;
        pending = key;
        run.command = [gen.bin, "image", image, "--dry-run", "--json", "hex", "--prefer", "saturation", "-t", "scheme-" + scheme];
        run.running = true;
    }

    Process {
        id: run

        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            gen.done = gen.pending;
            if (code !== 0) {
                // The last palette stays written; the page says why.
                gen.json = null;
                gen.problem = "matugen could not read this image"; // i18n: not text
                console.warn("isla palette: matugen:", err.text.trim().split("\n")[0] || code); // i18n: not text
            } else {
                try {
                    gen.json = JSON.parse(out.text);
                    gen.problem = "";
                } catch (e) {
                    gen.json = null;
                    gen.problem = "matugen gave no colors"; // i18n: not text
                }
            }
            gen.start();
        }
    }
}
