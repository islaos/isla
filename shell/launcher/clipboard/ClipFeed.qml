// The clipboard list's model: the rows follow the items by key, so a refresh that only added copies builds only their rows.
import QtQuick

// Rows that left are removed, new ones inserted and moved ones moved. An
// array model would rebuild every row, and the image previews (cache:
// false) would flash.
QtObject {
    id: feed

    // The items to show (ClipBody.items).
    property var items: []
    readonly property ListModel model: ListModel {}
    readonly property int count: model.count

    readonly property var byKey: {
        const map = {};
        for (const item of items)
            map[item.key] = item;
        return map;
    }

    // A row whose item left `items` the moment before sync() removes it.
    readonly property var blank: ({
            key: "",
            kind: "",
            title: "",
            pinned: false
        })

    function keyAt(i) {
        return model.get(i).itemKey;
    }

    function sync() {
        const keys = items.map(i => i.key);
        // A fresh body takes every row in one insertion, not one per item.
        if (model.count === 0) {
            model.append(keys.map(k => ({
                        itemKey: k
                    })));
            return;
        }
        const wanted = new Set(keys);
        for (let i = model.count - 1; i >= 0; i--)
            if (!wanted.has(model.get(i).itemKey))
                model.remove(i);
        for (let i = 0; i < keys.length; i++) {
            let j = i;
            while (j < model.count && model.get(j).itemKey !== keys[i])
                j++;
            if (j === model.count)
                model.insert(i, {
                    itemKey: keys[i]
                });
            else if (j !== i)
                model.move(j, i, 1);
        }
    }
}
