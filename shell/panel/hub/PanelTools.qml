pragma ComponentBehavior: Bound

// The panel's tools at the end of the tray row: Capture, search apps, Features, Settings and the Power page.
import QtQuick
import qs.services.capture
import qs.services.guide
import qs.services.island
import qs.services.state
import qs.ui
import "tool-buttons.js" as Buttons

// 32 px quiet buttons, 4 apart, with the hub's tooltip (name and
// keybind): six actions. Capture closes the panel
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

    readonly property int count: buttons.length
    readonly property var buttons: Buttons.list(n => IslaState.keyText(n), Theme.glyph, qsTrId("panel.panelTools.editHome"))

    signal editRequested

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
        else if (i === 5)
            editRequested();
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

        Repeater {
            model: tools.buttons

            delegate: PanelTool {
                id: button

                required property var modelData
                required property int index

                tipTitle: modelData.title
                tipHint: modelData.hint ?? ""
                label: modelData.label ?? modelData.title
                glyph: modelData.glyph
                focused: tools.focusIndex === index
                onHoveredChanged: tips.track(button, hovered)
                onClicked: tools.activate(index)

                // Features' dot: something landed since the last look.
                Rectangle {
                    x: parent.width - 4 - width
                    y: 4
                    visible: button.index === 2 && Guide.hasNew
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.accent
                }
            }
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
}
