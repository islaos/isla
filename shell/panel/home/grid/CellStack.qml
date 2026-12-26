pragma ComponentBehavior: Bound

// The cells, one per widget id and kept across layout changes so they glide instead of being made again.
import QtQuick
import qs.panel.home.cell

Item {
    id: stack

    required property var grid

    function sync() {
        const wanted = grid.ordered.map(i => i.id);
        for (let k = ids.count - 1; k >= 0; k--) {
            if (!wanted.includes(ids.get(k).wid))
                ids.remove(k);
        }
        const have = [];
        for (let k = 0; k < ids.count; k++)
            have.push(ids.get(k).wid);
        for (const id of wanted) {
            if (!have.includes(id))
                ids.append({
                    wid: id
                });
        }
    }

    function cell(id) {
        for (let k = 0; k < cells.count; k++) {
            const c = cells.itemAt(k) as HomeCell;
            if (c && c.wid === id)
                return c;
        }
        return null;
    }

    Component.onCompleted: sync()

    ListModel {
        id: ids
    }

    Connections {
        target: stack.grid

        function onOrderedChanged() {
            stack.sync();
        }
    }

    Repeater {
        id: cells

        model: ids

        delegate: HomeCell {
            grid: stack.grid
        }
    }
}
