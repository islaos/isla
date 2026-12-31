// One nordvpn CLI command at a time, its output (stderr folded in) and exit code delivered together.
import QtQuick
import Quickshell.Io
import "nordvpn.js" as Nord

// The command runs through `sh -c` with the exit code appended to its
// output (Nord.result), so a single StdioCollector has both. `running`
// already reads false when `done` fires.
Process {
    id: proc

    // The CLI to run ("nordvpn", or the sandbox's fake).
    required property string cli

    signal done(string out, int code)

    // Starts `cli args...`; callers check `running` first.
    function start(args) {
        command = ["sh", "-c", "\"$0\" \"$@\" 2>&1; echo \"isla-exit:$?\"", cli].concat(args); // i18n: not text
        running = true;
    }

    stdout: StdioCollector {
        onStreamFinished: {
            const r = Nord.result(text);
            proc.done(r.out, r.code);
        }
    }
}
