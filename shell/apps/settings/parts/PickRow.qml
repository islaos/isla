pragma ComponentBehavior: Bound

// A row with the value in use that drops a list of choices, the check on the current one (for choices whose words are the user's).
import QtQuick
import qs.control.parts
import qs.services.state

// `options` are [key, label]. Keyboard stops (`focusIndex`, -1 for none):
// the row, then its choices while open.
Column {
    id: row

    property string title
    property var options: []
    property var current
    property int focusIndex: -1
    property bool open: false

    readonly property int stops: 1 + (open ? options.length : 0)
    readonly property string label: options.find(o => o[0] === current)?.[1] ?? ""

    signal picked(var value)

    function choose(value) {
        open = false;
        if (value !== current)
            picked(value);
    }

    function press(k) {
        if (k === 0)
            open = !open;
        else if (k <= options.length)
            choose(options[k - 1][0]);
    }

    width: parent ? parent.width : 0

    ListRow {
        flush: true
        title: row.title
        trailText: row.label
        trail: row.open ? Theme.glyph.chevronDown : Theme.glyph.chevronRight
        focused: row.focusIndex === 0
        onClicked: row.press(0)
    }

    Drop {
        open: row.open
        label: row.title
        content: Column {
            Repeater {
                model: row.options

                delegate: ListRow {
                    required property var modelData
                    required property int index

                    compact: true
                    flush: true
                    title: modelData[1]
                    selected: modelData[0] === row.current
                    trail: selected ? Theme.glyph.check : ""
                    trailColor: Theme.accent
                    focused: row.focusIndex === index + 1
                    onClicked: row.choose(modelData[0])
                }
            }
        }
    }
}
