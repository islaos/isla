// The Wi-Fi tile: the radio on or off (NetworkManager through Quickshell.Networking), the connected network's name.
import QtQuick
import Quickshell.Networking
import qs.services.state
import qs.services.system

// Until the Network page (slice 2), the chevron opens Noctalia's network
// panel, where the panel's network button went before.
TileDef {
    key: "wifi"
    title: "Wi-Fi"
    on: Networking.wifiEnabled
    glyph: on ? Theme.glyph.wifi : Theme.glyph.wifiOff
    state: !on ? "Off" : SystemStatus.wifiNetwork ? SystemStatus.wifiNetwork.name : "On"
    detailLabel: "Network settings"

    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function detail(view) {
        view.deck.close("action");
        IslaState.noctalia(["panel-toggle", "control-center", "network"]);
    }
}
