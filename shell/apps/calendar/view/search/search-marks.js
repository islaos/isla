// Search rows as rich text: the matched part in an accent mark at 30%, snippets labelled "location:", "description:", "guests:".
.pragma library

function escape(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\n/g, " ");
}

// `text` with [from, to) wrapped in the mark; `mark` is the mark's CSS colour.
function marked(text, from, to, mark, ink) {
    if (!(to > from)) return escape(text);
    return (
        escape(text.slice(0, from)) +
        '<span style="background-color:' +
        mark +
        ";color:" +
        ink +
        '">' +
        escape(text.slice(from, to)) +
        "</span>" +
        escape(text.slice(to))
    );
}

// { title, snippet } HTML for one Hit ({ event, field, snippet, from, to }).
function rows(hit, mark, ink, faint) {
    if (hit.field === "title") return { title: marked(hit.snippet, hit.from, hit.to, mark, ink), snippet: "" };
    const label = hit.field;
    return {
        title: escape(hit.event.title),
        snippet:
            '<span style="color:' +
            faint +
            '">' +
            label +
            ": </span>" +
            marked(hit.snippet, hit.from, hit.to, mark, ink),
    };
}
