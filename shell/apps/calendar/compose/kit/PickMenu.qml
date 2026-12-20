pragma ComponentBehavior: Bound
// A Desk style menu list for the calendar: group headers, colour dot or glyph rows with a tag, a check or a hint, separators and a foot note.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion
import qs.ui.scroll
import qs.apps.calendar.compose.kit.menu

// Rows are plain objects:
//   { text, dot, glyph, tag, checked, hint, enabled, danger, action }
//   { title, sub, glyph }   { separator: true }   { foot: "..." }
// A row with `keep: true` leaves the menu open (a drill-down row).
// A row's `action` runs, then `done` asks the owner to close the menu. Up,
// Down and Return move and pick (handleKey, for owners that keep the
// keyboard elsewhere); the list scrolls past `maxHeight`.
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
        if (rows[i].keep !== true)
            done();
    }
    // Up and Down light a row (the first press the checked one), Return picks
    // the lit one; true when the key was used.
    function handleKey(event) {
        const k = event.key;
        if (k === Qt.Key_Up || k === Qt.Key_Down) {
            const checked = rows.findIndex(r => r.checked === true);
            if (current < 0 && selectable(checked))
                current = checked;
            else
                step(k === Qt.Key_Up ? -1 : 1);
            show(current);
            return true;
        }
        if ((k === Qt.Key_Return || k === Qt.Key_Enter) && !(event.modifiers & Qt.ControlModifier) && selectable(current)) {
            trigger(current);
            return true;
        }
        return false;
    }
    // Scrolls row i into view.
    function show(i) {
        const at = repeater.itemAt(i);
        if (!at)
            return;
        if (at.y < flick.contentY)
            flick.contentY = at.y;
        else if (at.y + at.height > flick.contentY + flick.height)
            flick.contentY = at.y + at.height - flick.height;
    }
    // Scrolls the checked row into view (time lists open on the current time).
    // The Column places its rows later, at polish: lay them out first.
    function reveal() {
        column.forceLayout();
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

    Keys.onPressed: event => event.accepted = handleKey(event)
    Component.onCompleted: Qt.callLater(reveal)
    onRowsChanged: {
        if (!selectable(current))
            current = -1;
        Qt.callLater(reveal);
    }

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

        EdgeScroll {}
    }
}
