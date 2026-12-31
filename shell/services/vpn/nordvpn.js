// Pure parsers of the nordvpn CLI's output: status, countries, uptime, account, login URL and the error line of a failed command.
.pragma library

// The marker the service's shell wrapper appends with the exit code.
const exitMarker = "isla-exit:";

// The CLI's output as trimmed lines, without ANSI colors, spinner frames
// ("-", "\", "|", "/") and blank lines.
function lines(text) {
    return String(text || "")
        .replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "")
        .split(/[\r\n]+/)
        .map((l) => l.trim())
        .filter((l) => l !== "" && !/^[-\\|/]+$/.test(l));
}

// Splits the wrapper's output into the command's text and its exit code
// (-1 when the marker is missing).
function result(text) {
    const s = String(text || "");
    const at = s.lastIndexOf(exitMarker);
    if (at < 0)
        return {
            out: s,
            code: -1,
        };
    return {
        out: s.slice(0, at),
        code: parseInt(s.slice(at + exitMarker.length), 10),
    };
}

// "Key: value" lines into an object keyed by the lowercase key.
function fields(text) {
    const f = {};
    for (const l of lines(text)) {
        const m = /^([^:]+):\s*(.*)$/.exec(l);
        if (m) f[m[1].trim().toLowerCase()] = m[2].trim();
    }
    return f;
}

// "1 hour 2 minutes 3 seconds" (any subset, singular or plural) in seconds.
function uptime(text) {
    const unit = {
        day: 86400,
        hour: 3600,
        minute: 60,
        second: 1,
    };
    let total = 0;
    const re = /(\d+)\s*(day|hour|minute|second)s?/gi;
    let m;
    while ((m = re.exec(String(text || ""))) !== null) total += Number(m[1]) * unit[m[2].toLowerCase()];
    return total;
}

// The status word as the service's state: "on", "connecting",
// "disconnecting" or "off".
function stateOf(status) {
    const s = String(status || "").toLowerCase();
    if (s.startsWith("connected")) return "on"; // i18n: not text
    if (s.startsWith("connecting") || s.startsWith("reconnecting")) return "connecting"; // i18n: not text
    if (s.startsWith("disconnecting")) return "disconnecting"; // i18n: not text
    return "off"; // i18n: not text
}

// "2.33 MiB received, 345.41 KiB sent" into { received, sent }.
function transfer(text) {
    const s = String(text || "");
    const r = /([\d.,]+\s*[A-Za-z]+)\s+received/i.exec(s);
    const t = /([\d.,]+\s*[A-Za-z]+)\s+sent/i.exec(s);
    return {
        received: r ? r[1] : "",
        sent: t ? t[1] : "",
    };
}

// `nordvpn status` into { state, country, city, server, hostname, ip,
// received, sent, uptime (s) }; the details are "" (0) unless on.
function status(text) {
    const f = fields(text);
    const state = stateOf(f["status"]);
    const on = state === "on";
    const t = on ? transfer(f["transfer"]) : transfer("");
    return {
        state: state,
        country: on ? f["country"] || "" : "",
        city: on ? f["city"] || "" : "",
        server: on ? f["server"] || f["current server"] || "" : "", // i18n: not text
        hostname: on ? f["hostname"] || "" : "",
        ip: on ? f["ip"] || f["your new ip"] || "" : "", // i18n: not text
        received: t.received,
        sent: t.sent,
        uptime: on ? uptime(f["uptime"]) : 0,
    };
}

// A country id ("United_States") as its display name ("United States"),
// joining words in lowercase as status prints them ("Bosnia and
// Herzegovina", "Isle of Man").
function displayName(id) {
    return String(id || "")
        .split("_")
        .map((w, i) => (i > 0 && /^(and|of|the)$/i.test(w) ? w.toLowerCase() : w))
        .join(" ");
}

// `nordvpn countries` (one per line, or comma or tab separated columns)
// into [{ id, name }] sorted by name.
function countries(text) {
    const seen = {};
    const list = [];
    for (const l of lines(text))
        for (const word of l.split(/[\s,]+/)) {
            if (!/^[A-Za-z][A-Za-z_'.()-]*$/.test(word) || seen[word]) continue;
            seen[word] = true;
            list.push({
                id: word,
                name: displayName(word),
            });
        }
    return list.sort((a, b) => a.name.localeCompare(b.name));
}

// Whether the output says the account is logged out.
function notLoggedIn(text) {
    return /not logged in/i.test(String(text || ""));
}

// `nordvpn account`: logged in when it shows the account's details.
function loggedIn(text) {
    return !notLoggedIn(text) && /account information|email address/i.test(String(text || ""));
}

// The browser URL `nordvpn login` prints ("" when none).
function loginUrl(text) {
    const m = /https?:\/\/[^\s<>"']+/.exec(String(text || ""));
    return m ? m[0] : "";
}

// Notices the CLI appends that are never the error itself.
function notice(line) {
    return /new version of nordvpn|update the application/i.test(line);
}

// The last meaningful line of a failed command's output.
function errorLine(text) {
    const ls = lines(text).filter((l) => !notice(l));
    return ls.length ? ls[ls.length - 1] : "";
}
