// The Network page's Wi-Fi wording: why a typed password is refused, and what a failed attempt says.
.pragma library

// "" when the key can go to NetworkManager: 8 to 63 characters, or the 64 hex digit key.
function pskError(psk) {
    if (psk.length < 8) return qsTrId("control.wifiRules.wiFiPasswordsHaveAt");
    if (psk.length > 63 && !/^[0-9a-fA-F]{64}$/.test(psk)) return qsTrId("control.wifiRules.wiFiPasswordsHaveAtMost");
    return "";
}

// The line under a failed attempt: the key was the trouble (the form opens again), the network left, or any other reason.
function failLine(net, formOpen, lost) {
    if (formOpen) return qsTrId("control.wifiRules.thatPasswordDidNotWork").arg(net.name);
    return lost
        ? qsTrId("control.wifiRules.isOutOfRange").arg(net.name)
        : qsTrId("control.wifiRules.couldNotConnectTo").arg(net.name);
}
