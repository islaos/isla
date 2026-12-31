// The Network page's wired group: the Ethernet device, its state line (connected with its speed and interface, or the cable unplugged) and its switch.
import QtQuick
import Quickshell.Networking
import qs.control.parts
import qs.services.network
import qs.services.state

// HANDOFF "Slice 2", group 1: `lan` in the accent, "Wired", "Connected,
// 1 Gb/s, enp6s0" in the accent or "Cable unplugged" dim, then the switch:
// on connects the saved profile, off disconnects the device. Without a
// cable the switch is off and unavailable. The page leaves the group out
// on a machine with no wired device.
Group {
    id: group

    property bool focused: false

    readonly property var dev: Networks.wired
    readonly property bool link: dev !== null && dev.hasLink
    readonly property bool up: link && dev.state === ConnectionState.Connected
    readonly property bool joining: link && dev.state === ConnectionState.Connecting

    // Without a cable the switch is off, unavailable and no keyboard stop.
    function toggle() {
        if (!link)
            return;
        if (up || joining)
            dev.disconnect();
        else if (dev.network)
            dev.network.connect();
    }

    SwitchRow {
        glyph: Theme.glyph.lan
        glyphColor: group.up ? Theme.accent : Theme.ink
        title: qsTrId("control.wiredGroup.wired")
        sub: !group.link ? qsTrId("control.wiredGroup.cableUnplugged") : group.up ? [qsTrId("control.wiredGroup.connected"), Networks.speed(group.dev.linkSpeed), group.dev.name].filter(s => s !== "").join(", ") : group.joining ? qsTrId("control.wiredGroup.connecting") : qsTrId("control.wiredGroup.notConnected")
        subColor: group.up || group.joining ? Theme.accent : Theme.inkDim
        checked: group.up || group.joining
        available: group.link
        focused: group.focused
        onToggled: group.toggle()
    }
}
