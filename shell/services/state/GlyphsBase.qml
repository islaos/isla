// Material Design glyphs shared by the island's views: network, media, notifications, menus, and the Control center's marks.

import QtQuick

QtObject {
    readonly property string wifi: String.fromCodePoint(0xF05A9)
    readonly property string wifiOff: String.fromCodePoint(0xF05AA)
    // Wired: MDI `lan`, a line weight that sits with wifi, volume and
    // Bluetooth (`ethernet`, the solid jack, read as a filled block).
    readonly property string lan: String.fromCodePoint(0xF0317)
    readonly property string volumeHigh: String.fromCodePoint(0xF057E)
    readonly property string volumeMedium: String.fromCodePoint(0xF0580)
    readonly property string volumeLow: String.fromCodePoint(0xF057F)
    readonly property string volumeOff: String.fromCodePoint(0xF0581)
    readonly property string bluetooth: String.fromCodePoint(0xF00AF)
    readonly property string bluetoothConnected: String.fromCodePoint(0xF00B1)
    readonly property string bluetoothOff: String.fromCodePoint(0xF00B2)
    readonly property string search: String.fromCodePoint(0xF0349)
    readonly property string settings: String.fromCodePoint(0xF0493)
    readonly property string power: String.fromCodePoint(0xF0425)
    readonly property string enter: String.fromCodePoint(0xF0311)
    readonly property string tray: String.fromCodePoint(0xF01D8)
    readonly property string play: String.fromCodePoint(0xF040A)
    readonly property string pause: String.fromCodePoint(0xF03E4)
    readonly property string next: String.fromCodePoint(0xF04AD)
    readonly property string previous: String.fromCodePoint(0xF04AE)
    readonly property string music: String.fromCodePoint(0xF0387)
    readonly property string bell: String.fromCodePoint(0xF009A)
    readonly property string bellOff: String.fromCodePoint(0xF009B)
    readonly property string keepOpen: String.fromCodePoint(0xF0931)
    readonly property string keptOpen: String.fromCodePoint(0xF0403)
    readonly property string close: String.fromCodePoint(0xF0156)
    readonly property string clearAll: String.fromCodePoint(0xF039F)
    readonly property string whatsapp: String.fromCodePoint(0xF05A3)
    readonly property string slack: String.fromCodePoint(0xF04B1)
    readonly property string discord: String.fromCodePoint(0xF066F)
    // Font Awesome's paper plane in a circle (Material has no Telegram).
    readonly property string telegram: String.fromCodePoint(0xF2C6)
    readonly property string spotify: String.fromCodePoint(0xF04C7)
    // Material's play in a circle, YouTube Music's mark (Material has no
    // YouTube Music).
    readonly property string ytmusic: String.fromCodePoint(0xF040C)

    // A banner's reply (notifications/ReplyField).
    readonly property string reply: String.fromCodePoint(0xF045A)
    readonly property string send: String.fromCodePoint(0xF048A)

    // Menus: the shared ContextMenu's marks and the web apps' page menu.
    readonly property string check: String.fromCodePoint(0xF012C)
    readonly property string chevronRight: String.fromCodePoint(0xF0142)
    readonly property string back: String.fromCodePoint(0xF004D)
    readonly property string forward: String.fromCodePoint(0xF0054)
    readonly property string reload: String.fromCodePoint(0xF0450)
    readonly property string undo: String.fromCodePoint(0xF054C)
    readonly property string redo: String.fromCodePoint(0xF044E)
    readonly property string cut: String.fromCodePoint(0xF0190)
    readonly property string copy: String.fromCodePoint(0xF018F)
    readonly property string paste: String.fromCodePoint(0xF0192)
    readonly property string pastePlain: String.fromCodePoint(0xF0A38)
    readonly property string selectAll: String.fromCodePoint(0xF0486)
    readonly property string spelling: String.fromCodePoint(0xF04C6)
    readonly property string openInNew: String.fromCodePoint(0xF03CC)
    readonly property string link: String.fromCodePoint(0xF0339)
    readonly property string image: String.fromCodePoint(0xF02E9)
    readonly property string download: String.fromCodePoint(0xF01DA)

    // The screen share picker (share/SharePickerView).
    readonly property string checkBold: String.fromCodePoint(0xF0E1E)
    readonly property string monitor: String.fromCodePoint(0xF0379)
    readonly property string monitorShare: String.fromCodePoint(0xF1483)
    readonly property string selectionDrag: String.fromCodePoint(0xF0A6D)

    // Weather, keyed by Open-Meteo's WMO groups in Weather.qml.
    readonly property string sunny: String.fromCodePoint(0xF0599)
    readonly property string night: String.fromCodePoint(0xF0594)
    readonly property string partlyCloudy: String.fromCodePoint(0xF0595)
    readonly property string nightPartlyCloudy: String.fromCodePoint(0xF0F31)
    readonly property string cloudy: String.fromCodePoint(0xF0590)
    readonly property string fog: String.fromCodePoint(0xF0591)
    readonly property string rainy: String.fromCodePoint(0xF0597)
    readonly property string pouring: String.fromCodePoint(0xF0596)
    readonly property string snowy: String.fromCodePoint(0xF0598)
    readonly property string snowyRainy: String.fromCodePoint(0xF067F)
    readonly property string lightning: String.fromCodePoint(0xF0593)
    readonly property string lightningRainy: String.fromCodePoint(0xF067E)

    // The Control center (control/) and the Sound page.
    readonly property string tune: String.fromCodePoint(0xF062E)
    readonly property string translate: String.fromCodePoint(0xF05CA)
    readonly property string chevronLeft: String.fromCodePoint(0xF0141)
    readonly property string chevronDown: String.fromCodePoint(0xF0140)
    // Hide log on the NixOS card (Show log is chevronDown).
    readonly property string chevronUp: String.fromCodePoint(0xF0143)
    readonly property string bellOutline: String.fromCodePoint(0xF009C)
    readonly property string themeLightDark: String.fromCodePoint(0xF050E)
    readonly property string vpnOn: String.fromCodePoint(0xF0565)
    readonly property string vpnOff: String.fromCodePoint(0xF099C)
    readonly property string speaker: String.fromCodePoint(0xF04C3)
    readonly property string speakerWireless: String.fromCodePoint(0xF071F)
    readonly property string earbuds: String.fromCodePoint(0xF184F)
    readonly property string microphone: String.fromCodePoint(0xF036C)
    readonly property string microphoneOff: String.fromCodePoint(0xF036D)
}
