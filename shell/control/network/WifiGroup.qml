pragma ComponentBehavior: Bound

// The Network page's Wi-Fi group: the radio's switch, the connected network with its details, then Known networks and Other networks, strongest first.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.control.parts
import qs.services.network
import qs.services.state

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
    readonly property var known: sorted(nets.filter(n => !n.connected && group.isKnown(n)))
    readonly property var others: sorted(nets.filter(n => !n.connected && !group.isKnown(n) && n.signalStrength > 0))
    // The networks' names in their order as a row opened, [] while none is.
    property var frozen: []
    property var lastCurrent: null
    readonly property var stopKeys: {
        const keys = Networking.wifiHardwareEnabled ? ["switch"] : [];
        if (current)
            keys.push("conn", ...(wifi.detailsOpen ? ["forget", "disconnect"] : []));
        for (const n of known.concat(others)) {
            keys.push("row:" + n.name);
            if (wifi.openName === n.name && wifi.busyName === "" && wifi.formOpen)
                keys.push("field", "eye", "cancel", "connect");
        }
        return keys;
    }
    readonly property string focusKey: stopKeys[focusIndex] ?? ""
    // The rows' own `wifi` and `details` would shadow these ids inside them.
    readonly property WifiState actions: wifi
    readonly property NetDetails query: details

    function byStrength(list) {
        return list.sort((a, b) => b.signalStrength - a.signalStrength || a.name.localeCompare(b.name));
    }

    // Strongest first; while a row is open, the order it opened in (new
    // networks after it), so nothing moves under the pointer or the form.
    function sorted(list) {
        const at = n => {
            const i = frozen.indexOf(n.name);
            return i < 0 ? frozen.length : i;
        };
        return list.sort((a, b) => at(a) - at(b) || b.signalStrength - a.signalStrength || a.name.localeCompare(b.name));
    }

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
        const key = stopKeys[i] ?? "";
        const net = nets.find(n => "row:" + n.name === key);
        if (key === "switch" && Networking.wifiHardwareEnabled)
            Networking.wifiEnabled = !radioOn;
        else if (key === "conn")
            wifi.detailsOpen = !wifi.detailsOpen;
        else if (key === "forget")
            wifi.forget(current);
        else if (key === "disconnect")
            wifi.disconnect(current);
        else if (net)
            wifi.press(net);
        else
            wifi.formAction(key);
    }

    // The field hands the keys back, one stop before or after it.
    function leave(dir) {
        const at = stopKeys.indexOf("field");
        view.keys.on = true;
        view.keys.sectionName = "wifi";
        view.keys.index = Math.max(0, at + dir);
        view.keys.forceActiveFocus();
    }

    // A row's own stop ("row", a form key) from the keys' focused one.
    function rowFocus(n) {
        const key = focusKey;
        if (key === "row:" + n.name)
            return "row";
        return wifi.openName === n.name && ["field", "eye", "cancel", "connect"].includes(key) ? key : "";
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

    WifiState {
        id: wifi

        view: group.view
        radioOn: group.radioOn
        onOpenNameChanged: group.frozen = openName === "" ? [] : group.frozen.length > 0 ? group.frozen : group.byStrength(group.nets.slice()).map(n => n.name)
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
        title: "Wi-Fi"
        sub: !group.radioOn ? "Off" : group.current ? "Connected to " + group.current.name : "On, not connected"
        checked: group.radioOn
        available: Networking.wifiHardwareEnabled
        focused: group.focusKey === "switch"
        onToggled: value => Networking.wifiEnabled = value
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: !group.radioOn
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: Math.round(20 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: Networks.wired && Networks.wired.connected ? "Wi-Fi is off. The wired connection keeps you online." : "Wi-Fi is off. Turn it on to see networks."
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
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

    Caption {
        visible: group.known.length > 0
        first: false
        text: "Known networks"
    }

    Repeater {
        model: ScriptModel {
            values: group.known
        }

        delegate: NetworkRow {
            required property var modelData

            net: modelData
            wifi: group.actions
            focusKey: group.rowFocus(modelData)
            onLeave: dir => group.leave(dir)
        }
    }

    Caption {
        visible: group.others.length > 0
        first: false
        text: "Other networks"
    }

    Repeater {
        model: ScriptModel {
            values: group.others
        }

        delegate: NetworkRow {
            required property var modelData

            net: modelData
            wifi: group.actions
            focusKey: group.rowFocus(modelData)
            onLeave: dir => group.leave(dir)
        }
    }
}
