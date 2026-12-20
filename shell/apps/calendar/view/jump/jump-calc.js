// The "Go to" parser's date arithmetic and its "in 3 days" wording.
.pragma library

function addDays(d, n) {
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
}

function addMonths(d, n) {
    const last = new Date(d.getFullYear(), d.getMonth() + n + 1, 0).getDate();
    return new Date(d.getFullYear(), d.getMonth() + n, Math.min(d.getDate(), last));
}

function valid(y, m, d) {
    const x = new Date(y, m, d);
    return x.getMonth() === ((m % 12) + 12) % 12 && x.getDate() === d ? x : null;
}

// "today", "tomorrow", "in 3 days", "2 days ago".
function rel(date, today) {
    const n = Math.round((date - today) / 86400000);
    if (n === 0)
        return "today";
    if (n === 1)
        return "tomorrow";
    if (n === -1)
        return "yesterday";
    return n > 0 ? "in " + n + " days" : -n + " days ago";
}

function plural(n, unit) {
    const one = unit.replace(/s$/, "");
    return n + " " + (n === 1 ? one : one + "s");
}
