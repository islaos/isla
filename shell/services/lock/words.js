// The lock screen's words: the line under the password field, the hidden notifications' count.
.pragma library

// Under the field: what PAM said (faillock's lockout, a second prompt,
// fprintd's cue), else the failure, else Caps Lock.
function line(failure, capsLock, message) {
    if (message !== "") return message;
    if (failure === "wrong") return qsTrId("lock.words.thatPasswordDidNotWork");
    if (failure === "error") return qsTrId("lock.words.couldNotCheckThePassword");
    return capsLock ? qsTrId("lock.words.capsLockIsOn") : qsTrId("lock.words.capsLockIsOff");
}

// "danger", "warning" or "faint": the line's colour.
function tone(failure, capsLock, message, messageIsError) {
    if (message !== "") return messageIsError ? "danger" : "faint"; // i18n: not text
    if (failure !== "") return "danger"; // i18n: not text
    return capsLock ? "warning" : "faint"; // i18n: not text
}

// "3 notifications hidden"; empty with none.
function hidden(n) {
    if (n <= 0) return "";
    return qsTrId("lock.words.nNotificationSHidden", n);
}
