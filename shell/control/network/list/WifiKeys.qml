// The Wi-Fi group's keyboard stops, top to bottom, and what pressing each one does.
import QtQuick
import Quickshell.Networking

// `stopKeys` lists the stops (the switch, the connected row and, open, its
// two buttons, then every network row and, while its form shows, the field,
// show or hide, Cancel and Connect); `activate(i)` presses stop `i`.
QtObject {
    id: keys

    required property var group
    // The group's WifiState, named apart from the rows' own `wifi`.
    readonly property var wifi: group.actions
    readonly property var stopKeys: {
        const out = Networking.wifiHardwareEnabled ? ["switch"] : [];
        if (group.current)
            out.push("conn", ...(wifi.detailsOpen ? ["forget", "disconnect"] : []));
        for (const n of group.known.concat(group.others)) {
            out.push("row:" + n.name);
            if (wifi.openName === n.name && wifi.busyName === "" && wifi.formOpen)
                out.push("field", "eye", "cancel", "connect");
        }
        return out;
    }
    readonly property string focusKey: stopKeys[group.focusIndex] ?? ""

    function activate(i) {
        const key = stopKeys[i] ?? "";
        const net = group.nets.find(n => "row:" + n.name === key);
        if (key === "switch" && Networking.wifiHardwareEnabled)
            Networking.wifiEnabled = !group.radioOn;
        else if (key === "conn")
            wifi.detailsOpen = !wifi.detailsOpen;
        else if (key === "forget")
            wifi.forget(group.current);
        else if (key === "disconnect")
            wifi.disconnect(group.current);
        else if (net)
            wifi.press(net);
        else
            wifi.formAction(key);
    }

    // The field hands the keys back, one stop before or after it.
    function leave(dir) {
        const at = stopKeys.indexOf("field");
        group.view.keys.on = true;
        group.view.keys.sectionName = "wifi";
        group.view.keys.index = Math.max(0, at + dir);
        group.view.keys.forceActiveFocus();
    }

    // A row's own stop ("row", a form key) from the keys' focused one.
    function rowFocus(n) {
        if (focusKey === "row:" + n.name)
            return "row"; // i18n: not text
        return wifi.openName === n.name && ["field", "eye", "cancel", "connect"].includes(focusKey) ? focusKey : ""; // i18n: not text
    }
}
