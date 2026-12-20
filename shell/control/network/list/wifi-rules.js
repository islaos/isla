// The Network page's Wi-Fi wording: why a typed password is refused, and what a failed attempt says.
.pragma library

// "" when the key can go to NetworkManager: 8 to 63 characters, or the 64 hex digit key.
function pskError(psk) {
    if (psk.length < 8)
        return "Wi-Fi passwords have at least 8 characters.";
    if (psk.length > 63 && !/^[0-9a-fA-F]{64}$/.test(psk))
        return "Wi-Fi passwords have at most 63 characters, or 64 hex digits.";
    return "";
}

// The line under a failed attempt: the key was the trouble (the form opens again), the network left, or any other reason.
function failLine(net, formOpen, lost) {
    if (formOpen)
        return "That password did not work for " + net.name + ".";
    return lost ? net.name + " is out of range." : "Could not connect to " + net.name + ".";
}
