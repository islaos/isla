pragma Singleton

// NetworkManager's devices through Quickshell.Networking, and the words and glyphs the Network page and the status line give a network: its security, its signal, a link speed.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services.state

// Nothing here polls or scans: the Network page turns the Wi-Fi scanner on
// while it shows (Quickshell asks for a scan at most every 10 s), and
// every value follows NetworkManager's signals.
Singleton {
    id: root

    // The first wired and Wi-Fi devices, whatever their state.
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork: wifi ? (wifi.networks.values.find(n => n.connected) ?? null) : null

    // The network's security. A saved profile without a security setting
    // (an open network's) reads as Unknown from Quickshell: it is open.
    function securityOf(net) {
        if (!net)
            return WifiSecurityType.Unknown;
        return net.security === WifiSecurityType.Unknown && net.known ? WifiSecurityType.Open : net.security;
    }

    // "WPA2", "WPA3", "Open": what a network's security reads as.
    function security(net) {
        switch (securityOf(net)) {
        case WifiSecurityType.Wpa3SuiteB192:
            return "WPA3 Enterprise"; // i18n: not text
        case WifiSecurityType.Sae:
            return "WPA3"; // i18n: not text
        case WifiSecurityType.Wpa2Eap:
            return "WPA2 Enterprise"; // i18n: not text
        case WifiSecurityType.Wpa2Psk:
            return "WPA2"; // i18n: not text
        case WifiSecurityType.WpaEap:
            return "WPA Enterprise"; // i18n: not text
        case WifiSecurityType.WpaPsk:
            return "WPA"; // i18n: not text
        case WifiSecurityType.StaticWep:
        case WifiSecurityType.DynamicWep:
            return "WEP"; // i18n: not text
        case WifiSecurityType.Leap:
            return "LEAP"; // i18n: not text
        case WifiSecurityType.Owe:
            return "OWE"; // i18n: not text
        case WifiSecurityType.Open:
            return qsTrId("network.networks.open");
        default:
            return qsTrId("network.networks.secured");
        }
    }

    // No password to join: open, or opportunistic encryption (OWE).
    function isOpen(net) {
        const s = securityOf(net);
        return s === WifiSecurityType.Open || s === WifiSecurityType.Owe;
    }

    // A personal network: a password the page can take (WPA PSK or SAE).
    // WEP and enterprise networks are set up in More settings.
    function takesPassword(net) {
        return [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(securityOf(net));
    }

    // wifiStrength1 to 4 by signal (0 to 1), the lock variant when secured.
    function signalGlyph(net) {
        const s = net ? net.signalStrength : 0;
        const level = s >= 0.75 ? 4 : s >= 0.5 ? 3 : s >= 0.3 ? 2 : 1;
        return Theme.glyph["wifiStrength" + level + (net && !isOpen(net) ? "Lock" : "")]; // i18n: not text
    }

    // NetworkManager's Mb/s as "1 Gb/s", "2.5 Gb/s", "866 Mb/s".
    function speed(mbps) {
        if (!(mbps > 0))
            return "";
        return mbps >= 1000 ? Math.round(mbps / 100) / 10 + " Gb/s" : Math.round(mbps) + " Mb/s"; // i18n: not text
    }
}
