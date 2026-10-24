pragma Singleton

// The adapter stays discoverable while any Control center (one per monitor) is open on the Bluetooth page, and its own value comes back when the last one leaves it.
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// hold(view) counts a ControlView in; it stays counted while it wants the
// screen and its page is "bluetooth" (under the pairing card too, which
// destroys the page on screen but keeps the view open), and until
// release(view): the view calls it as it leaves the screen and as it is
// destroyed (its monitor gone), so a dead view never holds it. While any
// view holds it and the adapter is powered (Enabled: BlueZ refuses
// Discoverable before), it is discoverable; BlueZ drops it after its own
// timeout (180 s by default), so it is set again while held. The Binding
// keeps the value from before and puts it back when the last hold ends or
// the power goes.
Singleton {
    id: root

    property var views: []
    readonly property var holding: views.filter(v => v.wanted && v.page === "bluetooth")
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool active: holding.length > 0 && adapter !== null && adapter.state === BluetoothAdapterState.Enabled

    // Views that left the page are dropped here and in release(), never in
    // a handler of `holding`, which reads `views`.
    function live(v) {
        return v !== null && v.wanted && v.page === "bluetooth";
    }

    function hold(view) {
        views = views.filter(v => v !== view && live(v)).concat([view]);
    }

    function release(view) {
        views = views.filter(v => v !== view && live(v));
    }

    Binding {
        when: root.active
        target: root.adapter
        property: "discoverable"
        value: true
        restoreMode: Binding.RestoreValue
    }

    Connections {
        target: root.active ? root.adapter : null

        function onDiscoverableChanged() {
            if (root.active && !root.adapter.discoverable)
                Qt.callLater(() => {
                    if (root.active)
                        root.adapter.discoverable = true;
                });
        }
    }
}
