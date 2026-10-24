// Dev IPC for Bluetooth (isladevbt): pairing a device as the page's row does, and the pairing requests and agent as JSON, never their codes.
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io
import qs.services.bluetooth
import qs.services.core

// For scene scripts against the system fakes (--with-system-fakes):
//   pair(name)   pairs the device with that name through isla-system, as a
//                click on its Other devices row does ("ok", "no device")
//   state()      {"agent", "discoverable": {holding, active}, "scanning",
//                "pairing": [paths], "requests": [{request,
//                kind, name, screen}]}: no code ever leaves the island
//   answer(yes)  answers the card on screen, "1" accept, "0" decline
//                ("ok", "none"); entry kinds need the card's own field
//   agent(on)    "1" makes Isla's agent BlueZ's default (so a device's own
//                requests reach it), "0" gives the default back ("ok")
//   ghost()      a stand-in ControlView open on the Bluetooth page holds
//                the adapter discoverable, then is destroyed and released
//                as a ControlView is when its monitor goes (destroy() is
//                deferred: state() then shows the count); answers "held N"
IpcHandler {
    target: "isladevbt"

    function pair(name: string): string {
        const adapter = Bluetooth.defaultAdapter;
        const d = adapter ? adapter.devices.values.find(x => x.name === name) : null;
        if (!d)
            return "no device";
        Pairing.pair(d);
        return "ok";
    }

    function agent(on: string): string {
        IslaSystem.request("agent", {
            default: on === "1"
        }, null);
        return "ok";
    }

    function ghost(): string {
        const view = ghostView.createObject(null);
        Discoverable.hold(view);
        const held = Discoverable.holding.length;
        view.destroy();
        return "held " + held;
    }

    property Component ghostView: Component {
        QtObject {
            property bool wanted: true
            property string page: "bluetooth"

            Component.onDestruction: Discoverable.release(this)
        }
    }

    function state(): string {
        return JSON.stringify({
            agent: {
                registered: Pairing.agentRegistered,
                default: Pairing.agentDefault
            },
            discoverable: {
                holding: Discoverable.holding.length,
                active: Discoverable.active
            },
            scanning: Scan.scanning,
            cardKeyboard: Pairing.cardKeyboard,
            pairing: Pairing.pairing,
            requests: Pairing.requests.map(r => ({
                        request: r.request,
                        kind: r.kind,
                        name: r.name,
                        screen: Pairing.screen
                    }))
        });
    }

    function answer(yes: string): string {
        const r = Pairing.current;
        if (!r || r.kind === "pinCode" || r.kind === "passkey")
            return "none";
        Pairing.answer(r.request, yes === "1", "");
        return "ok";
    }
}
