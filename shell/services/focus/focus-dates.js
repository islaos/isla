// Focus dates: "YYYY-MM-DD" parsing, formatting, shifting and typed-day reading for time off.
.pragma library

const dateRe = /^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$/;

// A local Date as "YYYY-MM-DD", the form `offUntil` keeps.
function isoDate(d) {
    const pad = n => String(n).padStart(2, "0");
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
}

// "YYYY-MM-DD" as a local Date at noon (DST-safe for day steps), or null.
function parseDate(iso) {
    if (!dateRe.test(String(iso)))
        return null;
    const d = new Date(+iso.slice(0, 4), +iso.slice(5, 7) - 1, +iso.slice(8, 10), 12);
    return isoDate(d) === iso ? d : null;
}

function today() {
    return isoDate(new Date());
}

// `iso` moved `days` days, or "" when it is not a date.
function shiftDate(iso, days) {
    const d = parseDate(iso);
    if (d === null)
        return "";
    d.setDate(d.getDate() + days);
    return isoDate(d);
}

// A typed day as "YYYY-MM-DD": that form, or "DD/MM" or "DD/MM/YYYY"
// (a "DD/MM" already past this year is next year's); "" otherwise.
function typedDate(text) {
    const t = String(text ?? "").trim();
    if (parseDate(t) !== null)
        return t;
    const m = /^([0-9]{1,2})\/([0-9]{1,2})(?:\/([0-9]{4}))?$/.exec(t);
    if (!m)
        return "";
    const pad = n => String(n).padStart(2, "0");
    let iso = (m[3] ?? new Date().getFullYear()) + "-" + pad(m[2]) + "-" + pad(m[1]);
    if (parseDate(iso) === null)
        return "";
    if (!m[3] && iso < today())
        iso = String(+iso.slice(0, 4) + 1) + iso.slice(4);
    return parseDate(iso) !== null ? iso : "";
}
