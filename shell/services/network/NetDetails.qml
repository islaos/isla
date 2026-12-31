// One look at a connected device's details through nmcli: its IPv4 address, gateway, DNS servers, link speed and Wi-Fi band, read when asked and never on a timer.
import QtQuick
import Quickshell.Io

// Quickshell.Networking has no IP config or bit rate, so the details grid
// reads them from nmcli (which takes the system bus from the environment,
// so the sandbox's fake answers there): `device show`, then the access
// point in use from `device wifi list` for the band. Each call is argv
// only and capped at 5 s. refresh() runs one look; a refresh while one
// runs queues a single rerun. The fields stay "" until the answer, and
// keep the last one until the next.
Process {
    id: query

    property string device
    property string address
    property string gateway
    property string dns
    property string speed
    property string band
    property bool again: false
    // "show", then "band"; a step moves on once its output ended and the
    // process exited, in either order.
    property string step: ""
    property string output
    property bool ended: false
    property bool exitedDone: false

    function refresh() {
        if (device === "")
            return;
        // A step whose process never started (or already exited) does not
        // block a new look.
        if (running) {
            again = true;
            return;
        }
        run("show", ["device", "show", device]);
    }

    function run(next, args) {
        step = next;
        ended = false;
        exitedDone = false;
        command = ["timeout", "5", "nmcli", "-t", "-f", next === "show" ? "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,CAPABILITIES.SPEED" : "IN-USE,FREQ"].concat(args); // i18n: not text
        running = true;
    }

    // "IP4.DNS[1]:1.1.1.1" lines.
    function parseShow(text) {
        const f = fields(text);
        address = (f["IP4.ADDRESS"] ?? [""])[0].replace(/\/\d+$/, ""); // i18n: not text
        gateway = (f["IP4.GATEWAY"] ?? [""])[0]; // i18n: not text
        dns = (f["IP4.DNS"] ?? []).filter(v => v !== "").join(", "); // i18n: not text
        speed = (f["CAPABILITIES.SPEED"] ?? [""]).filter(v => /^\d/.test(v))[0] ?? ""; // i18n: not text
    }

    // "*:5180 MHz" for the access point in use.
    function parseBand(text) {
        const inUse = text.split("\n").find(l => l.startsWith("*:")) ?? "";
        const mhz = parseInt(inUse.slice(2));
        band = !(mhz > 0) ? "" : mhz < 3000 ? "2.4 GHz" : mhz < 5925 ? "5 GHz" : "6 GHz"; // i18n: not text
    }

    // nmcli's terse "KEY[n]:value" lines as KEY -> [values].
    function fields(text) {
        const out = {};
        for (const line of text.split("\n")) {
            const at = line.indexOf(":");
            if (at < 0)
                continue;
            const k = line.slice(0, at).replace(/\[\d+\]$/, "");
            (out[k] = out[k] ?? []).push(line.slice(at + 1).trim());
        }
        return out;
    }

    function advance() {
        if (step === "" || !ended || !exitedDone)
            return;
        if (step === "show") {
            parseShow(output);
            run("band", ["device", "wifi", "list", "ifname", device, "--rescan", "no"]);
            return;
        }
        parseBand(output);
        step = "";
        if (again) {
            again = false;
            refresh();
        }
    }

    onExited: {
        exitedDone = true;
        Qt.callLater(advance);
    }

    stdout: StdioCollector {
        onStreamFinished: {
            query.output = text;
            query.ended = true;
            Qt.callLater(query.advance);
        }
    }
}
