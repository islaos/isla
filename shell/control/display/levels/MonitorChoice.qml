// A monitor's choice control by id, as a row with a segmented control: absent unless the monitor answers it.
import QtQuick
import qs.control.display
import qs.settings
import "words.js" as Words

// A title with its line, the choices at the end or under them when they
// would not fit. A choice whose value has no word shows none picked.
InfoRow {
    id: row

    required property var monitor
    required property string control
    property bool focused: false
    readonly property var answered: monitor?.controls[control] ?? null
    readonly property bool present: answered !== null

    function adjust(dir) {
        seg.move(dir);
    }

    function press() {
    }

    visible: present
    wraps: true
    wrapsSub: true

    Segmented {
        id: seg

        label: row.title
        options: Words.options(row.answered)
        current: row.answered?.value
        tight: row.width < 500 && options.length >= 5
        focused: row.focused
        activeFocusOnTab: false
        onPicked: value => row.monitor.setControl(row.control, value)
    }
}
