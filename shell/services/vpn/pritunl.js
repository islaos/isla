// Pure parsers of the pritunl-client CLI's output: profile list JSON, active profile selection, short names and auth log checks.
.pragma library

// Strips an appended user suffix ("Office (Alice)" -> "Office") for tight labels.
function shortName(name) {
    const s = String(name || "").trim();
    const cut = s.replace(/\s*\([^)]*\)\s*$/, "").trim();
    return cut || s;
}

// One entry from `pritunl-client list -j` into a normalized profile object.
function parseProfile(entry) {
    const run = String(entry.run_state || "").toLowerCase();
    const state = entry.connected ? "on" : run === "active" ? "connecting" : "off";
    const ip = String(entry.client_address || "")
        .split("/")[0]
        .trim();
    return {
        id: String(entry.id || ""),
        name: String(entry.name || ""),
        shortName: shortName(entry.name),
        state: state,
        uptime: Number(entry.uptime) || 0,
        server: String(entry.server_address || "").trim(),
        ip: ip,
    };
}

// `pritunl-client list -j` into [{ id, name, shortName, state, uptime, server, ip }].
function profiles(text) {
    const raw = String(text || "").trim();
    if (!raw) return [];
    try {
        const parsed = JSON.parse(raw);
        if (!Array.isArray(parsed)) return [];
        return parsed.filter((e) => e && e.id).map(parseProfile);
    } catch (e) {
        return [];
    }
}

// The connected profile first, else the connecting one, else null.
function active(list) {
    if (!Array.isArray(list)) return null;
    const on = list.find((p) => p.state === "on");
    if (on) return on;
    return list.find((p) => p.state === "connecting") || null;
}

// Whether `pritunl-client logs <id>` ended with an auth challenge (PIN/OTP/password).
function authPrompt(logText) {
    const lines = String(logText || "")
        .split(/[\r\n]+/)
        .map((l) => l.trim())
        .filter((l) => l !== "");
    const tail = lines.slice(-20).join("\n");
    if (!/AUTH_FAILED/i.test(tail)) return "";
    if (/enter\s+pin|otp/i.test(tail)) return "Enter PIN and OTP"; // i18n: not text
    return "Enter password"; // i18n: not text
}

// The last meaningful line of a failed pritunl-client command.
function errorLine(text) {
    const lines = String(text || "")
        .replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "")
        .split(/[\r\n]+/)
        .map((l) => l.trim())
        .filter((l) => l !== "");
    return lines.length ? lines[lines.length - 1] : "";
}
