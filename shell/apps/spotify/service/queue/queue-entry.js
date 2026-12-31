// Pure helpers of the "Queued by you" list: a row's stored entry and reading the saved file.
.pragma library

function make(row, serial) {
    return {
        kind: row.kind || "track",
        key: "q:" + Date.now() + ":" + serial,
        uri: row.uri,
        title: row.title || "",
        subtitle: row.subtitle || "",
        image: row.image || "",
        meta: row.meta || "",
        say: row.say,
    };
}

// The saved rows of the queue file's text; [] when it is empty or broken.
function parse(text) {
    try {
        const saved = JSON.parse(text);
        return Array.isArray(saved.rows) ? saved.rows.filter((r) => r && r.uri) : [];
    } catch (e) {
        return [];
    }
}
