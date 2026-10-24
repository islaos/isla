// The lock screen's words: the line under the password field, the hidden notifications' count and the field's placeholder.
.pragma library

// Under the field: what PAM said (faillock's lockout, a second prompt,
// fprintd's cue), else the failure, else Caps Lock.
function line(failure, capsLock, message) {
    if (message !== "")
        return message;
    if (failure === "wrong")
        return "That password did not work. Try again.";
    if (failure === "error")
        return "Could not check the password. Try again.";
    return capsLock ? "Caps Lock is on" : "Caps Lock is off";
}

// "danger", "warning" or "faint": the line's colour.
function tone(failure, capsLock, message, messageIsError) {
    if (message !== "")
        return messageIsError ? "danger" : "faint";
    if (failure !== "")
        return "danger";
    return capsLock ? "warning" : "faint";
}

// "3 notifications hidden"; empty with none.
function hidden(n) {
    if (n <= 0)
        return "";
    return n + (n === 1 ? " notification hidden" : " notifications hidden");
}

function placeholder(busy) {
    return busy ? "Unlocking" : "Password";
}
