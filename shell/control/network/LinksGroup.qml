// The Network page's last group: the VPN row into the VPN card, and More settings into nm-connection-editor.
import QtQuick
import qs.control.parts
import qs.services.core
import "../../services/i18n/fill.js" as Sentence
import qs.services.state
import qs.services.vpn

// HANDOFF "Slice 2", group 3. The VPN row (only where the nordvpn CLI is
// installed) says NordVPN's state and opens the VPN card, whose back
// returns to the Control center. More settings ("Hidden networks, static
// IP, proxies") starts nm-connection-editor and closes the island, as the
// editor opens on the desktop; the Settings app (`view.embedded`) has no
// More settings rows. Keyboard stops: the VPN row, More settings.
Group {
    id: group

    required property var view
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property bool editorRow: view.embedded !== true
    readonly property int stops: (Vpn.installed ? 1 : 0) + (editorRow ? 1 : 0)

    function activate(i) {
        if (Vpn.installed && i === 0)
            view.openVpn();
        else
            openEditor();
    }

    function openEditor() {
        AppLaunch.run(["nm-connection-editor"]);
        view.leave();
    }

    ListRow {
        visible: Vpn.installed
        glyph: Vpn.on || Vpn.busy ? Theme.glyph.vpnOn : Theme.glyph.vpnOff
        title: qsTr("VPN")
        sub: Sentence.fill(Vpn.state === "connecting" ? qsTr("%1, connecting") : Vpn.state === "disconnecting" ? qsTr("%1, turning off") : !Vpn.on ? qsTr("%1, off") : Vpn.country ? qsTr("%1, connected to %2") : qsTr("%1, connected"), [Vpn.providerName, Vpn.country])
        trailText: qsTr("Open VPN")
        trail: Theme.glyph.chevronRight
        focused: group.focusIndex === 0
        onClicked: group.view.openVpn()
    }

    ListRow {
        visible: group.editorRow
        glyph: Theme.glyph.appCog
        glyphColor: Theme.inkDim
        title: qsTr("More settings")
        sub: qsTr("Hidden networks, static IP, proxies")
        trail: Theme.glyph.chevronRight
        focused: group.focusIndex === group.stops - 1
        onClicked: group.openEditor()
    }
}
