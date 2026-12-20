// Color math for the theme tokens: parsing, mixing, WCAG contrast and lightness moves until a ratio holds. One name for each function, kept in color-math.js and color-moves.js.
.pragma library

.import "parts/color-math.js" as M
.import "parts/color-moves.js" as V

function rgba(...a) {
    return M.rgba(...a);
}

function parse(...a) {
    return M.parse(...a);
}

function byte(...a) {
    return M.byte(...a);
}

function hex2(...a) {
    return M.hex2(...a);
}

function qt(...a) {
    return M.qt(...a);
}

function css(...a) {
    return M.css(...a);
}

function triplet(...a) {
    return M.triplet(...a);
}

function alpha(...a) {
    return M.alpha(...a);
}

function mix(...a) {
    return M.mix(...a);
}

function over(...a) {
    return M.over(...a);
}

function luminance(...a) {
    return M.luminance(...a);
}

function contrast(...a) {
    return M.contrast(...a);
}

function worst(...a) {
    return M.worst(...a);
}

function toHsl(...a) {
    return V.toHsl(...a);
}

function fromHsl(...a) {
    return V.fromHsl(...a);
}

function legibleOn(...a) {
    return V.legibleOn(...a);
}

function step(...a) {
    return V.step(...a);
}

function quieter(...a) {
    return V.quieter(...a);
}

function inkOn(...a) {
    return V.inkOn(...a);
}
