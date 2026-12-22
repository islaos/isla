pragma ComponentBehavior: Bound

// "Expanded pill shows": the expanded Home's modules as chips, an ordered multi-select written to expandWith.
import QtQuick
import qs.services.state
import qs.settings

// Every module is a chip (gestures mock `composition`): a click adds it at
// the end or takes it out, and the number on a chosen one says its place
// in the pill. Reorder: take one out and add it again, or, with keyboard
// focus on a chosen chip, Ctrl+Left / Ctrl+Right move it one place.
Flow {
    id: chips

    readonly property var modules: [
        {
            id: "date",
            label: qsTr("Date"),
            glyph: String.fromCodePoint(0xF00ED)
        },
        {
            id: "clock",
            label: qsTr("Clock"),
            glyph: String.fromCodePoint(0xF0150)
        },
        {
            id: "media",
            label: qsTr("Media"),
            glyph: String.fromCodePoint(0xF075A)
        },
        {
            id: "event",
            label: qsTr("Next event"),
            glyph: String.fromCodePoint(0xF00F6)
        },
        {
            id: "weather",
            label: qsTr("Weather"),
            glyph: String.fromCodePoint(0xF0590)
        },
        {
            id: "workspaces",
            label: qsTr("Workspaces"),
            glyph: String.fromCodePoint(0xF0379)
        },
        {
            id: "status",
            label: qsTr("Network and sound"),
            glyph: String.fromCodePoint(0xF05A9)
        }
    ]

    function toggle(id) {
        const list = IslaState.expandWith;
        IslaState.setIslandPref("expandWith", list.includes(id) ? list.filter(x => x !== id) : list.concat(id));
    }

    function shift(id, dir) {
        const list = IslaState.expandWith.slice();
        const i = list.indexOf(id);
        const j = i + dir;
        if (i < 0 || j < 0 || j >= list.length)
            return;
        list.splice(i, 1);
        list.splice(j, 0, id);
        IslaState.setIslandPref("expandWith", list);
    }

    spacing: 6

    Repeater {
        model: chips.modules

        delegate: Chip {
            required property var modelData
            readonly property int at: IslaState.expandWith.indexOf(modelData.id)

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
