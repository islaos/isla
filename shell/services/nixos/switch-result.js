// What an ended switch run means for the card: its result word and the words for an activation that never ran.
.pragma library

// 0 switched, 4 switched with failed services, 126 the password dismissed.
function resultOf(r) {
    if (r.cancelled)
        return "cancelled";
    if (r.code === 126)
        return "dismissed";
    return r.code === 0 ? "done" : r.code === 4 ? "units" : "failed";
}

// The run's own error, else update-sys's words for 127 (not authorized or
// no pkexec) and 2 (refused); "" when it has none.
function errorOf(r) {
    if (r.error)
        return r.error;
    if (r.code === 127)
        return "Not authorized, or pkexec is not available. Nothing was switched.";
    if (r.code === 2)
        return "The activation refused the new system. Nothing was switched.";
    return "";
}
