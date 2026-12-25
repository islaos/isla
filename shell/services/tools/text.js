// tesseract's output made ready for the clipboard: page breaks and trailing blanks gone, and its count of lines with text.
.pragma library

// { text, lines }: lines counts those with something on them; text keeps
// tesseract's blank lines between paragraphs, but never more than one.
function clean(out) {
    const rows = String(out || "")
        .replace(/\f/g, "\n")
        .split("\n")
        .map((l) => l.replace(/\s+$/, ""));
    const kept = [];
    for (const row of rows) if (row !== "" || (kept.length > 0 && kept[kept.length - 1] !== "")) kept.push(row);
    while (kept.length > 0 && kept[kept.length - 1] === "") kept.pop();
    return {
        text: kept.join("\n"),
        lines: kept.filter((l) => l !== "").length,
    };
}
