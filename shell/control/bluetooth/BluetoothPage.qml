pragma ComponentBehavior: Bound

// The Control center's Bluetooth page: the adapter's switch and My devices with their battery, then Other devices while scanning, each paired through isla-system's agent.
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
// (pairing/) is the island's own, above any page.
ControlPage {
    id: page

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int connected: adapter && adapter.enabled ? adapter.devices.values.filter(d => d.connected).length : 0

    title: "Bluetooth"
    sub: !adapter || !adapter.enabled ? "Off" : connected > 0 ? connected + " connected" : "On"
    trailing: Component {
        RoundButton {
            label: "Control center"
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    sections: [view.keys.group("adapter", mine.stopKeys.length, 1, i => mine.activate(i)), view.keys.group("others", actions.on ? others.stopKeys.length : 0, 1, i => others.activate(i))]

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
}
