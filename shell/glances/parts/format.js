// Time formats the glances share: timer faces, spoken lengths and clock times.
.pragma library

function pad(n) {
    return String(n).padStart(2, "0");
}

// "04:12": timer faces, minutes always two digits (h:mm:ss past an hour).
function mmss(seconds) {
    const s = Math.max(0, Math.round(seconds));
    if (s >= 3600)
        return Math.floor(s / 3600) + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60);
    return pad(Math.floor(s / 60)) + ":" + pad(s % 60);
}

// "5:00": lengths read as speech.
function clock(seconds) {
    const s = Math.max(0, Math.round(Math.abs(seconds)));
    if (s >= 3600)
        return Math.floor(s / 3600) + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60);
    return Math.floor(s / 60) + ":" + pad(s % 60);
}

// A remaining time in ms as the face shows it: whole seconds rounded up.
function face(ms) {
    return mmss(Math.ceil(Math.max(0, ms) / 1000));
}

// "14:00" from a Date.
function hm(date) {
    return date ? pad(date.getHours()) + ":" + pad(date.getMinutes()) : "";
}
