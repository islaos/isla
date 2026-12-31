pragma ComponentBehavior: Bound

// The Bluetooth page's Other devices group: Scan, or the loading bar and "Scanning"; while scanning a row per unpaired device ending in "Pair", else how to find one.
import QtQuick
import Quickshell
import qs.control.parts
import qs.control.states
import qs.services.bluetooth
import qs.services.state
import "../../services/bluetooth/bluetooth.js" as Words
import "../../services/bluetooth/names.js" as Names

// HANDOFF "Slice 3", group 2. The label's line ends in a small quiet Scan
// button (`reload`) or, while scanning, a 40 px loading bar and "Scanning"
// (12, accent). Rows: the device's glyph, name, "Not paired" (or
// "Pairing" in the accent while the island pairs it) and a dim "Pair"; a
// click pairs it through Pairing. Not scanning: "Scan to find devices in
// pairing mode." A device being paired keeps its row. Keyboard stops
// (`stopKeys`): Scan while it shows, then each row.
Group {
    id: group

    required property var bt
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    // True once a scan has run on this page: an empty result then says so.
    property bool scanned: false

    readonly property var devices: bt.adapter ? Words.others(bt.adapter.devices.values).filter(d => group.bt.scanning || Pairing.isPairing(d.dbusPath)) : []
    readonly property var stopKeys: (bt.scanning ? [] : ["scan"]).concat(devices.map(d => "pair:" + d.dbusPath))
    readonly property string focusKey: stopKeys[focusIndex] ?? ""

    Connections {
        target: group.bt

        function onScanningChanged() {
            if (group.bt.scanning)
                group.scanned = true;
        }
    }

    function activate(i) {
        const key = stopKeys[i] ?? "";
        const d = devices.find(x => "pair:" + x.dbusPath === key);
        if (key === "scan")
            bt.scan();
        else if (d)
            bt.pair(d);
    }

    Item {
        width: parent.width
        height: 32

        Text {
            x: 12
            height: 32
            verticalAlignment: Text.AlignVCenter
            text: qsTrId("control.othersGroup.otherDevices")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        PillButton {
            anchors.right: parent.right
            anchors.rightMargin: 4
            visible: !group.bt.scanning
            small: true
            glyph: Theme.glyph.reload
            text: qsTrId("control.othersGroup.scan")
            focused: group.focusKey === "scan"
            onClicked: group.bt.scan()
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 4
            height: 32
            spacing: 8
            visible: group.bt.scanning

            LoadingBar {
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                label: qsTrId("control.othersGroup.scanning")
                visible: group.bt.scanning
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("control.othersGroup.scanning")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.accent
                renderType: Theme.textRendering
            }
        }
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: !group.bt.scanning && group.devices.length === 0
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: Math.round(20 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: group.scanned ? qsTrId("control.othersGroup.nothingFoundPutTheDevice") : qsTrId("control.othersGroup.scanToFindDevicesIn")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Repeater {
        model: ScriptModel {
            values: group.devices
        }

        delegate: ListRow {
            required property var modelData
            readonly property bool pairing: Pairing.isPairing(modelData.dbusPath)

            glyph: Theme.glyph[Words.glyphKey(modelData.icon)]
            title: Names.safe(modelData.name)
            sub: pairing ? qsTrId("control.othersGroup.pairing") : qsTrId("control.othersGroup.notPaired")
            subColor: pairing ? Theme.accent : Theme.inkDim
            trailText: pairing ? "" : qsTrId("control.othersGroup.pair")
            focused: group.focusKey === "pair:" + modelData.dbusPath
            onClicked: group.bt.pair(modelData)
        }
    }
}
