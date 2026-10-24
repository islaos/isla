// Reads ddcutil's answers: `detect --brief` into the displays by connector, and `getvcp 10 --brief` into a brightness and its maximum.
.pragma library

// "Display 1" blocks answer DDC/CI; "Invalid display" and "Phantom
// display" blocks do not. Each block names its bus ("/dev/i2c-4") and DRM
// connector ("card1-DP-2"), which Hyprland calls "DP-2".
// -> { "DP-2": { bus: 4, ok: true }, "DP-4": { bus: 6, ok: false } }
function detect(text) {
    const out = {};
    let block = null;
    for (const line of String(text).split("\n")) {
        if (/^\S/.test(line)) {
            block = { ok: /^Display \d+/.test(line), bus: -1, connector: "" };
            continue;
        }
        if (!block)
            continue;
        const bus = /I2C bus:\s*\/dev\/i2c-(\d+)/.exec(line);
        if (bus)
            block.bus = +bus[1];
        const conn = /DRM[_ ]connector:\s*card\d+-(\S+)/.exec(line);
        if (conn) {
            block.connector = conn[1];
            // An invalid display's later lines must not undo a good one
            // on the same connector.
            if (block.bus >= 0 && !(out[conn[1]] && out[conn[1]].ok))
                out[conn[1]] = { bus: block.bus, ok: block.ok };
        }
    }
    return out;
}

// "VCP 10 C 72 100" -> { value: 72, max: 100 }; null for anything else.
function vcp(text) {
    const m = /VCP\s+10\s+C\s+(\d+)\s+(\d+)/.exec(String(text));
    return m && +m[2] > 0 ? { value: +m[1], max: +m[2] } : null;
}
