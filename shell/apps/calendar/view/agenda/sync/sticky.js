// The agenda's pinned day header: the day at the top of the view and how far the next header pushes it up.
.pragma library

// `list` is the agenda ListView; { day, push } with day null when no header is pinned.
function find(list) {
    const items = list.items;
    const i = list.indexAt(0, list.contentY + 1);
    let h = i;
    while (h > 0 && items[h] && items[h].kind !== "head")
        h--;
    const head = h >= 0 ? list.itemAtIndex(h) : null;
    if (i < 0 || !head || head.y >= list.contentY)
        return {
            day: null,
            push: 0
        };
    let n = i + 1;
    while (n < items.length && items[n].kind !== "head")
        n++;
    const next = n < items.length ? list.itemAtIndex(n) : null;
    return {
        day: items[h].day,
        push: next ? Math.min(0, next.y - list.contentY - 32) : 0
    };
}

// The id Up or Down (Qt key codes) steps to among `ids`, or null for another key or no rows.
function step(ids, selected, key) {
    if ((key !== 0x01000013 && key !== 0x01000015) || !ids.length)
        return null;
    const i = ids.indexOf(selected);
    return ids[Math.max(0, Math.min(ids.length - 1, i + (key === 0x01000015 ? 1 : -1)))];
}

// The contentY that brings `item` into view below the pinned header.
function scrollTo(item, contentY, height, originY) {
    const top = item.y - 32 - 12;
    const bottom = item.y + item.height + 12;
    if (top < contentY)
        return Math.max(originY, top);
    return bottom > contentY + height ? bottom - height : contentY;
}
