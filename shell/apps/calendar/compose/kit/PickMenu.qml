pragma ComponentBehavior: Bound
// A Desk style menu list for the calendar: group headers, colour dot or glyph rows with a tag, a check or a hint, separators and a foot note.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// Rows are plain objects:
//   { text, dot, glyph, tag, checked, hint, enabled, danger, action }
//   { title, sub, glyph }   { separator: true }   { foot: "..." }
// A row's `action` runs, then `done` asks the owner to close the menu. Up,
// Down and Return move and pick; the list scrolls past `maxHeight`.
Rectangle {
    id: menu

    property var rows: []
    property real maxHeight: 420
    property int current: -1

    signal done

    function selectable(i) {
        const r = rows[i];
        return r !== undefined && r.text !== undefined && r.enabled !== false;
    }
    function step(delta) {
        const n = rows.length;
        let i = current;
        for (let k = 0; k < n; k++) {
            i = (i + delta + n) % n;
            if (selectable(i)) {
                current = i;
                return;
            }
        }
    }
    function trigger(i) {
        if (!selectable(i))
            return;
        const run = rows[i].action;
        if (run)
            run();
        done();
    }
    // Scrolls the checked row into view (time lists open on the current time).
    function reveal() {
        const i = rows.findIndex(r => r.checked === true);
        const at = i < 0 ? null : repeater.itemAt(i);
        if (!at)
            return;
        flick.contentY = Math.max(0, Math.min(at.y - 70, flick.contentHeight - flick.height));
    }

    implicitWidth: 236
    implicitHeight: Math.min(maxHeight, column.implicitHeight + 12)
    radius: 16
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border
    focus: true

    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onReturnPressed: trigger(current)
    Keys.onEnterPressed: trigger(current)
    Component.onCompleted: Qt.callLater(reveal)
    onRowsChanged: Qt.callLater(reveal)

    // Also records hover over headers, separators and disabled rows (MotionPane).
    MotionArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
    }

    Flickable {
        id: flick

        anchors.fill: parent
        anchors.margins: 6
        contentHeight: column.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column

            width: flick.width

            Repeater {
                id: repeater

                model: menu.rows

                MenuRow {
                    required property var modelData
                    required property int index

                    width: column.width
                    row: modelData
                    lit: menu.current === index && menu.selectable(index)
                    onHover: menu.current = index
                    onPick: menu.trigger(index)
                }
            }
        }
    }
}
