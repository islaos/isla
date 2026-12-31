pragma ComponentBehavior: Bound

// The Bluetooth page's first group: the adapter's switch with the name it is visible as, then My devices; off, the line naming the paired devices.
import QtQuick
import Quickshell
import qs.control.parts
import qs.services.state
import "../../services/bluetooth/bluetooth.js" as Words
import "../../services/bluetooth/names.js" as Names

// HANDOFF "Slice 3", group 1. On: the `bluetooth` glyph in the accent,
// `Visible as "{name}" while this page is open`, the switch; "My devices"
// and a row per paired device, the connected first. Off: "Off" and "Turn
// on Bluetooth to use {devices}." Keyboard stops (`stopKeys`): the switch,
// then each row and, open, its two buttons; activate(i) presses stop `i`.
Group {
    id: group

    required property var bt
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property var adapter: bt.adapter
    readonly property var devices: adapter ? Words.mine(adapter.devices.values) : []
    readonly property var stopKeys: {
        const keys = adapter ? ["switch"] : [];
        if (bt.on)
            for (const d of devices)
                keys.push("row:" + d.dbusPath, ...(bt.openPath === d.dbusPath ? ["forget:" + d.dbusPath, "action:" + d.dbusPath] : []));
        return keys;
    }
    readonly property string focusKey: stopKeys[focusIndex] ?? ""

    // A stop key's kind and device path: "row:/org/bluez/..." is ["row", path].
    function parts(key) {
        const at = key.indexOf(":");
        return at < 0 ? [key, ""] : [key.slice(0, at), key.slice(at + 1)];
    }

    function activate(i) {
        const [kind, path] = parts(stopKeys[i] ?? "");
        const d = devices.find(x => x.dbusPath === path);
        if (kind === "switch")
            adapter.enabled = !adapter.enabled;
        else if (d && kind === "row")
            bt.press(d);
        else if (d && kind === "forget")
            bt.forget(d);
        else if (d && kind === "action" && d.connected)
            bt.disconnect(d);
        else if (d && kind === "action")
            bt.connect(d);
    }

    // A row's own stop ("row", "forget", "action") from the focused one.
    function rowFocus(d) {
        const [kind, path] = parts(focusKey);
        return path === d.dbusPath ? kind : "";
    }

    function offLine() {
        if (!adapter)
            return qsTrId("control.adapterGroup.noBluetoothAdapterWasFound");
        return devices.length > 0 ? qsTrId("control.adapterGroup.turnOnBluetoothToUse").arg(Names.list(devices.map(d => d.name))) : qsTrId("control.adapterGroup.turnOnBluetoothToUseYour");
    }

    SwitchRow {
        glyph: group.bt.on ? Theme.glyph.bluetooth : Theme.glyph.bluetoothOff
        glyphColor: group.bt.on ? Theme.accent : Theme.ink
        title: qsTrId("control.adapterGroup.bluetooth")
        sub: !group.adapter ? qsTrId("control.adapterGroup.noAdapter") : group.bt.on ? qsTrId("control.adapterGroup.visibleAsWhileThisPage").arg(Names.isolate(group.adapter.name)) : qsTrId("control.adapterGroup.off")
        checked: group.bt.on
        available: group.adapter !== null
        focused: group.focusKey === "switch"
        onToggled: value => group.adapter.enabled = value
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: !group.bt.on
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: Math.round(20 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: group.offLine()
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Caption {
        visible: group.bt.on
        first: false
        text: qsTrId("control.adapterGroup.myDevices")
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: group.bt.on && group.devices.length === 0
        topPadding: 0
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: Math.round(20 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: qsTrId("control.adapterGroup.devicesYouPairShowHere")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Repeater {
        model: ScriptModel {
            values: group.bt.on ? group.devices : []
        }

        delegate: DeviceRow {
            required property var modelData

            device: modelData
            bt: group.bt
            focusKey: group.rowFocus(modelData)
        }
    }
}
