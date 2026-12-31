pragma ComponentBehavior: Bound

// The Network page's Wi-Fi group: the radio's switch, the connected network with its details, then Known networks and Other networks, strongest first.
import QtQuick
import Quickshell.Networking
import qs.control.network.list
import qs.control.parts
import qs.services.network
import qs.services.state
import "list/wifi-order.js" as Order

// HANDOFF "Slice 2", group 2. While the group shows, the device's scanner
// is on (Quickshell asks for a scan at most every 10 s) and off again as it
// goes. Off, the group says "Wi-Fi is off. The wired connection keeps you
// online." (or how to come back online without a cable). Keyboard stops,
// top to bottom: the switch, the connected row and, open, its two buttons,
// then every network row and, while its form shows, the field, show or
// hide, Cancel and Connect (`stopKeys`); activate(i) presses stop `i`.
// The rows' models are ScriptModels, so a scan keeps every delegate (and an
// open form's text and focus), and the order freezes while a row is open.
Group {
    id: group

    required property var view
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property var dev: Networks.wifi
    readonly property bool radioOn: Networking.wifiEnabled
    readonly property var nets: radioOn && dev ? dev.networks.values.filter(n => n.name !== "") : []
    readonly property var current: nets.find(n => n.connected) ?? null
    readonly property var known: Order.sorted(nets.filter(n => !n.connected && group.isKnown(n)), frozen)
    readonly property var others: Order.sorted(nets.filter(n => !n.connected && !group.isKnown(n) && n.signalStrength > 0), frozen)
    // The networks' names in their order as a row opened, [] while none is.
    property var frozen: []
    property var lastCurrent: null
    readonly property alias keys: keys
    readonly property alias stopKeys: keys.stopKeys
    readonly property alias focusKey: keys.focusKey
    // The rows' own `wifi` and `details` would shadow these ids inside them.
    readonly property WifiState actions: wifi
    readonly property NetDetails query: details

    // The open network left both lists (out of range) with nothing joining:
    // its row closes, and the order thaws.
    function checkOpen() {
        if (wifi.openName === "" || wifi.busyName !== "")
            return;
        if (!known.concat(others).some(n => n.name === wifi.openName))
            wifi.close();
    }

    onKnownChanged: Qt.callLater(checkOpen)
    onOthersChanged: Qt.callLater(checkOpen)

    // Saved, and in range; the open row keeps the group it opened in.
    function isKnown(n) {
        return n.known && n.signalStrength > 0 && !(n.name === wifi.openName && !wifi.wasKnown);
    }

    function activate(i) {
        keys.activate(i);
    }

    // A rescan reevaluates `current` with the same network: only another
    // one reads the details again.
    onCurrentChanged: {
        if (current === lastCurrent)
            return;
        lastCurrent = current;
        if (!current)
            wifi.detailsOpen = false;
        else if (wifi.detailsOpen)
            details.refresh();
    }

    WifiKeys {
        id: keys

        group: group
    }

    WifiState {
        id: wifi

        view: group.view
        radioOn: group.radioOn
        onOpenNameChanged: group.frozen = openName === "" ? [] : group.frozen.length > 0 ? group.frozen : Order.byStrength(group.nets.slice()).map(n => n.name)
        onDetailsOpenChanged: if (detailsOpen)
            details.refresh()
    }

    NetDetails {
        id: details

        device: group.dev ? group.dev.name : ""
    }

    Binding {
        when: group.shown && group.radioOn && group.dev !== null
        target: group.dev
        property: "scannerEnabled"
        value: true
        restoreMode: Binding.RestoreValue
    }

    SwitchRow {
        glyph: group.radioOn ? Theme.glyph.wifi : Theme.glyph.wifiOff
        title: qsTrId("control.wifiGroup.wiFi")
        sub: !group.radioOn ? qsTrId("control.wifiGroup.off") : group.current ? qsTrId("control.wifiGroup.connectedTo").arg(group.current.name) : qsTrId("control.wifiGroup.onNotConnected")
        checked: group.radioOn
        available: Networking.wifiHardwareEnabled
        focused: group.focusKey === "switch"
        onToggled: value => Networking.wifiEnabled = value
    }

    WifiNotes {
        radioOn: group.radioOn
        count: group.nets.filter(n => n.connected || n.signalStrength > 0).length
        device: group.dev ? group.dev.name : ""
    }

    Loader {
        width: parent.width
        height: item ? (item as Item).implicitHeight : 0
        active: group.current !== null

        sourceComponent: ConnectedRow {
            net: group.current
            wifi: group.actions
            details: group.query
            focusKey: ["conn", "forget", "disconnect"].includes(group.focusKey) ? group.focusKey : ""
        }
    }

    NetworkList {
        group: group
        title: qsTrId("control.wifiGroup.knownNetworks")
        networks: group.known
    }

    NetworkList {
        group: group
        title: qsTrId("control.wifiGroup.otherNetworks")
        networks: group.others
    }
}
