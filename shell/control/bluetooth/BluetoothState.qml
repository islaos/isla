// The Bluetooth page's actions and their state: the open device row, the scan and the adapter's discoverable (held by services/bluetooth), and the pairing, connect and forget toasts.
import QtQuick
import qs.services.bluetooth
import "../../services/bluetooth/names.js" as Names

// HANDOFF "Slice 3". While its Control center is open on this page and
// the adapter is on, the adapter is discoverable ("Visible as ..."), and
// the value it had comes back as the last page leaves (Discoverable). Scan
// starts a discovery that lasts 30 s at most and survives the pairing card
// (Scan). Pairing goes through Pairing (isla-system); before its agent is
// registered a pairing fails at once with the toast.
Item {
    id: bt

    required property var view
    property var adapter: null
    // The open My devices row's device path, "" for none.
    property string openPath: ""
    readonly property bool scanning: Scan.scanning
    readonly property bool on: adapter !== null && adapter.enabled
    // Holds no visuals; out of the page's column layout.
    visible: false

    function press(device) {
        openPath = openPath === device.dbusPath ? "" : device.dbusPath;
    }

    function close() {
        openPath = "";
        view.keys.forceActiveFocus();
    }

    function scan() {
        Scan.start(view);
    }

    function pair(device) {
        Pairing.pair(device);
    }

    function connect(device) {
        device.connect();
        close();
    }

    function disconnect(device) {
        device.disconnect();
        close();
    }

    function forget(device) {
        const name = Names.isolate(device.name);
        close();
        device.forget();
        view.toast(qsTrId("control.bluetoothState.forgot").arg(name));
    }

    function deviceName(path) {
        const d = Pairing.deviceAt(path);
        return d ? Names.isolate(d.name) : qsTrId("control.bluetoothState.theDevice");
    }

    onOnChanged: if (!on)
        openPath = ""
    Component.onCompleted: Discoverable.hold(view)

    // A pairing the page started (the card may have been on screen in
    // between): declined or timed out says nothing, the user knows.
    Connections {
        target: Pairing

        function onPaired(path, ok, error) {
            const name = bt.deviceName(path);
            if (ok)
                bt.view.toast(qsTrId("control.bluetoothState.pairedWith").arg(name));
            else if (error !== "rejected" && error !== "cancelled")
                bt.view.toast(qsTrId("control.bluetoothState.couldNotPairWith").arg(name));
        }
    }
}
