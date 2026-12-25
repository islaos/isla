// A sentence with its bold part between asterisks, cut before the values go in so a value cannot move the cut.
.pragma library
.import "fill.js" as Fill

function split(sentence, values) {
    const [text, bold = "", tail = ""] = sentence.split("*").map((part) => Fill.fill(part, values || []));
    return { text: text, bold: bold, tail: tail };
}
