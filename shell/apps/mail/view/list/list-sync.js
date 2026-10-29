// Brings a ListModel of {tid} rows to a new id order with removes, moves and inserts, so rows that stay keep their delegates and scroll place.
.pragma library

function sync(model, ids) {
    const want = new Set(ids);
    for (let i = model.count - 1; i >= 0; i--) {
        if (!want.has(model.get(i).tid))
            model.remove(i);
    }
    for (let i = 0; i < ids.length; i++) {
        if (i < model.count && model.get(i).tid === ids[i])
            continue;
        let at = -1;
        for (let k = i + 1; k < model.count; k++) {
            if (model.get(k).tid === ids[i]) {
                at = k;
                break;
            }
        }
        if (at >= 0)
            model.move(at, i, 1);
        else
            model.insert(i, {
                tid: ids[i]
            });
    }
}
