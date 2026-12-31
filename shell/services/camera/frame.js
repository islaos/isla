// The floating camera's geometry: the window's size and place on the screens, where a press resizes it, and how the picture covers the frame.
.pragma library
.import "camera.js" as Settings

// From the screen's edges on the first open, and how much of the frame
// always stays on a screen.
const MARGIN = 24;
// The band along the frame's edge that resizes, inwards.
const GRIP = 14;

function clamp(v, low, high) {
    return Math.max(low, Math.min(high, v));
}

// The frame for a shorter side of `size`.
function frame(shape, size) {
    const r = Settings.ratio(shape);
    return { width: Math.round(r > 1 ? size * r : size), height: Math.round(r > 1 ? size : size / r) };
}

function radius(shape, corners, width, height) {
    const half = Math.min(width, height) / 2;
    return shape === "circle" ? half : half * corners;
}

// The screen holding the point, else null.
function screenAt(screens, x, y) {
    return screens.find((s) => x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height) ?? null;
}

// The largest shorter side that fits `screen` with the margins.
function fitting(shape, size, screen) {
    const f = frame(shape, size);
    const scale = Math.min(1, (screen.width - 2 * MARGIN) / f.width, (screen.height - 2 * MARGIN) / f.height);
    return Math.floor(size * scale);
}

// Where the window opens: the saved place while its middle is still on a
// screen, kept whole on it; else the bottom right corner of `fallback`.
function placed(place, width, height, screens, fallback) {
    const on = place ? screenAt(screens, place.x + width / 2, place.y + height / 2) : null;
    const s = on ?? fallback;
    const at = on ? place : { x: s.x + s.width - width - MARGIN, y: s.y + s.height - height - MARGIN };
    return {
        x: Math.round(clamp(at.x, s.x, Math.max(s.x, s.x + s.width - width))),
        y: Math.round(clamp(at.y, s.y, Math.max(s.y, s.y + s.height - height))),
    };
}

// A new frame's place for a window at `at` sized `from`: the side nearest
// a screen edge stays put, so a camera in a corner stays in that corner.
function anchored(at, from, to, screen) {
    const right = at.x + from.width / 2 > screen.x + screen.width / 2;
    const low = at.y + from.height / 2 > screen.y + screen.height / 2;
    return { x: right ? at.x + from.width - to.width : at.x, y: low ? at.y + from.height - to.height : at.y };
}

// How far (x, y) is inside the rounded frame's edge; negative outside.
function depth(x, y, width, height, r) {
    const dx = Math.abs(x - width / 2) - (width / 2 - r);
    const dy = Math.abs(y - height / 2) - (height / 2 - r);
    return r - Math.min(Math.max(dx, dy), 0) - Math.hypot(Math.max(dx, 0), Math.max(dy, 0));
}

// What a press at (x, y) does: "" outside the frame, "move", or the corner
// it resizes from ("top-left", ...), the one nearest the press.
function grip(x, y, width, height, r) {
    const d = depth(x, y, width, height, r);
    if (d < 0) return "";
    if (d > GRIP) return "move"; // i18n: not text
    return (y < height / 2 ? "top" : "bottom") + (x < width / 2 ? "-left" : "-right"); // i18n: not text
}

// The picture (`source` wide by high) covering the frame at `zoom`, with
// (x, y) choosing what shows of what overflows.
function cover(source, width, height, zoom, x, y) {
    const r = source.width > 0 && source.height > 0 ? source.width / source.height : width / height;
    const w = Math.max(width, height * r) * zoom;
    const h = w / r;
    return { x: ((width - w) * (1 + x)) / 2, y: ((height - h) * (1 + y)) / 2, width: w, height: h };
}

// How much x or y changes for `pixels` of drag, the picture under the
// pointer; 0 where nothing overflows.
function panStep(pixels, frameSize, pictureSize) {
    const spare = pictureSize - frameSize;
    return spare < 1 ? 0 : (-2 * pixels) / spare;
}
