pragma ComponentBehavior: Bound

// The Control center's Bluetooth page: the adapter's switch and My devices with their battery, then Other devices while scanning, each paired through isla-system's agent; in the Settings app, the adapter's name and trusted devices last.
import QtQuick
import Quickshell.Bluetooth
import qs.control
import qs.control.parts
import qs.services.state

// HANDOFF "Slice 3". Head: back (to the front, or to the panel when it
// opened here), "Bluetooth", "2 connected" ("On", "Off"), and a `tune`
// round button to the front. Opened from the panel's Bluetooth button and
// the Bluetooth tile's chevron. Only the page on screen exists, so its
// scan and the adapter's discoverable end with it. The pairing card
// (pairing/) is the island's own, above any page. "More settings", in a
// group of its own, opens the Settings app's Bluetooth, which hosts this
// page with AdapterMore (the name, Trusted per device) last.
ControlPage {
    id: page

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int connected: adapter && adapter.enabled ? adapter.devices.values.filter(d => d.connected).length : 0

    title: qsTrId("control.bluetoothPage.bluetooth")
    sub: !adapter || !adapter.enabled ? qsTrId("control.bluetoothPage.off") : connected > 0 ? qsTrId("control.bluetoothPage.nConnected", connected) : qsTrId("control.bluetoothPage.on")
    trailing: Component {
        RoundButton {
            label: qsTrId("control.bluetoothPage.controlCenter")
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    sections: [view.keys.group("adapter", mine.stopKeys.length, 1, i => mine.activate(i)), view.keys.group("others", actions.on ? others.stopKeys.length : 0, 1, i => others.activate(i)), view.keys.group("more", more.stops, 1, () => more.clicked())].concat(embedded ? [view.keys.group("names", page.extra?.stops ?? 0, 1, i => page.extra.activate(i))] : [])
    // The Settings app's adapter group, untyped: its stops and keys.
    readonly property var extra: names.item

    BluetoothState {
        id: actions

        view: page.view
        adapter: page.adapter
    }

    AdapterGroup {
        id: mine

        bt: actions
        shown: page.shown
        delay: 80
        focusIndex: page.view.keys.indexIn("adapter")
    }

    OthersGroup {
        id: others

        bt: actions
        shown: page.shown && actions.on
        delay: 120
        focusIndex: page.view.keys.indexIn("others")
    }

    // A group of its own, so it is there with Bluetooth off too.
    Group {
        shown: page.shown && more.stops > 0
        delay: 160

        MoreRow {
            id: more

            view: page.view
            section: "bluetooth"
            sub: qsTrId("control.bluetoothPage.adapterNameTrustedDevices")
            focused: page.view.keys.indexIn("more") === 0
        }
    }

    // The host's component (the Settings app's AdapterMore), so the
    // Control center never compiles its types.
    Loader {
        id: names

        width: parent.width
        active: page.embedded
        visible: active
        sourceComponent: page.view.extras?.bluetooth ?? null
        onLoaded: {
            item.adapter = Qt.binding(() => page.adapter);
            item.view = page.view;
            item.delay = 160;
            item.shown = Qt.binding(() => page.shown);
            item.focusIndex = Qt.binding(() => page.view.keys.indexIn("names"));
        }
    }
}
