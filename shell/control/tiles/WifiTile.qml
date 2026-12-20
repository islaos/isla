// The Wi-Fi tile: the radio on or off (NetworkManager through Quickshell.Networking), the connected network's name; its chevron opens the Network page.
import QtQuick
import Quickshell.Networking
import qs.services.state
import qs.services.system

TileDef {
    key: "wifi"
    title: "Wi-Fi"
    on: Networking.wifiEnabled
    glyph: on ? Theme.glyph.wifi : Theme.glyph.wifiOff
    state: !on ? "Off" : SystemStatus.wifiNetwork ? SystemStatus.wifiNetwork.name : "On"
    detailLabel: "Network settings"
    settingsSection: "network"

    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function detail(view) {
        view.go("network");
    }
}
