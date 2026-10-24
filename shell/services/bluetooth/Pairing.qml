pragma Singleton

// Bluetooth pairing through isla-system's agent: the requests waiting for the user (the oldest is the card on screen), their answers, and the pairings the island starts.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.services.core
import qs.services.island
import qs.services.state
import "bluetooth.js" as Words

// packages/isla-system/PROTOCOL.md, "Bluetooth". A request is {request,
// kind, device, name, code, service, started}; it leaves `requests` the moment it
// is answered or withdrawn, and its code with it: nothing keeps a code or
// a PIN after the answer. The card shows on the monitor that had the focus
// when the first request came. pair() pairs from the helper's connection,
// so BlueZ asks Isla's agent even while another one is the default.
Singleton {
    id: root

    property var requests: []
    readonly property var current: requests.length > 0 ? requests[0] : null
    property string screen: ""
    // Device paths the island is pairing.
    property var pairing: []
    property bool agentRegistered: false
    property bool agentDefault: false
    // The card on screen holds the keyboard and the focus grab (PairingView).
    property bool cardKeyboard: false

    // A pairing the island started ended: ok, or the helper's error code.
    signal paired(string device, bool ok, string error)

    function start() {
        IslaSystem.start();
    }

    function isPairing(path) {
        return pairing.includes(path);
    }

    // Pairs `device` (a BluetoothDevice); once paired, a headset, speaker,
    // keyboard or mouse connects too. Without Isla's agent (the helper
    // stopped, failed or not registered yet) it fails at once: BlueZ would
    // ask another agent, or none.
    function pair(device) {
        const path = device.dbusPath;
        if (isPairing(path))
            return;
        if (!agentRegistered) {
            Qt.callLater(() => paired(path, false, "offline"));
            return;
        }
        pairing = pairing.concat([path]);
        IslaSystem.request("pair", {
            device: path
        }, (ok, error) => {
            pairing = pairing.filter(p => p !== path);
            if (ok && Words.connectsWhenPaired(device.icon))
                device.connect();
            paired(path, ok, ok ? "" : String(error));
        });
    }

    // The user's answer to request `id` (`pin` for the entry kinds).
    function answer(id, accept, pin) {
        drop(id);
        const args = {
            request: id,
            accept: accept === true
        };
        if (accept === true && pin)
            args.pin = pin;
        IslaSystem.request("answer", args, null);
    }

    function drop(id) {
        requests = requests.filter(r => r.request !== id);
    }

    function add(m) {
        if (requests.length === 0)
            screen = IslaState.targetScreen("");
        requests = requests.concat([
            {
                request: m.request,
                kind: m.kind,
                device: m.device,
                name: m.name,
                code: m.code ?? "",
                service: m.service ?? "",
                // The island's own pairing (its pair request) takes the
                // keyboard; one a device started waits for a click.
                started: m.started === true
            }
        ]);
    }

    // The BluetoothDevice of a request's path, null when Quickshell has none.
    function deviceAt(path) {
        const adapter = Bluetooth.defaultAdapter;
        return adapter ? adapter.devices.values.find(d => d.dbusPath === path) ?? null : null;
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "request")
                root.add(m);
            else if (m.event === "withdrawn")
                root.drop(m.request);
            else if (m.event === "agent") {
                root.agentRegistered = m.registered;
                root.agentDefault = m.default;
            }
        }

        function onStopped() {
            root.requests = [];
            root.pairing = [];
            root.agentRegistered = false;
        }
    }

    // The scrim behind the card, on its monitor. A card that holds the
    // keyboard holds the island's focus grab too, and a click on the scrim
    // ends the grab, which declines it; a card that holds neither (a device
    // started it) is declined by the click on the scrim itself. Only one of
    // the two acts, so one click never declines two requests.
    ScrimHold {
        active: root.current !== null
        screen: root.screen
        catches: !root.cardKeyboard
        onClicked: {
            const r = root.current;
            if (r !== null)
                root.answer(r.request, false, "");
        }
    }

    // A last guard behind the helper's own 30 s: a card still up a second
    // later declines itself.
    Timer {
        id: guard

        interval: 31000
        running: root.current !== null
        onTriggered: root.answer(root.current.request, false, "")
    }

    onCurrentChanged: if (current !== null)
        guard.restart()
}
