pragma ComponentBehavior: Bound

// The Settings app's Bluetooth adds this group: the name other devices see this computer as, and Trusted for each paired device.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.control.parts
import qs.control.states
import qs.services.state
import "../../../services/bluetooth/bluetooth.js" as Words
import "../../../services/bluetooth/names.js" as Names

// PROGRAM "Deferred to slice 15": the Bluetooth page's More settings,
// "Adapter name, trusted devices". The name is BlueZ's Adapter1.Alias,
// set over the system bus with busctl (Quickshell's adapter name is
// read only); empty gives the computer's own name back. Trusted is
// Device1.Trusted: a trusted device connects and uses its profiles
// without the pairing card asking. Keyboard stops: the name field
// (Enter types), then each device's switch.
Group {
    id: group

    // Set by the page that loads it (BluetoothPage).
    property var adapter: null
    property var view: null
    property int focusIndex: -1

    // My devices' order (connected first, then by name), as on the page.
    readonly property var paired: adapter ? Words.mine(adapter.devices.values) : []
    readonly property int stops: adapter ? 1 + paired.length : 0
    property string error: ""

    function activate(i) {
        if (i === 0)
            field.edit();
        else
            paired[i - 1].trusted = !paired[i - 1].trusted;
    }

    function rename(text) {
        if (!adapter || text === adapter.name)
            return;
        error = "";
        alias.command = ["busctl", "call", "--", "org.bluez", adapter.dbusPath, "org.freedesktop.DBus.Properties", "Set", "ssv", "org.bluez.Adapter1", "Alias", "s", text]; // i18n: not text
        alias.running = true;
    }

    Caption {
        text: qsTrId("control.adapterMore.name")
    }

    Item {
        width: parent.width
        height: field.height + 12

        NameField {
            id: field

            x: 12
            width: parent.width - 24
            name: group.adapter ? group.adapter.name : ""
            focused: group.focusIndex === 0
            onSaved: text => group.rename(text)
            onLeave: group.view.keys.forceActiveFocus()
        }
    }

    ErrorLine {
        x: 12
        width: parent.width - 24
        visible: group.error !== ""
        text: group.error
    }

    Caption {
        text: qsTrId("control.adapterMore.trustedDevices")
    }

    Repeater {
        model: ScriptModel {
            values: group.paired
        }

        delegate: SwitchRow {
            required property var modelData
            required property int index

            glyph: Theme.glyph[Words.glyphKey(modelData.icon)]
            title: Names.safe(modelData.name)
            sub: modelData.trusted ? qsTrId("control.adapterMore.connectsWithoutAsking") : qsTrId("control.adapterMore.asksBeforeItConnects")
            checked: modelData.trusted
            focused: group.focusIndex === index + 1
            onToggled: value => modelData.trusted = value
        }
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: group.paired.length === 0
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        text: qsTrId("control.adapterMore.devicesYouPairShowHere")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Process {
        id: alias

        onExited: code => {
            if (code !== 0)
                group.error = qsTrId("control.adapterMore.bluetoothDidNotTakeThat");
        }
    }
}
