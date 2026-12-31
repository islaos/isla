pragma ComponentBehavior: Bound

// "Expanded pill shows": the expanded Home's modules as chips, an ordered multi-select written to expandWith.
import QtQuick
import qs.services.plugins.registry
import qs.services.state
import qs.settings

// Every module is a chip (gestures mock `composition`), the built in ones
// and then each plugin glance with an `expanded` component: a click adds it
// at the end or takes it out, and the number on a chosen one says its place
// among those offered (a saved id of a plugin that is off keeps its place,
// unnumbered). Reorder: take one out and add it again, or, with keyboard
// focus on a chosen chip, Ctrl+Left / Ctrl+Right move it one place.
Flow {
    id: chips

    readonly property var modules: [
        {
            id: "date",
            label: qsTrId("settings.moduleChips.date"),
            glyph: String.fromCodePoint(0xF00ED)
        },
        {
            id: "clock",
            label: qsTrId("settings.moduleChips.clock"),
            glyph: String.fromCodePoint(0xF0150)
        },
        {
            id: "media",
            label: qsTrId("settings.moduleChips.media"),
            glyph: String.fromCodePoint(0xF075A)
        },
        {
            id: "event",
            label: qsTrId("settings.moduleChips.nextEvent"),
            glyph: String.fromCodePoint(0xF00F6)
        },
        {
            id: "weather",
            label: qsTrId("settings.moduleChips.weather"),
            glyph: String.fromCodePoint(0xF0590)
        },
        {
            id: "workspaces",
            label: qsTrId("settings.moduleChips.workspaces"),
            glyph: String.fromCodePoint(0xF0379)
        },
        {
            id: "status",
            label: qsTrId("settings.moduleChips.networkAndSound"),
            glyph: String.fromCodePoint(0xF05A9)
        }
    ].concat(PluginRegistry.glances.filter(g => g.expanded !== null).map(g => ({
                id: g.name,
                label: g.label,
                glyph: g.glyph
            })))
    // The saved modules that have a chip here, in their order.
    readonly property var chosen: IslaState.expandWith.filter(id => modules.some(m => m.id === id))

    function toggle(id) {
        const list = IslaState.expandWith;
        IslaState.setIslandPref("expandWith", list.includes(id) ? list.filter(x => x !== id) : list.concat(id));
    }

    // Trades places with the chosen neighbour, over any id without a chip.
    function shift(id, dir) {
        const i = chosen.indexOf(id);
        const other = chosen[i + dir];
        if (i < 0 || other === undefined)
            return;
        const list = IslaState.expandWith.map(x => x === id ? other : x === other ? id : x);
        IslaState.setIslandPref("expandWith", list);
    }

    spacing: 6

    Repeater {
        model: chips.modules

        delegate: Chip {
            required property var modelData
            readonly property int at: chips.chosen.indexOf(modelData.id)

            interactive: true
            dim: true
            on: at >= 0
            place: at + 1
            glyph: modelData.glyph
            text: modelData.label
            onClicked: chips.toggle(modelData.id)
            Keys.onPressed: event => {
                const dir = event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0;
                if (dir !== 0 && (event.modifiers & Qt.ControlModifier)) {
                    chips.shift(modelData.id, dir);
                    event.accepted = true;
                }
            }
        }
    }
}
