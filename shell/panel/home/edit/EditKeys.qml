// The keys of edit mode: Tab walks the widgets then the buttons, arrows move, S resizes, Delete removes, A adds, Z undoes.
import QtQuick
import qs.panel.home.layout
import "../layout/layout.js" as Layout

QtObject {
    id: keys

    required property var edit
    property var bar: null
    property var gallery: null
    property var grid: null

    // Whether edit mode took the key (HubKeys then leaves it).
    function handle(event) {
        if (edit.gallery)
            return gallery?.handle(event) ?? false;
        if (!edit.editing)
            return rest(event);
        if (!tabbed(event))
            command(event);
        return true;
    }

    function tabbed(event) {
        if (event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab)
            return false;
        const back = event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) !== 0;
        step(back ? -1 : 1);
        return true;
    }

    // Outside edit mode: E enters it, the Menu key or Shift+F10 opens the focused widget's menu.
    function rest(event) {
        const id = grid.focused;
        if (event.key === Qt.Key_E && event.modifiers === Qt.NoModifier)
            edit.enter(id);
        else if (id !== "" && (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier)))
            grid.links.openMenu(grid.cell(id), 20, 20);
        else
            return false;
        return true;
    }

    function step(dir) {
        const ids = Layout.order(HomeLayout.shown).map(i => i.id);
        const n = ids.length + (bar?.count ?? 0);
        const at = bar.focusIndex >= 0 ? ids.length + bar.focusIndex : ids.indexOf(edit.selected);
        const next = (at + dir + n) % n;
        bar.focusIndex = next < ids.length ? -1 : next - ids.length;
        if (next < ids.length)
            edit.selected = ids[next];
    }

    function arrow(key) {
        const dirs = {
            [Qt.Key_Left]: [-1, 0],
            [Qt.Key_Right]: [1, 0],
            [Qt.Key_Up]: [0, -1],
            [Qt.Key_Down]: [0, 1]
        };
        if (dirs[key] && edit.selected !== "")
            edit.move(edit.selected, ...dirs[key]);
    }

    function command(event) {
        const enter = [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key);
        if (enter && bar.focusIndex >= 0)
            bar.press(bar.focusIndex);
        else if (event.key === Qt.Key_Escape || enter)
            edit.exit();
        else if (event.key === Qt.Key_S && edit.selected !== "")
            edit.cycle(edit.selected);
        else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && edit.selected !== "")
            edit.remove(edit.selected);
        else if (event.key === Qt.Key_A)
            edit.gallery = true;
        else if (event.key === Qt.Key_Z)
            edit.undo();
        else
            arrow(event.key);
    }
}
