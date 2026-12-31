// Pure helpers for Quickshell.Bluetooth devices: a device's glyph, the Bluetooth page's two lists, a code split for reading, and which kinds connect once paired.
.pragma library

// Theme.glyph keys by BlueZ icon name: headphones and headsets are the
// earbuds, speakers the wireless speaker; anything else the Bluetooth rune.
function glyphKey(icon) {
    const name = String(icon || "");
    if (/^audio-head(set|phones)/.test(name)) return "earbuds"; // i18n: not text
    if (/^audio-(card|speakers)/.test(name)) return "speakerWireless";
    const kinds = {
        "input-keyboard": "keyboard",
        "input-mouse": "mouse",
        "input-gaming": "controller",
        "input-tablet": "tablet",
        phone: "cellphone",
        computer: "laptop",
    };
    return kinds[name] ?? "bluetooth"; // i18n: not text
}

function isMine(d) {
    return d.paired || d.bonded;
}

function byName(a, b) {
    return a.name.localeCompare(b.name);
}

// My devices: paired ones, the connected first, then by name.
function mine(devices) {
    return devices.filter(isMine).sort((a, b) => b.connected - a.connected || byName(a, b));
}

// Other devices: unpaired ones that say their name, by name.
function others(devices) {
    return devices.filter((d) => !isMine(d) && d.deviceName !== "").sort(byName);
}

// A 6 digit code in two groups of three ("482 913"), anything else as is.
function spaced(code) {
    const text = String(code || "");
    return /^\d{6}$/.test(text) ? text.slice(0, 3) + " " + text.slice(3) : text;
}

// Headphones, speakers, keyboards and mice connect once paired (their
// profiles are what pairing was for); phones and computers only pair.
function connectsWhenPaired(icon) {
    return /^(audio|input)-/.test(String(icon || ""));
}
