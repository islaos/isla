// Clipboard items from `cliphist list`: their kind, title and age, and the copy times the store wrapper keeps.
.pragma library

// cliphist's preview of an image: "[[ binary data 12 KiB png 1280x720 ]]".
const IMAGE = /^\[\[ binary data (.+) (\w+) (\d+)x(\d+) \]\]$/;
// CSS hex colours (#rgb, #rgba, #rrggbb, #rrggbbaa).
const COLOUR = /^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/i;
const LINK = /^(https?|ftp|file):\/\/\S+$/i;
// Commands and code read better in the monospace face: braces, pipes,
// flags, calls, a flake reference.
const CODE = /[{};<>|`$\\]|\.#|(^|\s)--?[a-z]|\w\(|=>/;
// Bytes no text has: a binary preview that is not an image.
const BINARY = /[\u0000-\u0008\u000e-\u001f\ufffd]/;

// What a row shows for one preview: `kind` is text, code, link, colour,
// image or binary; `ext` the image's format, for its preview file.
function classify(preview) {
    const image = IMAGE.exec(preview);
    if (image)
        return { kind: "image", title: "Image, " + image[3] + " x " + image[4] + " " + image[2].toUpperCase(), ext: image[2] };
    if (preview.startsWith("[[ binary data") || BINARY.test(preview))
        return { kind: "binary", title: "Binary data", ext: "" };
    const colour = COLOUR.exec(preview);
    if (colour)
        return { kind: "colour", title: preview, ext: "", swatch: swatch(colour[1]) };
    if (LINK.test(preview))
        return { kind: "link", title: preview, ext: "" };
    return { kind: CODE.test(preview) ? "code" : "text", title: preview, ext: "" };
}

// A CSS hex's digits as Qt's colour string: Qt reads eight digits as
// #AARRGGBB, CSS as #RRGGBBAA.
function swatch(hex) {
    const full = hex.length <= 4 ? hex.split("").map(c => c + c).join("") : hex;
    return full.length === 8 ? "#" + full.slice(6) + full.slice(0, 6) : "#" + full;
}

// `cliphist list` ("id<TAB>preview" per line, newest first), then a record
// separator and the store wrapper's "id seconds" lines: the history items
// as { key, id, preview, at, pinned: false } plus their kind and title.
function parse(text) {
    const parts = text.split("\u001e\n");
    const times = {};
    for (const line of (parts[1] || "").split("\n")) {
        const [id, seconds] = line.split(" ");
        if (id && seconds)
            times[id] = Number(seconds) * 1000;
    }
    const items = [];
    for (const line of parts[0].split("\n")) {
        const tab = line.indexOf("\t");
        if (tab <= 0)
            continue;
        const id = line.slice(0, tab);
        const preview = line.slice(tab + 1);
        items.push(Object.assign({ key: "h" + id, id: id, preview: preview, at: times[id] || 0, pinned: false }, classify(preview)));
    }
    return items;
}

// "now", "5 min ago", "2 h ago", else the date; "" when unknown.
function ago(at, now) {
    if (!at)
        return "";
    const min = Math.floor((now - at) / 60000);
    if (min < 1)
        return "now";
    if (min < 60)
        return min + " min ago";
    if (min < 1440)
        return Math.floor(min / 60) + " h ago";
    return Qt.locale().toString(new Date(at), Qt.locale().dateFormat(1));
}

// The row's line: "Pinned, 2 min ago".
function line(item, now) {
    return [item.pinned ? "Pinned" : "", ago(item.at, now)].filter(s => s !== "").join(", ");
}

// Matches every word of the query, in any order.
function matches(item, query) {
    const q = query.toLowerCase().split(/\s+/).filter(w => w !== "");
    const t = item.title.toLowerCase();
    return q.every(w => t.includes(w));
}
