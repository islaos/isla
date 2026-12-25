// %1, %2 ... of a translated sentence, filled in one pass, so a value holding "%2" stays itself.
.pragma library

// Qt's arg() chains rescan what the last one put in, and QML's takes one value.
function fill(sentence, values) {
    return sentence.replace(/%([1-9])/g, (mark, n) => (n <= values.length ? String(values[n - 1]) : mark));
}
