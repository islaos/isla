// What an ended switch run means for the card: its result word and the words for an activation that never ran.
.pragma library

// The words a run's error can be, kept in English: said() puts them in the interface's language.
const NOT_AUTHORIZED = QT_TR_NOOP("Not authorized, or pkexec is not available. Nothing was switched.");
const REFUSED = QT_TR_NOOP("The activation refused the new system. Nothing was switched.");
const NOT_STARTED = QT_TR_NOOP("The switch could not start.");

// An error for the card: ours translated, another tool's as it is.
function said(error) {
    return [NOT_AUTHORIZED, REFUSED, NOT_STARTED].includes(error) ? qsTr(error) : error;
}

// 0 switched, 4 switched with failed services, 126 the password dismissed.
function resultOf(r) {
    if (r.cancelled)
        return "cancelled"; // i18n: not text
    if (r.code === 126)
        return "dismissed"; // i18n: not text
    return r.code === 0 ? "done" : r.code === 4 ? "units" : "failed"; // i18n: not text
}

// The run's own error, else update-sys's words for 127 (not authorized or
// no pkexec) and 2 (refused); "" when it has none.
function errorOf(r) {
    if (r.error)
        return r.error;
    if (r.code === 127)
        return NOT_AUTHORIZED;
    if (r.code === 2)
        return REFUSED;
    return "";
}
