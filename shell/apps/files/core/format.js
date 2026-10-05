// Pure helpers for file paths, URLs, sizes and dates as Files shows them.
.pragma library

function fileUrl(path) {
    return "file://" + path.split("/").map(encodeURIComponent).join("/");
}

// `home` shortened to "~".
function tilde(path, home) {
    if (path === home)
        return "~";
    return path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
}

function baseName(path) {
    const i = path.lastIndexOf("/");
    return i < 0 ? path : path.slice(i + 1) || "/";
}

function parentOf(path) {
    const i = path.lastIndexOf("/");
    return i <= 0 ? "/" : path.slice(0, i);
}

function formatSize(bytes) {
    if (bytes < 1000)
        return bytes + " B";
    const units = ["kB", "MB", "GB", "TB"];
    let value = bytes / 1000;
    let unit = 0;
    while (value >= 1000 && unit < units.length - 1) {
        value /= 1000;
        unit++;
    }
    return (value >= 100 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
}

// "09:14" today, "Yesterday", the weekday this week, "Sep 30" this
// year, "Sep 30 2024" before.
function formatDate(seconds) {
    if (!seconds)
        return "";
    const date = new Date(seconds * 1000);
    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    const t = date.getTime();
    if (t >= startOfToday)
        return Qt.formatTime(date, "hh:mm");
    if (t >= startOfToday - 86400000)
        return "Yesterday";
    if (t >= startOfToday - 6 * 86400000)
        return Qt.formatDate(date, "dddd");
    if (date.getFullYear() === now.getFullYear())
        return Qt.formatDate(date, "MMM d");
    return Qt.formatDate(date, "MMM d yyyy");
}
