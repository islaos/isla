// The Wi-Fi tile: the radio on or off (NetworkManager through Quickshell.Networking), the connected network's name; its chevron opens the Network page.
import QtQuick
import Quickshell.Networking
import qs.services.state
import qs.services.system

TileDef {
    key: "wifi"
    title: qsTrId("control.wifiTile.wiFi")
    on: Networking.wifiEnabled
    glyph: on ? Theme.glyph.wifi : Theme.glyph.wifiOff
    state: !on ? qsTrId("control.wifiTile.off") : SystemStatus.wifiNetwork ? SystemStatus.wifiNetwork.name : qsTrId("control.wifiTile.on")
    detailLabel: qsTrId("control.wifiTile.networkSettings")
    settingsSection: "network"

    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function detail(view) {
        view.go("network");
    }
}
