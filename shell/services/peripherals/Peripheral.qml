// One Logitech mouse or headset, or Keychron keyboard: its state, battery and controls as shown, and the writes behind them.
import QtQuick
import Quickshell.Bluetooth
import qs.services.core.controls

// `controls` holds a value the moment it is set; the helper's answer is
// the truth, so a refused one goes back to the old value and says so
// (`failed`). `blocked(id)` is a control another one holds (the mouse's
// own profile holds its DPI and report rate).
QtObject {
    id: device

    required property string deviceId
    // PROTOCOL.md's D; null once the device has left.
    required property var reading

    readonly property string kind: reading?.kind ?? ""
    readonly property string name: reading?.name ?? ""
    readonly property bool online: reading?.online ?? false
    // A keyboard's: "cable", "bluetooth" or "receiver"; "" for the rest.
    readonly property string connection: reading?.connection ?? ""
    // On Bluetooth the battery is BlueZ's to tell.
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var bluetooth: reading?.address ? adapter?.devices.values.find(d => d.address === reading.address) ?? null : null
    readonly property int bluetoothPercent: bluetooth?.batteryAvailable ? Math.round(bluetooth.battery * 100) : -1
    // Without a battery reading, -1.
    readonly property int percent: reading?.battery?.percent ?? bluetoothPercent
    readonly property bool charging: reading?.battery?.charging ?? false
    readonly property var controls: store.shown
    // The last change did not land.
    readonly property bool failed: store.failed

    function has(id) {
        return controls[id] !== undefined;
    }

    function value(id, fallback) {
        return controls[id]?.value ?? controls[id]?.values ?? fallback;
    }

    function blocked(id) {
        return controls[id]?.blockedBy !== undefined;
    }

    // `value` is the control's own kind; the bands of an equalizer are an
    // array.
    function set(id, value) {
        if (!online || !has(id) || blocked(id))
            return;
        store.ask(id, value);
        wire.put(id, value);
    }

    onReadingChanged: if (reading)
        store.take(reading.controls ?? [], true)

    readonly property ControlValues store: ControlValues {}

    readonly property PeripheralWire wire: PeripheralWire {
        deviceId: device.deviceId
        onAnswered: (id, ok, controls) => {
            if (ok)
                device.store.take(controls, true);
            if (device.wire.queued(id))
                return;
            device.store.forget(id);
            device.store.failed = !ok;
        }
    }
}
