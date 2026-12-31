pragma ComponentBehavior: Bound

// The Wallhaven filters' Ratio row: the ratios chosen, and its pick list of every ratio Wallhaven has, any number of them at once.
import QtQuick
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallhaven
import qs.ui

// The Sound page's pick list (padding 4, radius 14, `fill`; rows radius
// 10, 48 high, the chosen ones lit with an accent check), its height on
// the list spring (0.3 / 0.82), here four across: Any, Wide, Portrait and
// Wallhaven's fixed ratios. Choosing toggles a ratio and keeps the
// list open; Any clears the others, and clearing the last one is Any.
// The value is Wallhaven's `ratios`, a comma list ("" for any). Keys: the
// row's button, then each ratio while open (`focusIndex`, -1 none).
Column {
    id: pick

    property int focusIndex: -1
    property bool open: false
    readonly property var options: [["", qsTrId("wallhaven.ratioPick.any")], ["landscape", qsTrId("wallhaven.ratioPick.wide")], ["portrait", qsTrId("wallhaven.ratioPick.portrait")], ["16x9", "16:9"], ["16x10", "16:10"], ["21x9", "21:9"], ["32x9", "32:9"], ["48x9", "48:9"], ["9x16", "9:16"], ["10x16", "10:16"], ["9x18", "9:18"], ["1x1", "1:1"], ["3x2", "3:2"], ["4x3", "4:3"], ["5x4", "5:4"]] // i18n: not text
    readonly property var chosen: Wallhaven.filters.ratio === "" ? [] : Wallhaven.filters.ratio.split(",")
    readonly property int stops: 1 + (open ? options.length : 0)
    readonly property real cell: Math.floor(pickGrid.width / 4)

    function activate(i) {
        if (i === 0)
            open = !open;
        else
            toggle(options[i - 1][0]);
    }

    function toggle(value) {
        let next = [];
        if (value !== "") {
            next = chosen.includes(value) ? chosen.filter(v => v !== value) : chosen.concat([value]);
            next = options.map(o => o[0]).filter(v => next.includes(v));
        }
        Wallhaven.change("ratio", next.join(","));
    }

    function label(value) {
        return options.find(o => o[0] === value)?.[1] ?? value;
    }

    width: parent ? parent.width : 0

    ChoiceRow {
        title: qsTrId("wallhaven.ratioPick.ratio")
        sub: pick.chosen.length === 0 ? qsTrId("wallhaven.ratioPick.any") : pick.chosen.map(v => pick.label(v)).join(", ")

        PillButton {
            small: true
            text: pick.open ? qsTrId("wallhaven.ratioPick.done") : qsTrId("wallhaven.ratioPick.choose")
            glyph: pick.open ? Theme.glyph.chevronDown : Theme.glyph.chevronRight
            focused: pick.focusIndex === 0
            onClicked: pick.open = !pick.open
        }
    }

    Item {
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: pick.open ? list.height + 8 : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: pick.Window.window
        }

        Rectangle {
            id: list

            width: parent.width
            height: pickGrid.implicitHeight + 8
            radius: 14
            color: Theme.fill

            Accessible.role: Accessible.List
            Accessible.name: qsTrId("wallhaven.ratioPick.ratio")

            Grid {
                id: pickGrid

                x: 4
                y: 4
                width: parent.width - 8
                columns: 4

                Repeater {
                    model: pick.options

                    delegate: ListRow {
                        required property var modelData
                        required property int index
                        readonly property bool on: modelData[0] === "" ? pick.chosen.length === 0 : pick.chosen.includes(modelData[0])

                        width: pick.cell
                        compact: true
                        glyph: on ? Theme.glyph.check : ""
                        glyphColor: Theme.accent
                        title: modelData[1]
                        selected: on
                        focused: pick.focusIndex === index + 1
                        onClicked: pick.toggle(modelData[0])
                    }
                }
            }
        }
    }
}
