// Pure helpers for PipeWire nodes: a device's name, glyph and line under it, an app stream's name and icon labels.
.pragma library

function prop(node, key) {
    const p = node && node.properties;
    return p && p[key] !== undefined ? String(p[key]) : "";
}

// "Studio speakers": the description WirePlumber gives a device, else its
// nickname or node name.
function deviceName(node) {
    if (!node) return "";
    return node.description || node.nickname || node.name;
}

function words(node) {
    return [node.name, deviceName(node), prop(node, "device.form-factor"), prop(node, "device.profile.name")]
        .join(" ")
        .toLowerCase();
}

// Theme.glyph keys: earbuds for headsets and headphones, monitor for HDMI
// and DisplayPort, a wireless speaker for other Bluetooth outputs, else
// the speaker; inputs are microphones.
function deviceGlyph(node, input) {
    if (input) return "microphone"; // i18n: not text
    const w = words(node);
    if (/head(set|phone)|buds|hands-free/.test(w)) return "earbuds"; // i18n: not text
    if (/hdmi|displayport|\bdp\b/.test(w)) return "monitor"; // i18n: not text
    if (prop(node, "device.api") === "bluez5") return "speakerWireless";
    return "speaker"; // i18n: not text
}

// The line under a device's name: its port and bus ("Line out, onboard
// audio", "USB", "Bluetooth"), or "Virtual device" for a null sink.
function deviceDetail(node, input) {
    if (!node) return "";
    if (prop(node, "factory.name") === "support.null-audio-sink") return qsTrId("audio.audio.virtualDevice");
    if (prop(node, "device.api") === "bluez5") return "Bluetooth"; // i18n: not text
    const w = words(node);
    const bus = prop(node, "device.bus");
    const port = /hdmi/.test(w)
        ? "HDMI" // i18n: not text
        : /analog/.test(w)
          ? input
              ? qsTrId("audio.audio.lineIn")
              : qsTrId("audio.audio.lineOut")
          : ""; // i18n: not text
    const where = bus === "usb" ? "USB" : bus === "pci" ? qsTrId("audio.audio.onboardAudio") : ""; // i18n: not text
    return [port, where].filter((s) => s !== "").join(", ");
}

// An app stream's name as the mixer shows it.
function appName(node) {
    return prop(node, "application.name") || prop(node, "media.name") || deviceName(node);
}

// Labels AppIcons matches against the Isla icon theme, best first.
function appLabels(node) {
    return [
        prop(node, "application.name"),
        prop(node, "application.process.binary"),
        prop(node, "application.id"),
        prop(node, "application.icon-name"),
    ];
}
