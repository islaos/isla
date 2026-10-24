// The Network page's Wi-Fi actions and their state: the open row, its password form or message, the network being joined, and what each attempt ended in.
import QtQuick
import Quickshell.Networking
import qs.services.network

// HANDOFF "Slice 2". A row opens on a click: a saved or open network
// connects at once (the loading bar in the open row); a personal secured
// one shows the password form; an enterprise or WEP one says to set it up
// in More settings. One attempt at a time. It ends when NetworkManager
// says: connected (toast "Connected to {name}", the row leaves for the
// top), or failed: the form again, cleared, with "That password did not
// work for {name}." when the key was the trouble, else what went wrong.
// A first attempt that never connected leaves no profile behind: the row
// forgets it as it closes, so a wrong key is never kept or autoconnected.
// The PSK passes straight to NetworkManager and is never kept or logged;
// the form clears its field on submit.
Item {
    id: wifi

    required property var view
    // Wi-Fi is on: off, any attempt and open row end.
    property bool radioOn: true
    // The open row's network ("" / null none), and whether it shows the form.
    property string openName: ""
    property var openNet: null
    property bool formOpen: false
    property string error: ""
    property bool showPassword: false
    // The open row's network was saved when it opened: until it closes it
    // stays in its group, though a first attempt saves it (NetworkManager
    // keeps a profile that failed).
    property bool wasKnown: false
    property bool detailsOpen: false
    // The attempt: its network, whether it reached Connecting, why it failed.
    property var pending: null
    property bool seen: false
    property int failReason: -1
    readonly property string busyName: pending ? pending.name : ""
    readonly property var keyReasons: [ConnectionFailReason.NoSecrets, ConnectionFailReason.WifiClientFailed, ConnectionFailReason.WifiClientDisconnected, ConnectionFailReason.WifiAuthTimeout]

    // The form's keyboard stops (Enter on them): "field", "eye", "cancel", "connect".
    signal formAction(string key)

    function press(net) {
        if (busyName !== "")
            return;
        if (openName === net.name) {
            close();
            return;
        }
        close();
        openName = net.name;
        openNet = net;
        // A profile an orphaned first attempt left holds an unverified key:
        // the press takes it over and asks for the password again.
        const adopted = Orphans.adopt(net);
        wasKnown = net.known && !adopted;
        formOpen = !wasKnown && Networks.takesPassword(net);
        if (wasKnown || Networks.isOpen(net))
            start(net, null);
        else if (!formOpen)
            error = "Set up " + net.name + " in More settings first.";
    }

    // False keeps the field: 8 to 63 characters, or the 64 hex digit key.
    function submit(net, psk) {
        if (psk.length < 8) {
            error = "Wi-Fi passwords have at least 8 characters.";
            return false;
        }
        if (psk.length > 63 && !/^[0-9a-fA-F]{64}$/.test(psk)) {
            error = "Wi-Fi passwords have at most 63 characters, or 64 hex digits.";
            return false;
        }
        start(net, psk);
        return true;
    }

    // A user's close: the row shuts and the page's keys take the keyboard.
    function close() {
        dropFailedProfile();
        openName = "";
        openNet = null;
        formOpen = false;
        error = "";
        showPassword = false;
        view.keys.forceActiveFocus();
    }

    // The open row's first attempt left a profile that never connected: gone.
    function dropFailedProfile() {
        const net = openNet;
        if (net && !wasKnown && net.known && !net.connected && busyName !== net.name)
            net.forget();
    }

    function start(net, psk) {
        error = "";
        seen = false;
        failReason = -1;
        pending = net;
        view.keys.forceActiveFocus();
        if (psk === null)
            net.connect();
        else
            net.connectWithPsk(psk);
    }

    function settle() {
        const net = pending;
        if (!net)
            return;
        if (net.connected) {
            pending = null;
            close();
            view.toast("Connected to " + net.name);
        } else if (seen && !net.stateChanging) {
            fail(net);
        }
    }

    // Only a key-related reason asks for the password again.
    function fail(net) {
        const keyTrouble = keyReasons.includes(failReason);
        pending = null;
        showPassword = false;
        formOpen = Networks.takesPassword(net) && keyTrouble;
        if (formOpen)
            error = "That password did not work for " + net.name + ".";
        else if (failReason === ConnectionFailReason.WifiNetworkLost)
            error = net.name + " is out of range.";
        else
            error = "Could not connect to " + net.name + ".";
    }

    function forget(net) {
        detailsOpen = false;
        net.forget();
        view.toast("Forgot " + net.name);
    }

    function disconnect(net) {
        detailsOpen = false;
        net.disconnect();
    }

    onRadioOnChanged: if (!radioOn) {
        pending = null;
        close();
    }
    // The page went away: nothing takes the keyboard (the VPN card or the
    // hub may hold it by now). A first attempt still running is forgotten
    // unless it connects (Orphans).
    Component.onDestruction: {
        if (pending && pending === openNet && !wasKnown)
            Orphans.add(pending, seen);
        else
            dropFailedProfile();
    }

    Connections {
        target: wifi.pending

        function onStateChanged() {
            if (wifi.pending.state === ConnectionState.Connecting)
                wifi.seen = true;
            Qt.callLater(wifi.settle);
        }

        function onConnectedChanged() {
            Qt.callLater(wifi.settle);
        }

        function onConnectionFailed(reason) {
            wifi.failReason = reason;
            Qt.callLater(wifi.settle);
        }
    }

    // NetworkManager gives up on its own long before this.
    Timer {
        interval: 45000
        running: wifi.pending !== null
        onTriggered: {
            wifi.failReason = -1;
            wifi.fail(wifi.pending);
        }
    }
}
