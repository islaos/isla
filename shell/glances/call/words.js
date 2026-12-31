// A huddle's people in a sentence.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// "Carla, Diego and Elisa", from the first names.
function names(list) {
    const n = list.map((p) => p.name.trim().split(/\s+/)[0]);
    return n.length < 2
        ? n.join("")
        : Fill.fill(qsTrId("glances.words.and"), [n.slice(0, -1).join(", "), n[n.length - 1]]);
}
