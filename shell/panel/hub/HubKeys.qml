// The hub's keyboard: Tab between sections, arrows inside one (in 2D for grids), Enter opens, Esc closes the panel.
import QtQuick
import "key-group.js" as Groups

// Takes the focus while the panel is open (the panel calls
// forceActiveFocus). `sections` lists the panel's focusable groups top to
// bottom (group()); empty ones are skipped. Nothing shows focused until a
// key is pressed (`on`); the first key only shows the ring on the first
// item. The focus follows its section by name, so a section appearing or
// emptying above it does not move it; an emptied one hands it to the
// next one down. Up and Down step a row inside a grid and cross into the
// section above or below at the end of it; Left and Right stop at a
// section's ends. A section may take Left and Right itself (`adjust`: a
// slider steps, a tile moves between its two areas).
Item {
    id: keys

    property var sections: []
    property bool on: false
    property string sectionName: ""
    property int index: 0

    signal escapePressed

    readonly property var live: sections.filter(s => s.count > 0)
    // The focused section's place in `live`: its own, else the next live
    // one after where it stood in `sections`, else the last.
    readonly property int section: {
        const i = live.findIndex(s => s.name === sectionName);
        if (i >= 0)
            return i;
        const at = sections.findIndex(s => s.name === sectionName);
        const next = live.findIndex(s => sections.indexOf(s) > at);
        return next >= 0 ? next : live.length - 1;
    }

    function group(name, count, cols, run, adjust, step) {
        return Groups.group(name, count, cols, run, adjust, step);
    }

    // The focused item of section `name`, -1 when the focus is elsewhere.
    function indexIn(name) {
        const s = live[section];
        return on && s && s.name === name ? Math.min(index, s.count - 1) : -1;
    }

    // "name:index" of the focused item, "" before a key.
    function focused() {
        const s = live[section];
        return on && s ? s.name + ":" + indexIn(s.name) : "";
    }

    function reset() {
        on = false;
        sectionName = "";
        index = 0;
    }

    function enterSection(i, at) {
        const s = live[(i + live.length) % live.length];
        sectionName = s.name;
        index = Math.max(0, Math.min(s.count - 1, at));
    }

    function vertical(dir) {
        const s = live[section];
        const cols = Math.max(1, s.cols);
        const at = Math.min(index, s.count - 1);
        const next = at + dir * cols;
        if (next >= 0 && next < s.count)
            index = next;
        else if (dir > 0 && Math.floor(at / cols) < Math.floor((s.count - 1) / cols))
            index = s.count - 1;
        else
            enterSection(section + dir, dir > 0 ? at % cols : live[(section - 1 + live.length) % live.length].count - 1);
    }

    // Left and Right: a section's `adjust` first, else one item, stopping at its ends.
    function sideways(at, dir) {
        const s = live[section];
        if (!s.adjust || !s.adjust(at, dir))
            index = Math.max(0, Math.min(s.count - 1, at + dir));
    }

    // Arrows in a section that places its items freely: up and down leave it at its edge.
    function free(at, key) {
        const to = live[section].step(at, key);
        if (to >= 0)
            index = to;
        else if (key === Qt.Key_Up || key === Qt.Key_Down)
            enterSection(section + (key === Qt.Key_Down ? 1 : -1), 0);
    }

    function move(key, shift) {
        const at = Math.min(index, live[section].count - 1);
        if (key === Qt.Key_Tab || key === Qt.Key_Backtab)
            enterSection(section + (key === Qt.Key_Backtab || shift ? -1 : 1), 0);
        else if (live[section].step)
            free(at, key);
        else if (key === Qt.Key_Left || key === Qt.Key_Right)
            sideways(at, key === Qt.Key_Right ? 1 : -1);
        else
            vertical(key === Qt.Key_Down ? 1 : -1);
    }

    function pressed(event) {
        if (event.key === Qt.Key_Escape) {
            escapePressed();
            event.accepted = true;
            return;
        }
        if (live.length === 0)
            return;
        const activating = event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space;
        const navigating = [Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(event.key);
        if (!activating && !navigating)
            return;
        event.accepted = true;
        if (!on) {
            on = true;
            enterSection(0, 0);
        } else if (activating) {
            live[section].run(Math.min(index, live[section].count - 1));
        } else {
            move(event.key, event.modifiers & Qt.ShiftModifier);
        }
    }

    Keys.onPressed: event => keys.pressed(event)
}
