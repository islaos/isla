// Print options: the usual defaults picked from what a printer supports.
.import "print-names.js" as PrintNames

// The first of `wanted` that `list` has, else its first item, else "".
function preferred(list, wanted) {
    return list.includes(wanted) ? wanted : (list[0] || "");
}

// The "Normal" quality if the printer has it, else its first, else none.
function defaultQuality(qualities) {
    const normal = qualities.find(q => PrintNames.qualityName(q) === "Normal");
    if (normal !== undefined)
        return normal;
    return qualities.length > 0 ? qualities[0] : null;
}

function maxCopies(result) {
    return result.copies ? result.copies[1] : 99;
}

function defaultMedia(result) {
    return result.mediaDefault || (result.media || [])[0] || "";
}

// Applies `result` (the printer's options) to the controller and, within
// them, the usual defaults.
function apply(ctrl, result) {
    ctrl.options = result;
    ctrl.copies = Math.min(ctrl.copies, maxCopies(result));
    ctrl.color = preferred(result.colors || [], "color");
    ctrl.sides = preferred(result.sides || [], "one-sided");
    ctrl.media = defaultMedia(result);
    ctrl.quality = defaultQuality(result.qualities || []);
}
