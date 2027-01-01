pragma Singleton
pragma ComponentBehavior: Bound

// Logitech mice and headsets and Keychron keyboards over isla-system: watched from its first use, one Peripheral per device found.
import QtQuick
import Quickshell
import qs.services.core

// packages/isla-system/PROTOCOL.md, "Peripherals". The helper sends every
// device at once and again on each change; it sleeps in between. A device
// that leaves the list leaves `devices`; one asleep stays, `online` false,
// with its last values. No access to the hidraw nodes, or no such device,
// is an empty list: nothing about devices shows then.
Singleton {
    id: root

    // Device id -> the device as the helper last sent it.
    property var readings: ({})
    readonly property var devices: list.instances
    readonly property var mice: devices.filter(d => d.kind === "mouse")
    readonly property var headsets: devices.filter(d => d.kind === "headset")
    readonly property var keyboards: devices.filter(d => d.kind === "keyboard")
    // The one its page shows: the first awake, else the first.
    readonly property var mouse: first(mice)
    readonly property var headset: first(headsets)
    readonly property var keyboard: first(keyboards)

    property bool watching: false

    function first(of) {
        return of.find(d => d.online) ?? of[0] ?? null;
    }

    function device(id) {
        return devices.find(d => d.deviceId === id) ?? null;
    }

    function start() {
        if (watching)
            return;
        watching = true;
        IslaSystem.request("peripheralsWatch", {
            on: true
        }, null);
    }

    function take(found) {
        const next = {};
        for (const device of found)
            next[device.id] = device;
        readings = next;
    }

    Component.onCompleted: start()

    Variants {
        id: list

        // Ids, so a device keeps its object while its values change.
        model: Object.keys(root.readings)

        delegate: Peripheral {
            required property string modelData

            deviceId: modelData
            reading: root.readings[modelData] ?? null
        }
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "peripherals")
                root.take(m.devices ?? []);
        }

        // A restarted helper watches nothing: ask again (CoreProcess
        // queues the request until it is back).
        function onStopped() {
            if (!root.watching)
                return;
            root.watching = false;
            Qt.callLater(root.start);
        }
    }
}
