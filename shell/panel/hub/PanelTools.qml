// The panel's tools at the end of the tray row: Capture, search apps, Features, Settings and the Power page.
import QtQuick
import qs.services.capture
import qs.services.guide
import qs.services.island
import qs.services.state
import qs.ui

// 32 px quiet buttons, 4 apart, with the hub's tooltip (name and
// keybind): five actions, each a destination. Capture closes the panel
// and turns the island into its bar over the frozen screen (the copy
// never holds the island). Settings opens the Settings app on this
// monitor at its last section (the panel closes under it, as under any
// app), and its Close reopens the panel. Features closes the panel and
// opens the map over the dimmed desktop, its dot on while something
// landed since the last look. Power opens the Control center's Power
// page, whose back returns to the panel. Pin expanded pill is a
// preference, in Island settings and Home's quick actions, so it has no
// tool here.
Item {
    id: tools

    // Output of the island the panel is on.
    property string screenName
    // The tool the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1
    // How wide the tooltip may slide, leftwards from the tools' right
    // edge (the tray row's width), so a long one never leaves the panel.
    property real tipSpan: width

    readonly property int count: 5

    function activate(i) {
        if (i === 0)
            openCapture();
        else if (i === 1)
            IslaState.openLauncher(screenName);
        else if (i === 2)
            openFeatures();
        else if (i === 3)
            openSettings();
        else if (i === 4)
            openPower();
    }

    function openFeatures() {
        Decks.deck(screenName)?.close("click");
        Guide.open(screenName, "");
    }

    function openCapture() {
        Decks.deck(screenName)?.close("click");
        Capture.open(screenName, "screenshot");
    }

    function openSettings() {
        const name = screenName;
        SettingsApp.open(name, "", () => Decks.deck(name)?.openScreen("panel"));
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
            id: capture

            tipTitle: "Capture"
            tipHint: "Print"
            glyph: Theme.glyph.capture
            focused: tools.focusIndex === 0
            onHoveredChanged: tips.track(capture, hovered)
            onClicked: tools.activate(0)
        }
        Tool {
            id: search

            tipTitle: "Search apps"
            // One tap of Super searches, two open this panel (SuperTap).
            tipHint: "Super, Super twice: panel"
            label: "Search apps (Super; Super twice opens the panel)"
            glyph: Theme.glyph.search
            focused: tools.focusIndex === 1
            onHoveredChanged: tips.track(search, hovered)
            onClicked: tools.activate(1)
        }
        Tool {
            id: features

            tipTitle: "Features"
            tipHint: "Super+/"
            glyph: Theme.glyph.compassOutline
            focused: tools.focusIndex === 2
            onHoveredChanged: tips.track(features, hovered)
            onClicked: tools.activate(2)

            Rectangle {
                x: parent.width - 4 - width
                y: 4
                visible: Guide.hasNew
                width: 6
                height: 6
                radius: 3
                color: Theme.accent
            }
        }
        Tool {
            id: settings

            tipTitle: "Settings"
            tipHint: "Super+Shift+,"
            glyph: Theme.glyph.settings
            focused: tools.focusIndex === 3
            onHoveredChanged: tips.track(settings, hovered)
            onClicked: tools.activate(3)
        }
        Tool {
            id: power

            tipTitle: "Power"
            glyph: Theme.glyph.power
            focused: tools.focusIndex === 4
            onHoveredChanged: tips.track(power, hovered)
            onClicked: tools.activate(4)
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
