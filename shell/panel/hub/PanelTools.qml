// The panel's tools at the end of the tray row: search apps, the expanded pill pin, Island settings and the Power page.
import QtQuick
import qs.services.island
import qs.services.state
import qs.ui

// 32 px quiet buttons, 4 apart, with the hub's tooltip (name and
// keybind). Settings opens Island settings on this island's deck; a right
// click opens the system's. Power opens the Control center's Power page,
// whose back returns to the panel.
Item {
    id: tools

    // Output of the island the panel is on.
    property string screenName
    // The tool the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1
    // How wide the tooltip may slide, leftwards from the tools' right
    // edge (the tray row's width), so a long one never leaves the panel.
    property real tipSpan: width

    readonly property int count: 4

    function activate(i) {
        if (i === 0)
            IslaState.openLauncher(screenName);
        else if (i === 1)
            IslaState.togglePinned();
        else if (i === 2)
            openSettings();
        else if (i === 3)
            openPower();
    }

    // Island settings, going back to the panel when it closes.
    function openSettings() {
        const d = Decks.deck(screenName);
        if (d)
            d.hub.run(() => d.openScreen("settings"));
    }

    function openPower() {
        const d = Decks.deck(screenName);
        if (d)
            d.hub.run(() => ControlCenter.open(d, "power"));
    }

    implicitWidth: row.implicitWidth
    implicitHeight: 32

    Row {
        id: row

        spacing: 4

        Tool {
            id: search

            tipTitle: "Search apps"
            tipHint: "Super"
            label: "Search apps (Super)"
            glyph: Theme.glyph.search
            focused: tools.focusIndex === 0
            onHoveredChanged: tips.track(search, hovered)
            onClicked: tools.activate(0)
        }
        Tool {
            id: pin

            tipTitle: "Pin expanded pill"
            on: IslaState.pinned
            quiet: !IslaState.pinned
            // nf-md-arrow_collapse_horizontal / arrow_expand_horizontal
            glyph: String.fromCodePoint(IslaState.pinned ? 0xF084E : 0xF084C)
            focused: tools.focusIndex === 1
            onHoveredChanged: tips.track(pin, hovered)
            onClicked: tools.activate(1)
        }
        Tool {
            id: settings

            tipTitle: "Island settings"
            tipHint: "Right click: system"
            glyph: Theme.glyph.settings
            focused: tools.focusIndex === 2
            onHoveredChanged: tips.track(settings, hovered)
            onClicked: tools.activate(2)

            // Noctalia's own settings, as the button opened before.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: IslaState.noctalia(["settings-toggle"])
            }
        }
        Tool {
            id: power

            tipTitle: "Power"
            glyph: Theme.glyph.power
            focused: tools.focusIndex === 3
            onHoveredChanged: tips.track(power, hovered)
            onClicked: tools.activate(3)
        }
    }

    // Last, so the tooltip floats above the buttons.
    HoverTip {
        id: tips

        anchors.fill: undefined
        x: tools.width - width
        width: Math.max(tools.width, tools.tipSpan)
        height: tools.height
    }

    // A quiet 32 px button carrying its tooltip text and the focus ring.
    component Tool: CircleButton {
        id: tool

        property string tipTitle
        property string tipHint: ""
        property bool focused: false

        diameter: 32
        quiet: true
        label: tipTitle

        HubRing {
            shown: tool.focused
            cornerRadius: tool.width / 2
        }
    }
}
