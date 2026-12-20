// Rows of a folder listing: the blank one and the comparison that keeps views from resetting.
.pragma library

// The entry a row shows before a shorter listing has reached its index.
const blank = {
    "name": "",
    "path": "",
    "parent": "",
    "dir": false,
    "size": 0,
    "mtime": 0,
    "kind": "other",
    "mime": "",
    "hidden": false,
    "link": false,
    "items": -1,
    "thumb": ""
};

// True when two listings show the same rows.
function same(a, b) {
    if (a.length !== b.length)
        return false;
    for (let i = 0; i < a.length; i++) {
        const x = a[i];
        const y = b[i];
        if (x.path !== y.path || x.mtime !== y.mtime || x.size !== y.size || x.items !== y.items || x.thumb !== y.thumb)
            return false;
    }
    return true;
}
